! =============================================================================
! Archivo : prueba_modelo.f90
! Proyecto: Simulación de caída amortiguada (pruebas de la implementación en
!           Fortran 2008)
!
! Propósito:
!   Probar el modelo físico y el paso de Runge-Kutta (src/fortran/modelo.f90):
!     - calcular_derivadas con valores cuyo resultado se conoce exactamente;
!     - paso_rk4 con h = 0, que no debe cambiar el estado;
!     - paso_rk4 integrado con paso fijo desde el reposo hasta t ≈ 10 s,
!       frente a la solución analítica, con m = 130 kg y
!       beta = 0 (caída libre), 1, 10, 100, 600 y 2000 kg/s. Con 2000 el
!       paso queda limitado por 0.2 m / beta = 0.013 s (q = 0.2, el mayor
!       que permite el diseño), y la integración llega a 769 * 0.013 =
!       9.997 s;
!     - el orden 4 del método: al dividir h entre 2, el error se divide
!       entre 16.
!
! Relación con el diseño:
!   - docs/disenno-algoritmo.md §7: calcular_derivadas.
!   - docs/disenno-algoritmo.md §8: paso_rk4 y la advertencia de que el
!     tamaño del paso debe comprobarse con pruebas de precisión.
!   - docs/disenno-algoritmo.md §9.3: h = min(0.02, 0.2 m / beta).
!   - docs/modelo-matematico.md §9: solución analítica.
!
! Tolerancias (ver error_rk4_velocidad en solucion_analitica.f90):
!   - Truncamiento: el error global de RK4 es O(h⁴); para este modelo su
!     término principal es g t e^(-lambda t) q⁴ / 120 en la velocidad y
!     ese valor dividido entre lambda en la distancia (q = lambda h). Se
!     admite el doble, porque el término siguiente es como mucho un 17 %.
!     En t ≈ 10 s es casi nulo con beta = 600 (lambda t ≈ 46); por eso
!     también se compara el error máximo a lo largo de la integración, que
!     ocurre cerca de lambda t = 1.
!   - Redondeo: cada paso termina con una suma redondeada (media unidad de
!     spacing del valor) y el incremento aporta otro tanto como mucho; se
!     admite una unidad de spacing por paso. En la velocidad, con beta > 0,
!     RK4 amortigua los errores ya cometidos y el acumulado no pasa de unas
!     1 / q unidades (ver redondeo_velocidad). Con beta = 0, RK4 es exacto
!     para aceleración constante y solo queda el redondeo.
!   - Cálculos exactos de calcular_derivadas: tolerancia 0, explicada en
!     cada caso.
! =============================================================================
program prueba_modelo
   use, intrinsic :: iso_fortran_env, only: int64
   use constantes, only: rk, gravedad
   use tipos, only: configuracion_numerica
   use modelo, only: calcular_derivadas, paso_rk4
   use solucion_analitica, only: velocidad_analitica, distancia_analitica, paso_disenno, &
                                 error_rk4_velocidad, error_rk4_distancia, redondeo_velocidad
   use aserciones, only: verificar_cercano
   implicit none

   ! Masa total del caso de estudio (80 + 50 kg), en kg.
   real(rk), parameter :: masa = 130.0_rk
   ! Betas probados, en kg/s: caída libre, resistencias pequeñas, una
   ! mayor que la del caso de estudio (unos 574 kg/s) y una con
   ! beta > 10 m, que activa el límite h = 0.2 m / beta del paso.
   real(rk), parameter :: betas(6) = [0.0_rk, 1.0_rk, 10.0_rk, 100.0_rk, 600.0_rk, 2000.0_rk]
   ! Betas en los que el error de truncamiento domina al de redondeo, de
   ! modo que el cociente de errores mide el orden del método. Con
   ! beta = 0 RK4 es exacto, y con 1 y 10 el truncamiento queda por
   ! debajo del redondeo. Con 2000 (q = 0.2) el corrimiento del orden,
   ! 0.6 q ≈ 0.12, supera la tolerancia de probar_orden_rk4.
   real(rk), parameter :: betas_orden(2) = [100.0_rk, 600.0_rk]
   ! Tiempo final aproximado de la integración, en s: se dan
   ! nint(10 / h) pasos (500 de 0.02 s, o 769 de 0.013 s con beta = 2000).
   real(rk), parameter :: tiempo_final = 10.0_rk

   type(configuracion_numerica) :: configuracion
   integer :: fallos, i

   fallos = 0
   configuracion = configuracion_numerica()

   call probar_calcular_derivadas(fallos)
   call probar_paso_nulo(fallos)

   do i = 1, size(betas)
      call probar_rk4_contra_analitica(betas(i), paso_disenno(masa, betas(i), configuracion), fallos)
   end do

   do i = 1, size(betas_orden)
      call probar_orden_rk4(betas_orden(i), paso_disenno(masa, betas_orden(i), configuracion), fallos)
   end do

   ! Única salida del programa: código distinto de 0 si algo falló.
   if (fallos > 0) error stop 1

contains

   ! --------------------------------------------------------------------------
   ! probar_calcular_derivadas (§7)
   !
   ! Propósito:
   !   Comprobar dx/dt = v y dv/dt = g - (beta / m) v con valores cuyo
   !   resultado se conoce sin redondeo, y en la velocidad límite.
   !
   ! Entradas y salidas:
   !   fallos : contador de fallas del programa.
   ! --------------------------------------------------------------------------
   subroutine probar_calcular_derivadas(fallos)
      integer, intent(inout) :: fallos

      real(rk) :: derivada_distancia, derivada_velocidad, velocidad_limite

      ! Reposo: la resistencia es (beta / m) * 0 = 0 exactamente, así que
      ! dv/dt debe ser g sin redondeo.
      call calcular_derivadas(0.0_rk, masa, 600.0_rk, derivada_distancia, derivada_velocidad)
      call verificar_cercano('calcular_derivadas, reposo: dx/dt = 0', &
                             derivada_distancia, 0.0_rk, 0.0_rk, fallos)
      call verificar_cercano('calcular_derivadas, reposo: dv/dt = g', &
                             derivada_velocidad, gravedad, 0.0_rk, fallos)

      ! Sin resistencia (beta = 0): dv/dt = g para cualquier velocidad.
      call calcular_derivadas(50.0_rk, masa, 0.0_rk, derivada_distancia, derivada_velocidad)
      call verificar_cercano('calcular_derivadas, beta = 0: dx/dt = v', &
                             derivada_distancia, 50.0_rk, 0.0_rk, fallos)
      call verificar_cercano('calcular_derivadas, beta = 0: dv/dt = g', &
                             derivada_velocidad, gravedad, 0.0_rk, fallos)

      ! m = 4, beta = 2, v = 3: beta / m = 0.5 y 0.5 * 3 = 1.5 son exactos, y
      ! g - 1.5 tampoco redondea porque 1.5 es múltiplo de la unidad de
      ! spacing(g) y el resultado (8.31) queda en el mismo intervalo [8, 16)
      ! que g.
      call calcular_derivadas(3.0_rk, 4.0_rk, 2.0_rk, derivada_distancia, derivada_velocidad)
      call verificar_cercano('calcular_derivadas, m = 4, beta = 2, v = 3: dx/dt', &
                             derivada_distancia, 3.0_rk, 0.0_rk, fallos)
      call verificar_cercano('calcular_derivadas, m = 4, beta = 2, v = 3: dv/dt', &
                             derivada_velocidad, gravedad - 1.5_rk, 0.0_rk, fallos)

      ! En la velocidad límite m g / beta la aceleración es nula. Hay cuatro
      ! redondeos (m g, / beta, beta / m y el producto), de a lo sumo
      ! eps / 2 relativo cada uno sobre un valor de tamaño g, y la resta
      ! final es exacta: |dv/dt| <= 2 eps g. Se admite el doble.
      velocidad_limite = masa * gravedad / 10.0_rk
      call calcular_derivadas(velocidad_limite, masa, 10.0_rk, derivada_distancia, derivada_velocidad)
      call verificar_cercano('calcular_derivadas, velocidad limite: dv/dt = 0', &
                             derivada_velocidad, 0.0_rk, 4.0_rk * epsilon(1.0_rk) * gravedad, fallos)

   end subroutine probar_calcular_derivadas

   ! --------------------------------------------------------------------------
   ! probar_paso_nulo (§8)
   !
   ! Propósito:
   !   Comprobar que un paso de duración 0 devuelve el mismo estado: el
   !   incremento (h / 6) * (...) es exactamente 0. refinar_impacto evalúa
   !   pasos de duración variable que pueden ser muy pequeños.
   !
   ! Entradas y salidas:
   !   fallos : contador de fallas del programa.
   ! --------------------------------------------------------------------------
   subroutine probar_paso_nulo(fallos)
      integer, intent(inout) :: fallos

      real(rk) :: x_nuevo, v_nuevo

      call paso_rk4(12.5_rk, 3.25_rk, masa, 10.0_rk, 0.0_rk, x_nuevo, v_nuevo)
      call verificar_cercano('paso_rk4 con h = 0: conserva x', x_nuevo, 12.5_rk, 0.0_rk, fallos)
      call verificar_cercano('paso_rk4 con h = 0: conserva v', v_nuevo, 3.25_rk, 0.0_rk, fallos)

   end subroutine probar_paso_nulo

   ! --------------------------------------------------------------------------
   ! integrar_desde_reposo
   !
   ! Propósito:
   !   Avanzar desde el reposo con paso_rk4 y paso fijo h, como el bucle de
   !   simular_caida pero sin detenerse en el suelo, y registrar a lo largo
   !   de la integración el mayor error frente a la solución analítica y la
   !   mayor estimación del error de truncamiento.
   !
   ! Entradas:
   !   beta  : constante de resistencia, en kg/s.
   !   h     : paso temporal, en s.
   !   pasos : cantidad de pasos.
   !
   ! Salidas:
   !   x, v                  : estado final, en m y m/s.
   !   error_maximo_v        : mayor |v - v_analitica| en los pasos, en m/s.
   !   error_maximo_x        : mayor |x - x_analitica| en los pasos, en m.
   !   estimacion_maxima_v   : mayor error_rk4_velocidad en los pasos, m/s.
   !   estimacion_maxima_x   : mayor error_rk4_distancia en los pasos, m.
   ! --------------------------------------------------------------------------
   pure subroutine integrar_desde_reposo(beta, h, pasos, x, v, error_maximo_v, error_maximo_x, &
                                         estimacion_maxima_v, estimacion_maxima_x)
      real(rk), intent(in) :: beta
      real(rk), intent(in) :: h
      integer, intent(in) :: pasos
      real(rk), intent(out) :: x
      real(rk), intent(out) :: v
      real(rk), intent(out) :: error_maximo_v
      real(rk), intent(out) :: error_maximo_x
      real(rk), intent(out) :: estimacion_maxima_v
      real(rk), intent(out) :: estimacion_maxima_x

      real(rk) :: t, x_nuevo, v_nuevo
      integer :: paso

      x = 0.0_rk
      v = 0.0_rk
      error_maximo_v = 0.0_rk
      error_maximo_x = 0.0_rk
      estimacion_maxima_v = 0.0_rk
      estimacion_maxima_x = 0.0_rk

      do paso = 1, pasos
         call paso_rk4(x, v, masa, beta, h, x_nuevo, v_nuevo)
         x = x_nuevo
         v = v_nuevo
         ! Tiempo del estado: paso * h con un solo redondeo, sin acumular
         ! sumas.
         t = real(paso, rk) * h

         error_maximo_v = max(error_maximo_v, abs(v - velocidad_analitica(t, masa, beta)))
         error_maximo_x = max(error_maximo_x, abs(x - distancia_analitica(t, masa, beta)))
         estimacion_maxima_v = max(estimacion_maxima_v, error_rk4_velocidad(t, masa, beta, h))
         estimacion_maxima_x = max(estimacion_maxima_x, error_rk4_distancia(t, masa, beta, h))
      end do

   end subroutine integrar_desde_reposo

   ! --------------------------------------------------------------------------
   ! probar_rk4_contra_analitica (§8, §9.3; modelo §9)
   !
   ! Propósito:
   !   Integrar hasta t ≈ 10 s con el paso del diseño y comparar con la
   !   solución analítica el estado final y el mayor error del recorrido.
   !   Los nombres de las pruebas muestran el tiempo final real.
   !
   ! Entradas:
   !   beta : constante de resistencia, en kg/s.
   !   h    : paso del diseño para esa beta, en s.
   !
   ! Entradas y salidas:
   !   fallos : contador de fallas del programa.
   ! --------------------------------------------------------------------------
   subroutine probar_rk4_contra_analitica(beta, h, fallos)
      real(rk), intent(in) :: beta
      real(rk), intent(in) :: h
      integer, intent(inout) :: fallos

      real(rk) :: x, v, error_maximo_v, error_maximo_x
      real(rk) :: estimacion_maxima_v, estimacion_maxima_x
      real(rk) :: t, v_exacta, x_exacta, redondeo_v, redondeo_x
      integer :: pasos
      character(len=24) :: etiqueta
      ! Tiempo final escrito con tres decimales, para los nombres.
      character(len=16) :: tiempo_texto

      pasos = nint(tiempo_final / h)
      call integrar_desde_reposo(beta, h, pasos, x, v, error_maximo_v, error_maximo_x, &
                                 estimacion_maxima_v, estimacion_maxima_x)

      t = real(pasos, rk) * h
      v_exacta = velocidad_analitica(t, masa, beta)
      x_exacta = distancia_analitica(t, masa, beta)

      ! Una unidad de spacing por paso (en v, amortiguada por RK4); v y x
      ! crecen con el tiempo, así que el valor final acota el de todos los
      ! pasos.
      redondeo_v = redondeo_velocidad(int(pasos, int64), masa, beta, h, v_exacta)
      redondeo_x = real(pasos, rk) * spacing(x_exacta)

      write(etiqueta, '(A, I0)') 'rk4, beta = ', nint(beta)
      write(tiempo_texto, '(F0.3)') t

      call verificar_cercano(trim(etiqueta) // ': v(' // trim(tiempo_texto) // ' s)', v, v_exacta, &
                             2.0_rk * error_rk4_velocidad(t, masa, beta, h) + redondeo_v, fallos)
      call verificar_cercano(trim(etiqueta) // ': x(' // trim(tiempo_texto) // ' s)', x, x_exacta, &
                             2.0_rk * error_rk4_distancia(t, masa, beta, h) + redondeo_x, fallos)
      call verificar_cercano(trim(etiqueta) // ': error maximo de v en [0, ' // trim(tiempo_texto) // '] s', &
                             error_maximo_v, 0.0_rk, 2.0_rk * estimacion_maxima_v + redondeo_v, fallos)
      call verificar_cercano(trim(etiqueta) // ': error maximo de x en [0, ' // trim(tiempo_texto) // '] s', &
                             error_maximo_x, 0.0_rk, 2.0_rk * estimacion_maxima_x + redondeo_x, fallos)

   end subroutine probar_rk4_contra_analitica

   ! --------------------------------------------------------------------------
   ! probar_orden_rk4 (§8)
   !
   ! Propósito:
   !   Medir el orden del método: integrar hasta 10 s con h y con h / 2 y
   !   calcular p = log2(error(h) / error(h / 2)) con el mayor error de la
   !   velocidad. RK4 debe dar p ≈ 4; un coeficiente mal escrito en paso_rk4
   !   suele bajar el orden.
   !
   ! Tolerancia:
   !   El término siguiente del error es relativo (5/6) q, así que el
   !   cociente esperado es 16 (1 + 5q/6) / (1 + 5q/12) y p ≈ 4 + 0.6 q:
   !   4.055 con beta = 600 (q ≈ 0.092) y 4.009 con beta = 100
   !   (q ≈ 0.015). Se admite |p - 4| <= 0.1, que cubre ese corrimiento y
   !   separa con claridad los órdenes 3 y 5 (cocientes 8 y 32).
   !
   ! Entradas:
   !   beta : constante de resistencia, en kg/s.
   !   h    : paso del diseño para esa beta, en s.
   !
   ! Entradas y salidas:
   !   fallos : contador de fallas del programa.
   ! --------------------------------------------------------------------------
   subroutine probar_orden_rk4(beta, h, fallos)
      real(rk), intent(in) :: beta
      real(rk), intent(in) :: h
      integer, intent(inout) :: fallos

      real(rk) :: x, v, error_x, estimacion_v, estimacion_x
      real(rk) :: error_paso, error_medio_paso, orden
      integer :: pasos
      character(len=24) :: etiqueta

      pasos = nint(tiempo_final / h)
      call integrar_desde_reposo(beta, h, pasos, x, v, error_paso, error_x, &
                                 estimacion_v, estimacion_x)
      call integrar_desde_reposo(beta, h / 2.0_rk, 2 * pasos, x, v, error_medio_paso, error_x, &
                                 estimacion_v, estimacion_x)

      orden = log(error_paso / error_medio_paso) / log(2.0_rk)

      write(etiqueta, '(A, I0)') 'rk4, beta = ', nint(beta)
      call verificar_cercano(trim(etiqueta) // ': orden observado con h y h/2', &
                             orden, 4.0_rk, 0.1_rk, fallos)

   end subroutine probar_orden_rk4

end program prueba_modelo

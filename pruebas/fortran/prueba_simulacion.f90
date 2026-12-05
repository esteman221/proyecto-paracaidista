! =============================================================================
! Archivo : prueba_simulacion.f90
! Proyecto: Simulación de caída amortiguada (pruebas de la implementación en
!           Fortran 2008)
!
! Propósito:
!   Probar la simulación de una caída y la localización del impacto
!   (src/fortran/simulacion.f90):
!     - simular_caida con m = 130 kg y H = 1500 m para beta = 0, 1, 10, 100
!       y 600 kg/s, con H = 1 mm (impacto dentro del primer paso) y con
!       H = 1.5 cm y beta = 2000 kg/s (paso limitado por 0.2 m / beta e
!       impacto en régimen transitorio): éxito, distancia final igual a la
!       altura, y tiempo y velocidad de impacto frente a la solución
!       analítica;
!     - el contador pasos_rk4 de simular_caida con H = 1 mm: debe sumar el
!       paso del bucle principal y las evaluaciones del refinamiento;
!     - refinar_impacto llamado directamente desde un estado exacto
!       anterior al suelo: dt entre 0 y h, distancia igual a la altura,
!       tiempo adicional y velocidad frente a la analítica, y cantidad de
!       evaluaciones de la bisección;
!     - los caminos de error: refinamiento incompleto, intervalo que no se
!       puede reducir, límite de pasos, paso temporal inválido y resultado
!       numérico no finito.
!
! Relación con el diseño (docs/disenno-algoritmo.md):
!   - §9.2: parámetros numéricos (se usan los valores por defecto de
!     configuracion_numerica(), salvo en los caminos de error).
!   - §9.5 y §9.6: simular_caida y sus motivos.
!   - §9.7: refinar_impacto; "La distancia final será una aproximación a la
!     altura. La precisión completa también depende del error acumulado
!     por los pasos RK4 anteriores."
!
! Tolerancias (ver cotas_impacto en solucion_analitica.f90):
!   - |x - H| <= v tolerancia_tiempo / 2 + 4 spacing(H): el punto medio del
!     intervalo final (de ancho <= 1e-8 s) dista del cruce a lo sumo
!     5e-9 s, que a la velocidad de impacto v son v * 5e-9 m.
!   - |t - T| <= 5e-9 s más el desplazamiento del cruce por el error de
!     RK4 en x (O(h⁴); el doble de su estimación) y el redondeo acumulado
!     al sumar h al tiempo y los incrementos a la distancia (media unidad de
!     spacing por paso). Con beta = 600 este redondeo llega a unos 4e-9 s.
!   - |v - v(T)| <= |a(T)| |t - T| + error de RK4 en v + redondeo de v,
!     con a(T) = g e^(-beta T / m). El redondeo es una unidad de spacing(v)
!     por paso, que RK4 amortigua con beta > 0 (ver redondeo_velocidad).
! =============================================================================
program prueba_simulacion
   use, intrinsic :: iso_fortran_env, only: int64
   use, intrinsic :: ieee_arithmetic, only: ieee_is_nan
   use constantes, only: rk
   use tipos, only: configuracion_numerica, resultado_caida, resultado_impacto
   use modelo, only: paso_rk4
   use simulacion, only: simular_caida, refinar_impacto
   use solucion_analitica, only: velocidad_analitica, distancia_analitica, &
                                 tiempo_impacto_analitico, paso_disenno, cotas_impacto
   use aserciones, only: verificar_cercano, verificar_verdadero, verificar_texto, verificar_entero
   implicit none

   ! Masa total del caso de estudio (80 + 50 kg), en kg.
   real(rk), parameter :: masa = 130.0_rk
   ! Altura del caso de estudio, en m.
   real(rk), parameter :: altura = 1500.0_rk
   ! Betas probados con H = 1500 m, en kg/s: los de prueba_modelo salvo
   ! 2000, que con esa altura llega a la velocidad límite y no muestra el
   ! error de RK4; se prueba con altura_transitoria.
   real(rk), parameter :: betas(5) = [0.0_rk, 1.0_rk, 10.0_rk, 100.0_rk, 600.0_rk]
   ! Altura menor que la que se recorre en el primer paso de caída libre
   ! (g h² / 2 ≈ 1.96 mm con h = 0.02 s): el impacto se refina desde el
   ! reposo, con x = 0.
   real(rk), parameter :: altura_primer_paso = 1.0e-3_rk
   ! Caso con beta > 10 m: h = 0.2 m / beta = 0.013 s en lugar de 0.02 s
   ! (q = 0.2). Con 1.5 cm el impacto llega en T ≈ 0.09 s, con
   ! beta T / m ≈ 1.4, cuando el error de RK4 en v todavía es apreciable
   ! (unos 6e-6 m/s). Si simular_caida usara un paso mayor que el del
   ! diseño, ese error crecería con h⁴ y superaría la cota, calculada con
   ! el paso del diseño.
   real(rk), parameter :: beta_transitoria = 2000.0_rk
   real(rk), parameter :: altura_transitoria = 0.015_rk
   ! Caso de refinar_impacto: beta y altura moderadas y un estado tomado de
   ! la solución exacta a 0.3 h del impacto.
   real(rk), parameter :: beta_refinamiento = 10.0_rk
   real(rk), parameter :: altura_refinamiento = 100.0_rk
   real(rk), parameter :: fraccion_previa = 0.3_rk

   type(configuracion_numerica) :: configuracion
   character(len=40) :: etiqueta
   integer :: fallos, i

   fallos = 0
   configuracion = configuracion_numerica()

   do i = 1, size(betas)
      write(etiqueta, '(A, I0)') 'simular_caida, beta = ', nint(betas(i))
      call probar_simular_caida(trim(etiqueta), altura, betas(i), configuracion, fallos)
   end do
   call probar_simular_caida('simular_caida, H = 1 mm, beta = 0', altura_primer_paso, 0.0_rk, &
                             configuracion, fallos)
   call probar_pasos_primer_paso(configuracion, fallos)
   call probar_simular_caida('simular_caida, H = 1.5 cm, beta = 2000', altura_transitoria, &
                             beta_transitoria, configuracion, fallos)

   call probar_refinar_impacto(configuracion, fallos)
   call probar_refinamiento_incompleto(configuracion, fallos)
   call probar_intervalo_irreducible(configuracion, fallos)
   call probar_limite_pasos(configuracion, fallos)
   call probar_paso_invalido(configuracion, fallos)
   call probar_resultado_no_finito(configuracion, fallos)
   call probar_oraculo_sin_convergencia(fallos)

   ! Única salida del programa: código distinto de 0 si algo falló.
   if (fallos > 0) error stop 1

contains

   ! --------------------------------------------------------------------------
   ! probar_simular_caida (§9.6)
   !
   ! Propósito:
   !   Simular una caída y comparar el impacto con el exacto. Primero se
   !   comprueba el propio oráculo: que x(T) = H con el T analítico.
   !
   ! Entradas:
   !   etiqueta      : prefijo de los nombres de las pruebas.
   !   altura_caida  : altura del salto, en m.
   !   beta          : constante de resistencia, en kg/s.
   !   configuracion : parámetros numéricos.
   !
   ! Entradas y salidas:
   !   fallos : contador de fallas del programa.
   ! --------------------------------------------------------------------------
   subroutine probar_simular_caida(etiqueta, altura_caida, beta, configuracion, fallos)
      character(len=*), intent(in) :: etiqueta
      real(rk), intent(in) :: altura_caida
      real(rk), intent(in) :: beta
      type(configuracion_numerica), intent(in) :: configuracion
      integer, intent(inout) :: fallos

      type(resultado_caida) :: resultado
      real(rk) :: tiempo, cota_tiempo, cota_distancia, cota_velocidad

      resultado = simular_caida(masa, altura_caida, beta, configuracion)
      tiempo = tiempo_impacto_analitico(masa, beta, altura_caida)
      call cotas_impacto(masa, beta, altura_caida, paso_disenno(masa, beta, configuracion), &
                         resultado%pasos_rk4, configuracion%tolerancia_tiempo, &
                         cota_tiempo, cota_distancia, cota_velocidad)

      ! Newton resuelve x(T) = H hasta el redondeo de x: unas pocas
      ! unidades de spacing(H).
      call verificar_cercano(etiqueta // ': oraculo x(T) = H', &
                             distancia_analitica(tiempo, masa, beta), altura_caida, &
                             4.0_rk * spacing(altura_caida), fallos)

      call verificar_verdadero(etiqueta // ': exito', resultado%exito, fallos)
      call verificar_texto(etiqueta // ': motivo', resultado%motivo, 'Impacto localizado', fallos)
      call verificar_cercano(etiqueta // ': x = H', resultado%x, altura_caida, cota_distancia, fallos)
      call verificar_cercano(etiqueta // ': t frente a la analitica', resultado%t, tiempo, &
                             cota_tiempo, fallos)
      call verificar_cercano(etiqueta // ': v frente a la analitica', resultado%v, &
                             velocidad_analitica(tiempo, masa, beta), cota_velocidad, fallos)

   end subroutine probar_simular_caida

   ! --------------------------------------------------------------------------
   ! probar_pasos_primer_paso (§9.6, §9.7)
   !
   ! Propósito:
   !   Comprobar que pasos_rk4 de simular_caida cuenta TODAS las llamadas a
   !   paso_rk4 (ver tipos.f90): las del bucle principal y las del
   !   refinamiento. Con H = 1 mm y beta = 0 el primer paso ya alcanza el
   !   suelo, así que el total se conoce sin depender de la integración:
   !     pasos = 1 (bucle principal)
   !           + techo(log2(h / tolerancia_tiempo)) (iteraciones de bisección)
   !           + 1 (evaluación final en el punto medio)
   !           = 1 + 21 + 1 = 23 con h = 0.02 s y 1e-8 s,
   !   con la misma cuenta de la bisección que probar_refinar_impacto. Si el
   !   contador no sumara el refinamiento daría 1, y sin la evaluación final,
   !   22. Las 21 iteraciones no llegan a max_refinamientos (80).
   !
   ! Entradas:
   !   configuracion : parámetros numéricos por defecto.
   !
   ! Entradas y salidas:
   !   fallos : contador de fallas del programa.
   ! --------------------------------------------------------------------------
   subroutine probar_pasos_primer_paso(configuracion, fallos)
      type(configuracion_numerica), intent(in) :: configuracion
      integer, intent(inout) :: fallos

      ! Pasos del bucle principal: el primero ya alcanza la altura (se
      ! comprueba abajo como precondición).
      integer, parameter :: pasos_bucle = 1
      ! Evaluación final de refinar_impacto en el punto medio del intervalo.
      integer, parameter :: evaluacion_final = 1

      type(resultado_caida) :: resultado
      real(rk) :: h, x_paso, v_paso
      integer :: iteraciones_biseccion, pasos_esperados

      h = paso_disenno(masa, 0.0_rk, configuracion)

      ! Precondición: un paso de duración h desde el reposo alcanza H, así
      ! que el bucle principal termina en su primer paso.
      call paso_rk4(0.0_rk, 0.0_rk, masa, 0.0_rk, h, x_paso, v_paso)
      call verificar_verdadero('simular_caida, H = 1 mm, beta = 0: precondicion un paso h alcanza H', &
                               x_paso >= altura_primer_paso, fallos)

      ! Cada iteración divide entre 2 el intervalo [0, h] hasta que su ancho
      ! no supera la tolerancia.
      iteraciones_biseccion = ceiling(log(h / configuracion%tolerancia_tiempo) / log(2.0_rk))
      pasos_esperados = pasos_bucle + iteraciones_biseccion + evaluacion_final

      resultado = simular_caida(masa, altura_primer_paso, 0.0_rk, configuracion)

      call verificar_entero('simular_caida, H = 1 mm, beta = 0: pasos de paso_rk4', &
                            int(resultado%pasos_rk4), pasos_esperados, fallos)

   end subroutine probar_pasos_primer_paso

   ! --------------------------------------------------------------------------
   ! estado_previo_al_impacto
   !
   ! Propósito:
   !   Preparar el estado exacto a fraccion_previa * h del impacto del caso
   !   de refinar_impacto, y el tiempo adicional exacto hasta el suelo.
   !
   ! Entradas:
   !   h : paso temporal, en s.
   !
   ! Salidas:
   !   x, v         : estado exacto antes del impacto, en m y m/s.
   !   dt_exacto    : tiempo exacto desde ese estado hasta el suelo, en s.
   !   tiempo       : instante exacto del impacto, en s.
   ! --------------------------------------------------------------------------
   pure subroutine estado_previo_al_impacto(h, x, v, dt_exacto, tiempo)
      real(rk), intent(in) :: h
      real(rk), intent(out) :: x
      real(rk), intent(out) :: v
      real(rk), intent(out) :: dt_exacto
      real(rk), intent(out) :: tiempo

      real(rk) :: tiempo_previo

      tiempo = tiempo_impacto_analitico(masa, beta_refinamiento, altura_refinamiento)
      tiempo_previo = tiempo - fraccion_previa * h
      dt_exacto = tiempo - tiempo_previo
      x = distancia_analitica(tiempo_previo, masa, beta_refinamiento)
      v = velocidad_analitica(tiempo_previo, masa, beta_refinamiento)

   end subroutine estado_previo_al_impacto

   ! --------------------------------------------------------------------------
   ! probar_refinar_impacto (§9.7)
   !
   ! Propósito:
   !   Llamar a refinar_impacto desde un estado exacto anterior al suelo y
   !   comprobar el resultado. Las cotas son las de cotas_impacto con las
   !   evaluaciones del refinamiento como pasos: aquí no hay error acumulado
   !   de pasos anteriores, así que sus términos de truncamiento y de
   !   redondeo acumulado sobran (suman menos de 1e-12 s) y la cota sigue
   !   siendo válida.
   !
   ! Cantidad de evaluaciones:
   !   La bisección divide el ancho h entre 2 hasta que no supera la
   !   tolerancia: k = techo(log2(h / tolerancia)) iteraciones (21 con
   !   h = 0.02 s y 1e-8 s, porque 0.02 / 2^21 ≈ 9.5e-9 s), más la
   !   evaluación final en el punto medio.
   !
   ! Entradas:
   !   configuracion : parámetros numéricos por defecto.
   !
   ! Entradas y salidas:
   !   fallos : contador de fallas del programa.
   ! --------------------------------------------------------------------------
   subroutine probar_refinar_impacto(configuracion, fallos)
      type(configuracion_numerica), intent(in) :: configuracion
      integer, intent(inout) :: fallos

      type(resultado_impacto) :: impacto
      real(rk) :: h, x, v, dt_exacto, tiempo, x_paso, v_paso
      real(rk) :: cota_tiempo, cota_distancia, cota_velocidad
      integer :: evaluaciones_esperadas

      h = paso_disenno(masa, beta_refinamiento, configuracion)
      call estado_previo_al_impacto(h, x, v, dt_exacto, tiempo)

      ! Precondiciones de §9.7: x < H y un paso de duración h alcanza H.
      call paso_rk4(x, v, masa, beta_refinamiento, h, x_paso, v_paso)
      call verificar_verdadero('refinar_impacto: precondicion x < H <= x tras un paso h', &
                               x < altura_refinamiento .and. x_paso >= altura_refinamiento, fallos)

      impacto = refinar_impacto(x, v, masa, beta_refinamiento, altura_refinamiento, h, &
                                configuracion%tolerancia_tiempo, configuracion%max_refinamientos)

      evaluaciones_esperadas = ceiling(log(h / configuracion%tolerancia_tiempo) / log(2.0_rk)) + 1
      call cotas_impacto(masa, beta_refinamiento, altura_refinamiento, h, &
                         int(impacto%evaluaciones_rk4, int64), configuracion%tolerancia_tiempo, &
                         cota_tiempo, cota_distancia, cota_velocidad)

      call verificar_verdadero('refinar_impacto: exito', impacto%exito, fallos)
      call verificar_texto('refinar_impacto: motivo', impacto%motivo, 'Impacto localizado', fallos)
      call verificar_verdadero('refinar_impacto: 0 <= dt <= h', &
                               impacto%dt >= 0.0_rk .and. impacto%dt <= h, fallos)
      call verificar_cercano('refinar_impacto: distancia = H', impacto%distancia, &
                             altura_refinamiento, cota_distancia, fallos)
      call verificar_cercano('refinar_impacto: dt frente a la analitica', impacto%dt, dt_exacto, &
                             cota_tiempo, fallos)
      call verificar_cercano('refinar_impacto: v frente a la analitica', impacto%velocidad, &
                             velocidad_analitica(tiempo, masa, beta_refinamiento), cota_velocidad, fallos)
      call verificar_entero('refinar_impacto: evaluaciones de paso_rk4', impacto%evaluaciones_rk4, &
                            evaluaciones_esperadas, fallos)

   end subroutine probar_refinar_impacto

   ! --------------------------------------------------------------------------
   ! probar_refinamiento_incompleto (§9.7)
   !
   ! Propósito:
   !   Con max_refinamientos = 5 el intervalo queda en h / 32 = 6.25e-4 s,
   !   mayor que la tolerancia: no hay éxito y el motivo es el inicial.
   !   Se hacen exactamente 5 evaluaciones, una por iteración y ninguna
   !   final; 6 indicarían una iteración de más.
   !
   ! Entradas y salidas:
   !   configuracion : parámetros por defecto (se usa una copia modificada).
   !   fallos        : contador de fallas del programa.
   ! --------------------------------------------------------------------------
   subroutine probar_refinamiento_incompleto(configuracion, fallos)
      type(configuracion_numerica), intent(in) :: configuracion
      integer, intent(inout) :: fallos

      type(resultado_impacto) :: impacto
      real(rk) :: h, x, v, dt_exacto, tiempo

      h = paso_disenno(masa, beta_refinamiento, configuracion)
      call estado_previo_al_impacto(h, x, v, dt_exacto, tiempo)

      impacto = refinar_impacto(x, v, masa, beta_refinamiento, altura_refinamiento, h, &
                                configuracion%tolerancia_tiempo, 5)

      call verificar_verdadero('refinar_impacto, 5 refinamientos: sin exito', &
                               .not. impacto%exito, fallos)
      call verificar_texto('refinar_impacto, 5 refinamientos: motivo', impacto%motivo, &
                           'Refinamiento incompleto', fallos)
      call verificar_entero('refinar_impacto, 5 refinamientos: evaluaciones', &
                            impacto%evaluaciones_rk4, 5, fallos)

   end subroutine probar_refinamiento_incompleto

   ! --------------------------------------------------------------------------
   ! probar_intervalo_irreducible (§9.7)
   !
   ! Propósito:
   !   Con una tolerancia de 1e-300 s, menor que la separación entre reales
   !   cercanos al cruce (spacing(0.006) ≈ 9e-19 s), la bisección llega a
   !   un intervalo cuyo punto medio coincide con un extremo. Ocurre tras
   !   unas 55 iteraciones, antes del máximo de 80.
   !
   ! Entradas y salidas:
   !   configuracion : parámetros por defecto.
   !   fallos        : contador de fallas del programa.
   ! --------------------------------------------------------------------------
   subroutine probar_intervalo_irreducible(configuracion, fallos)
      type(configuracion_numerica), intent(in) :: configuracion
      integer, intent(inout) :: fallos

      type(resultado_impacto) :: impacto
      real(rk) :: h, x, v, dt_exacto, tiempo

      h = paso_disenno(masa, beta_refinamiento, configuracion)
      call estado_previo_al_impacto(h, x, v, dt_exacto, tiempo)

      impacto = refinar_impacto(x, v, masa, beta_refinamiento, altura_refinamiento, h, &
                                1.0e-300_rk, configuracion%max_refinamientos)

      call verificar_verdadero('refinar_impacto, tolerancia 1e-300 s: sin exito', &
                               .not. impacto%exito, fallos)
      call verificar_texto('refinar_impacto, tolerancia 1e-300 s: motivo', impacto%motivo, &
                           'No se puede reducir mas el intervalo', fallos)

   end subroutine probar_intervalo_irreducible

   ! --------------------------------------------------------------------------
   ! probar_limite_pasos (§9.6)
   !
   ! Propósito:
   !   Con max_pasos = 10 (0.2 s de caída) no se llega a 1500 m: la
   !   simulación se detiene sin éxito y con el motivo inicial, tras
   !   exactamente 10 pasos.
   !
   ! Entradas y salidas:
   !   configuracion : parámetros por defecto (se usa una copia modificada).
   !   fallos        : contador de fallas del programa.
   ! --------------------------------------------------------------------------
   subroutine probar_limite_pasos(configuracion, fallos)
      type(configuracion_numerica), intent(in) :: configuracion
      integer, intent(inout) :: fallos

      type(configuracion_numerica) :: limitada
      type(resultado_caida) :: resultado

      limitada = configuracion
      limitada%max_pasos = 10_int64
      resultado = simular_caida(masa, altura, 0.0_rk, limitada)

      call verificar_verdadero('simular_caida, max_pasos = 10: sin exito', &
                               .not. resultado%exito, fallos)
      call verificar_texto('simular_caida, max_pasos = 10: motivo', resultado%motivo, &
                           'Limite de pasos alcanzado', fallos)
      call verificar_entero('simular_caida, max_pasos = 10: pasos de paso_rk4', &
                            int(resultado%pasos_rk4), 10, fallos)

   end subroutine probar_limite_pasos

   ! --------------------------------------------------------------------------
   ! probar_paso_invalido (§9.6)
   !
   ! Propósito:
   !   Con paso_maximo = 0, h = min(0, 0.2 m / beta) = 0: la simulación no
   !   avanza ningún paso y termina con "Paso temporal invalido".
   !
   ! Entradas y salidas:
   !   configuracion : parámetros por defecto (se usa una copia modificada).
   !   fallos        : contador de fallas del programa.
   ! --------------------------------------------------------------------------
   subroutine probar_paso_invalido(configuracion, fallos)
      type(configuracion_numerica), intent(in) :: configuracion
      integer, intent(inout) :: fallos

      type(configuracion_numerica) :: sin_paso
      type(resultado_caida) :: resultado

      sin_paso = configuracion
      sin_paso%paso_maximo = 0.0_rk
      resultado = simular_caida(masa, altura, beta_refinamiento, sin_paso)

      call verificar_verdadero('simular_caida, paso_maximo = 0: sin exito', &
                               .not. resultado%exito, fallos)
      call verificar_texto('simular_caida, paso_maximo = 0: motivo', resultado%motivo, &
                           'Paso temporal invalido', fallos)
      call verificar_entero('simular_caida, paso_maximo = 0: pasos de paso_rk4', &
                            int(resultado%pasos_rk4), 0, fallos)

   end subroutine probar_paso_invalido

   ! --------------------------------------------------------------------------
   ! probar_resultado_no_finito (§9.6, §9.7)
   !
   ! Propósito:
   !   Llegar al motivo "Resultado numerico no finito" con entradas finitas:
   !   con m = 1e-10 kg y beta = 1e300 kg/s, beta / m = 1e310 desborda a
   !   infinito y, desde el reposo, (beta / m) * 0 da NaN en la primera
   !   evaluación de calcular_derivadas.
   !     - simular_caida: h = min(0.02, 0.2 m / beta) = 2e-311 s, un real
   !       subnormal, positivo y finito, así que el paso es válido y el
   !       primer paso RK4 ya no es finito: una sola llamada a paso_rk4.
   !     - refinar_impacto con la tolerancia de 1e-8 s: el chequeo dentro de
   !       la bisección detiene todo en la primera evaluación. El contador
   !       (1 evaluación) distingue este chequeo del final, que daría el
   !       mismo motivo tras 22 evaluaciones si faltara el primero.
   !     - refinar_impacto con una tolerancia de 1 s, mayor que h: no hay
   !       bisección y el único chequeo posible es el de la evaluación final
   !       en dt = h / 2.
   !   Supone aritmética IEEE con subnormales (ver ejecutar_pruebas.sh).
   !
   ! Entradas y salidas:
   !   configuracion : parámetros por defecto.
   !   fallos        : contador de fallas del programa.
   ! --------------------------------------------------------------------------
   subroutine probar_resultado_no_finito(configuracion, fallos)
      type(configuracion_numerica), intent(in) :: configuracion
      integer, intent(inout) :: fallos

      ! Datos que desbordan beta / masa, en kg y kg/s.
      real(rk), parameter :: masa_minima = 1.0e-10_rk
      real(rk), parameter :: beta_enorme = 1.0e300_rk
      ! Altura del caso de refinar_impacto, en m, y tolerancia mayor que h,
      ! en s.
      real(rk), parameter :: altura_no_finita = 1.0_rk
      real(rk), parameter :: tolerancia_amplia = 1.0_rk

      type(resultado_caida) :: resultado
      type(resultado_impacto) :: impacto
      real(rk) :: h

      resultado = simular_caida(masa_minima, altura, beta_enorme, configuracion)
      call verificar_verdadero('simular_caida, beta / m desborda: sin exito', &
                               .not. resultado%exito, fallos)
      call verificar_texto('simular_caida, beta / m desborda: motivo', resultado%motivo, &
                           'Resultado numerico no finito', fallos)
      call verificar_entero('simular_caida, beta / m desborda: pasos de paso_rk4', &
                            int(resultado%pasos_rk4), 1, fallos)

      h = configuracion%paso_maximo
      impacto = refinar_impacto(0.0_rk, 0.0_rk, masa_minima, beta_enorme, altura_no_finita, h, &
                                configuracion%tolerancia_tiempo, configuracion%max_refinamientos)
      call verificar_verdadero('refinar_impacto, beta / m desborda: sin exito', &
                               .not. impacto%exito, fallos)
      call verificar_texto('refinar_impacto, beta / m desborda: motivo', impacto%motivo, &
                           'Resultado numerico no finito', fallos)
      call verificar_entero('refinar_impacto, beta / m desborda: evaluaciones', &
                            impacto%evaluaciones_rk4, 1, fallos)

      impacto = refinar_impacto(0.0_rk, 0.0_rk, masa_minima, beta_enorme, altura_no_finita, h, &
                                tolerancia_amplia, configuracion%max_refinamientos)
      call verificar_verdadero('refinar_impacto, sin biseccion, no finito: sin exito', &
                               .not. impacto%exito, fallos)
      call verificar_texto('refinar_impacto, sin biseccion, no finito: motivo', impacto%motivo, &
                           'Resultado numerico no finito', fallos)
      call verificar_entero('refinar_impacto, sin biseccion, no finito: evaluaciones', &
                            impacto%evaluaciones_rk4, 1, fallos)

   end subroutine probar_resultado_no_finito

   ! --------------------------------------------------------------------------
   ! probar_oraculo_sin_convergencia
   !
   ! Propósito:
   !   Comprobar el indicador de tiempo_impacto_analitico: si Newton no
   !   converge, devuelve NaN en lugar de un tiempo incorrecto. Con
   !   m = 1e4 kg, beta = 1e-25 kg/s y H = 1e-6 m, Newton parte de
   !   m / beta = 1e29 s y tras 100 iteraciones sigue en unos 0.06 s, lejos
   !   del tiempo de caída libre de 4.5e-4 s. Que el oráculo converja en
   !   los demás casos lo comprueba "oraculo x(T) = H" en
   !   probar_simular_caida, que falla si el tiempo es NaN.
   !
   ! Entradas y salidas:
   !   fallos : contador de fallas del programa.
   ! --------------------------------------------------------------------------
   subroutine probar_oraculo_sin_convergencia(fallos)
      integer, intent(inout) :: fallos

      call verificar_verdadero('oraculo, beta = 1e-25: sin convergencia devuelve NaN', &
                               ieee_is_nan(tiempo_impacto_analitico(1.0e4_rk, 1.0e-25_rk, 1.0e-6_rk)), &
                               fallos)

   end subroutine probar_oraculo_sin_convergencia

end program prueba_simulacion

! =============================================================================
! Archivo : solucion_analitica.f90
! Proyecto: Simulación de caída amortiguada (pruebas de la implementación en
!           Fortran 2008)
!
! Propósito:
!   Dar a las pruebas la solución exacta del modelo y las cotas de error con
!   que se comparan los resultados numéricos:
!     - velocidad y distancia en un instante, y tiempo de llegada al suelo;
!     - el paso temporal que elige el diseño;
!     - una estimación del error global de RK4 con paso fijo y las cotas del
!       tiempo, la distancia y la velocidad de un impacto simulado.
!   Solo lo usan las pruebas; el programa no depende de este módulo.
!
! Relación con el diseño:
!   - docs/modelo-matematico.md §9: soluciones analíticas para beta > 0 y
!     para beta = 0 (caída libre).
!   - docs/modelo-matematico.md §6: el impacto ocurre cuando x(T) = H.
!   - docs/disenno-algoritmo.md §8: RK4 con pendientes sin el factor h.
!   - docs/disenno-algoritmo.md §9.3: selección del paso.
!   - docs/disenno-algoritmo.md §9.7: la distancia final aproxima la altura
!     y la precisión también depende del error acumulado por RK4.
!   - §11: funciones puras, sin variables globales modificables.
!
! Notación:
!   lambda = beta / masa (1/s), v_lim = masa g / beta (velocidad límite),
!   z = lambda t (adimensional) y q = lambda h (fracción del tiempo
!   característico que cubre un paso; el diseño la limita a q <= 0.2).
! =============================================================================
module solucion_analitica
   use, intrinsic :: iso_fortran_env, only: int64
   use, intrinsic :: ieee_arithmetic, only: ieee_value, ieee_quiet_nan
   use constantes, only: rk, gravedad
   use tipos, only: configuracion_numerica
   implicit none
   private

   public :: velocidad_analitica
   public :: distancia_analitica
   public :: tiempo_impacto_analitico
   public :: paso_disenno
   public :: error_rk4_velocidad
   public :: error_rk4_distancia
   public :: redondeo_velocidad
   public :: cotas_impacto

   ! Por debajo de este valor de z, las fracciones de la solución se
   ! calculan con su serie de Taylor (ver fraccion_serie). Por encima, la
   ! fórmula cerrada de §9 pierde a lo sumo unos 3 bits por cancelación.
   real(rk), parameter :: umbral_serie = 0.5_rk
   ! Términos de la serie. Con z < 0.5, el primer término omitido es menor
   ! que 0.5**20 / 21! ≈ 2e-26, despreciable frente a la precisión doble.
   integer, parameter :: terminos_serie = 20
   ! Newton termina cuando la corrección es menor que esta fracción del
   ! tiempo. Es unas 450 veces el épsilon de máquina, por encima del ruido
   ! de redondeo de x(t) - H; tras esa corrección el error es cuadrático y
   ! queda en el nivel del redondeo.
   real(rk), parameter :: tolerancia_relativa_newton = 1.0e-13_rk
   ! Límite de Newton. En los casos de las pruebas (beta = 0 o beta >= 1)
   ! converge en 8 iteraciones o menos. Con beta muy pequeño la cota
   ! inicial m / beta queda muy lejos de la raíz, cada iteración apenas la
   ! reduce a la mitad y no alcanza: con m = 1e4 kg, beta = 1e-25 kg/s y
   ! H = 1e-6 m necesitaría más de 100.
   integer, parameter :: max_iteraciones_newton = 100

contains

   ! --------------------------------------------------------------------------
   ! fraccion_serie (auxiliar privada)
   !
   ! Propósito:
   !   Calcular sin cancelación numérica las fracciones de la solución
   !   exacta:
   !     orden = 1: (1 - e^(-z)) / z           = suma (-z)^n / (n + 1)!
   !     orden = 2: (z - 1 + e^(-z)) / z^2     = suma (-z)^n / (n + 2)!
   !   La forma cerrada resta números casi iguales cuando z es pequeño (en la
   !   distancia, z - 1 + e^(-z) ≈ z²/2 se obtiene restando términos de
   !   tamaño 1). La serie es alternante y sus términos decrecen rápido, así
   !   que no pierde precisión.
   !
   ! Entradas:
   !   z     : lambda t, con 0 <= z < umbral_serie.
   !   orden : 1 o 2, según la fracción.
   !
   ! Salida:
   !   suma : valor de la fracción.
   ! --------------------------------------------------------------------------
   pure function fraccion_serie(z, orden) result(suma)
      real(rk), intent(in) :: z
      integer, intent(in) :: orden
      real(rk) :: suma

      real(rk) :: termino
      integer :: n, k

      ! Primer término: 1 / orden!.
      termino = 1.0_rk
      do k = 2, orden
         termino = termino / real(k, rk)
      end do

      suma = termino
      do n = 1, terminos_serie - 1
         termino = termino * (-z) / real(n + orden, rk)
         suma = suma + termino
      end do

   end function fraccion_serie

   ! --------------------------------------------------------------------------
   ! velocidad_analitica (modelo-matematico.md §9)
   !
   ! Propósito:
   !   Velocidad exacta del modelo partiendo del reposo:
   !     beta > 0: v(t) = (m g / beta) (1 - e^(-beta t / m))
   !     beta = 0: v(t) = g t
   !   Con z pequeño se usa la forma equivalente v = g t (1 - e^(-z)) / z,
   !   que evita la cancelación de 1 - e^(-z).
   !
   ! Entradas:
   !   t    : tiempo desde el inicio del salto, en s (t >= 0).
   !   masa : masa total, en kg (> 0).
   !   beta : constante de resistencia, en kg/s (>= 0).
   !
   ! Salida:
   !   v : velocidad hacia abajo, en m/s.
   ! --------------------------------------------------------------------------
   pure function velocidad_analitica(t, masa, beta) result(v)
      real(rk), intent(in) :: t
      real(rk), intent(in) :: masa
      real(rk), intent(in) :: beta
      real(rk) :: v

      real(rk) :: z

      if (beta > 0.0_rk) then
         z = beta * t / masa
         if (z < umbral_serie) then
            v = gravedad * t * fraccion_serie(z, 1)
         else
            v = (masa * gravedad / beta) * (1.0_rk - exp(-z))
         end if
      else
         v = gravedad * t
      end if

   end function velocidad_analitica

   ! --------------------------------------------------------------------------
   ! distancia_analitica (modelo-matematico.md §9)
   !
   ! Propósito:
   !   Distancia exacta recorrida partiendo del reposo:
   !     beta > 0: x(t) = (m g / beta) t - (m² g / beta²) (1 - e^(-beta t / m))
   !     beta = 0: x(t) = g t² / 2
   !   Con z pequeño, la fórmula de §9 resta dos términos casi iguales y
   !   pierde casi todas las cifras (con z = 1e-4 quedarían unas 8). Por eso
   !   se usa la forma equivalente x = g t² (z - 1 + e^(-z)) / z², con la
   !   fracción calculada por serie.
   !
   ! Entradas:
   !   t    : tiempo desde el inicio del salto, en s (t >= 0).
   !   masa : masa total, en kg (> 0).
   !   beta : constante de resistencia, en kg/s (>= 0).
   !
   ! Salida:
   !   x : distancia recorrida hacia abajo, en m.
   ! --------------------------------------------------------------------------
   pure function distancia_analitica(t, masa, beta) result(x)
      real(rk), intent(in) :: t
      real(rk), intent(in) :: masa
      real(rk), intent(in) :: beta
      real(rk) :: x

      real(rk) :: z

      if (beta > 0.0_rk) then
         z = beta * t / masa
         if (z < umbral_serie) then
            x = gravedad * t**2 * fraccion_serie(z, 2)
         else
            x = (masa * gravedad / beta) * t &
                - (masa**2 * gravedad / beta**2) * (1.0_rk - exp(-z))
         end if
      else
         x = gravedad * t**2 / 2.0_rk
      end if

   end function distancia_analitica

   ! --------------------------------------------------------------------------
   ! tiempo_impacto_analitico (modelo-matematico.md §6)
   !
   ! Propósito:
   !   Resolver x(T) = H para obtener el instante exacto del impacto.
   !     beta = 0: T = raíz(2 H / g), directamente.
   !     beta > 0: método de Newton sobre f(T) = x(T) - H, con f'(T) = v(T).
   !   Convergencia: x(t) es creciente y convexa (x'' = g e^(-z) > 0). Si se
   !   parte de un T mayor que la raíz, cada corrección de Newton queda a la
   !   derecha de la raíz y se acerca a ella de forma monótona. Como
   !   1 - e^(-z) <= 1, x(t) >= v_lim (t - m / beta); por eso
   !   T0 = H / v_lim + m / beta cumple x(T0) >= H y sirve de inicio.
   !
   ! Entradas:
   !   masa   : masa total, en kg (> 0).
   !   beta   : constante de resistencia, en kg/s (>= 0).
   !   altura : altura del salto, en m (> 0).
   !
   ! Salida:
   !   t : tiempo de llegada al suelo, en s, o NaN si Newton no converge en
   !       max_iteraciones_newton iteraciones. Una función pura no puede
   !       tener argumentos de salida, así que NaN hace de indicador: toda
   !       comparación con él es falsa y la prueba que lo use falla, en lugar
   !       de aceptar un tiempo de referencia incorrecto en silencio.
   ! --------------------------------------------------------------------------
   pure function tiempo_impacto_analitico(masa, beta, altura) result(t)
      real(rk), intent(in) :: masa
      real(rk), intent(in) :: beta
      real(rk), intent(in) :: altura
      real(rk) :: t

      real(rk) :: correccion
      integer :: iteraciones
      logical :: convergido

      if (beta > 0.0_rk) then

         t = altura * beta / (masa * gravedad) + masa / beta
         convergido = .false.
         iteraciones = 0

         do while (.not. convergido .and. iteraciones < max_iteraciones_newton)
            correccion = (distancia_analitica(t, masa, beta) - altura) &
                         / velocidad_analitica(t, masa, beta)
            t = t - correccion
            convergido = abs(correccion) <= tolerancia_relativa_newton * t
            iteraciones = iteraciones + 1
         end do

         if (.not. convergido) then
            t = ieee_value(t, ieee_quiet_nan)
         end if

      else

         t = sqrt(2.0_rk * altura / gravedad)

      end if

   end function tiempo_impacto_analitico

   ! --------------------------------------------------------------------------
   ! paso_disenno (disenno-algoritmo.md §9.3)
   !
   ! Propósito:
   !   Paso temporal que el diseño elige para una simulación:
   !   h = min(paso_maximo, factor_paso m / beta) con beta > 0, y
   !   h = paso_maximo con beta = 0. Es la fórmula del diseño escrita como
   !   referencia de las pruebas, que la necesitan para integrar con el
   !   mismo paso y para estimar el error de RK4. Los valores salen de la
   !   configuración, no se repiten aquí.
   !
   ! Entradas:
   !   masa          : masa total, en kg (> 0).
   !   beta          : constante de resistencia, en kg/s (>= 0).
   !   configuracion : parámetros numéricos (paso_maximo y factor_paso).
   !
   ! Salida:
   !   h : paso temporal, en s.
   ! --------------------------------------------------------------------------
   pure function paso_disenno(masa, beta, configuracion) result(h)
      real(rk), intent(in) :: masa
      real(rk), intent(in) :: beta
      type(configuracion_numerica), intent(in) :: configuracion
      real(rk) :: h

      h = configuracion%paso_maximo
      if (beta > 0.0_rk) then
         h = min(h, configuracion%factor_paso * masa / beta)
      end if

   end function paso_disenno

   ! --------------------------------------------------------------------------
   ! error_rk4_velocidad
   !
   ! Propósito:
   !   Estimar el error global de la velocidad de RK4 tras integrar desde el
   !   reposo hasta el tiempo t con paso fijo h. Es el término principal de
   !   la expresión exacta del error para este modelo lineal:
   !     Con w = v - v_lim, el modelo es w' = -lambda w. Un paso de RK4
   !     (diseño §8) multiplica w por R(q) = 1 - q + q²/2 - q³/6 + q⁴/24,
   !     y la solución exacta lo multiplica por e^(-q). Como
   !     R(q) - e^(-q) = q⁵/120 + O(q⁶), tras n = t / h pasos
   !       v_rk4 - v = -v_lim (R^n - e^(-z)) ≈ -v_lim n (q⁵/120) e^(-z),
   !     y con v_lim lambda = g y n q = z queda
   !       |error de v| ≈ g t e^(-lambda t) q⁴ / 120.
   !   Es O(h⁴), como corresponde a RK4. El término siguiente es relativo
   !   (5/6) q, a lo sumo 17 % con q <= 0.2; las pruebas usan el doble de
   !   esta estimación como cota.
   !   Con beta = 0 la aceleración es constante y RK4 es exacto (salvo
   !   redondeo), así que la estimación es 0.
   !
   ! Entradas:
   !   t    : tiempo final, en s (múltiplo de h).
   !   masa : masa total, en kg (> 0).
   !   beta : constante de resistencia, en kg/s (>= 0).
   !   h    : paso temporal fijo, en s (> 0).
   !
   ! Salida:
   !   error : estimación de |v_rk4(t) - v(t)|, en m/s.
   ! --------------------------------------------------------------------------
   pure function error_rk4_velocidad(t, masa, beta, h) result(error)
      real(rk), intent(in) :: t
      real(rk), intent(in) :: masa
      real(rk), intent(in) :: beta
      real(rk), intent(in) :: h
      real(rk) :: error

      real(rk) :: lambda, q

      if (beta > 0.0_rk) then
         lambda = beta / masa
         q = lambda * h
         error = gravedad * t * exp(-lambda * t) * q**4 / 120.0_rk
      else
         error = 0.0_rk
      end if

   end function error_rk4_velocidad

   ! --------------------------------------------------------------------------
   ! error_rk4_distancia
   !
   ! Propósito:
   !   Estimar el error global de la distancia de RK4 en las mismas
   !   condiciones que error_rk4_velocidad. Para este modelo, la suma de las
   !   pendientes de distancia de RK4 da exactamente
   !     x_rk4 - x = -(v_rk4 - v) / lambda,
   !   porque 1 - R(q) = q (1 - q/2 + q²/6 - q³/24) y ese factor es el mismo
   !   con el que RK4 avanza la distancia. Por eso
   !     |error de x| ≈ g t e^(-lambda t) h q³ / 120.
   !   El error de la distancia crece y luego vuelve a cero, como el de la
   !   velocidad: con lambda t grande, RK4 recorre la misma distancia total
   !   que la solución exacta.
   !
   ! Entradas y salida: como error_rk4_velocidad; el error está en m.
   ! --------------------------------------------------------------------------
   pure function error_rk4_distancia(t, masa, beta, h) result(error)
      real(rk), intent(in) :: t
      real(rk), intent(in) :: masa
      real(rk), intent(in) :: beta
      real(rk), intent(in) :: h
      real(rk) :: error

      if (beta > 0.0_rk) then
         error = error_rk4_velocidad(t, masa, beta, h) * masa / beta
      else
         error = 0.0_rk
      end if

   end function error_rk4_distancia

   ! --------------------------------------------------------------------------
   ! redondeo_velocidad
   !
   ! Propósito:
   !   Acotar el error de redondeo acumulado en la velocidad tras integrar
   !   con paso fijo desde el reposo. Cada paso redondea a lo sumo una
   !   unidad de spacing(v) (media en la suma final y otro tanto en el
   !   incremento). Un error ya cometido se propaga como una perturbación
   !   de w = v - v_lim, que RK4 multiplica por R(q) en cada paso siguiente,
   !   así que el acumulado tras n pasos es como mucho
   !     spacing(v) (1 + R + ... + R^(n-1)) <= spacing(v) min(n, 1 / (1 - R)).
   !   Con beta = 0, R = 1 y queda n spacing(v); con beta > 0 los errores
   !   viejos se amortiguan y el acumulado se estabiliza en unas 1 / q
   !   unidades (unas 11 con beta = 600 y h = 0.02 s).
   !   1 - R = q (1 - q/2 + q²/6 - q³/24) se calcula en esa forma para no
   !   restar números casi iguales.
   !
   ! Entradas:
   !   pasos     : cantidad de pasos de la integración.
   !   masa      : masa total, en kg (> 0).
   !   beta      : constante de resistencia, en kg/s (>= 0).
   !   h         : paso temporal, en s (> 0).
   !   velocidad : mayor velocidad de la integración, en m/s (la final,
   !               porque v crece desde el reposo).
   !
   ! Salida:
   !   redondeo : cota del error de redondeo de v, en m/s.
   ! --------------------------------------------------------------------------
   pure function redondeo_velocidad(pasos, masa, beta, h, velocidad) result(redondeo)
      integer(int64), intent(in) :: pasos
      real(rk), intent(in) :: masa
      real(rk), intent(in) :: beta
      real(rk), intent(in) :: h
      real(rk), intent(in) :: velocidad
      real(rk) :: redondeo

      ! Cantidad efectiva de unidades de spacing acumuladas.
      real(rk) :: unidades, q

      unidades = real(pasos, rk)
      if (beta > 0.0_rk) then
         q = beta * h / masa
         unidades = min(unidades, 1.0_rk / (q * (1.0_rk - q / 2.0_rk + q**2 / 6.0_rk - q**3 / 24.0_rk)))
      end if

      redondeo = unidades * spacing(velocidad)

   end function redondeo_velocidad

   ! --------------------------------------------------------------------------
   ! cotas_impacto
   !
   ! Propósito:
   !   Acotar cuánto pueden diferir del impacto exacto el tiempo, la
   !   distancia y la velocidad que devuelve simular_caida (o la caída final
   !   de buscar_beta). Cada término es una fuente de error identificada:
   !
   !   1. Localización (§9.7): refinar_impacto termina con un intervalo
   !      [a, b] de ancho <= tolerancia_tiempo que contiene el cruce y
   !      devuelve su punto medio, a lo sumo a tolerancia_tiempo / 2 del
   !      cruce. Al comparar x con la altura en la bisección, el redondeo de
   !      x (unas pocas unidades de spacing(H)) puede mover el cruce; se
   !      cuentan 4.
   !   2. Truncamiento de RK4: el error de x desplaza el cruce en
   !      error_x / v (se usa el doble de la estimación, ver
   !      error_rk4_velocidad). El de v se suma a la velocidad.
   !   3. Redondeo acumulado en los pasos:
   !      - el tiempo se acumula sumando h: cada suma redondea a lo sumo
   !        media unidad de spacing(T). Con h constante, ese redondeo se
   !        repite igual en cada paso y puede sumarse sin cancelarse;
   !      - la distancia también suma un incremento casi constante cuando v
   !        está cerca de v_lim: media unidad de spacing(H) por paso, que
   !        mueve el cruce en spacing(H) / (2 v);
   !      - la velocidad: ver redondeo_velocidad.
   !   La velocidad hereda además el error del tiempo a través de la
   !   aceleración en el impacto, a = g e^(-lambda T).
   !
   !   Son cotas de peor caso: los redondeos se suman sin cancelación y el
   !   punto medio se supone en el extremo de lo posible. La localización
   !   suele dominar; su cota es justa y el error observado llega a un 90 %
   !   de ella (con H = 1 mm, donde el cruce queda cerca del borde del
   !   intervalo final).
   !
   ! Entradas:
   !   masa, beta, altura : datos de la simulación (kg, kg/s, m).
   !   h                  : paso temporal de la simulación, en s.
   !   pasos              : total de llamadas a paso_rk4 (pasos_rk4).
   !   tolerancia_tiempo  : tolerancia temporal del impacto, en s.
   !
   ! Salidas:
   !   cota_tiempo    : cota de |t - T|, en s.
   !   cota_distancia : cota de |x - H|, en m.
   !   cota_velocidad : cota de |v - v(T)|, en m/s.
   ! --------------------------------------------------------------------------
   pure subroutine cotas_impacto(masa, beta, altura, h, pasos, tolerancia_tiempo, &
                                 cota_tiempo, cota_distancia, cota_velocidad)
      real(rk), intent(in) :: masa
      real(rk), intent(in) :: beta
      real(rk), intent(in) :: altura
      real(rk), intent(in) :: h
      integer(int64), intent(in) :: pasos
      real(rk), intent(in) :: tolerancia_tiempo
      real(rk), intent(out) :: cota_tiempo
      real(rk), intent(out) :: cota_distancia
      real(rk), intent(out) :: cota_velocidad

      ! Tiempo (s), velocidad (m/s) y aceleración (m/s²) en el impacto exacto.
      real(rk) :: tiempo, velocidad, aceleracion
      ! Redondeo de la distancia al compararla con la altura, en m.
      real(rk) :: redondeo_altura
      real(rk) :: n

      tiempo = tiempo_impacto_analitico(masa, beta, altura)
      velocidad = velocidad_analitica(tiempo, masa, beta)
      aceleracion = gravedad * exp(-beta * tiempo / masa)
      redondeo_altura = 4.0_rk * spacing(altura)
      n = real(pasos, rk)

      cota_distancia = velocidad * tolerancia_tiempo / 2.0_rk + redondeo_altura

      cota_tiempo = tolerancia_tiempo / 2.0_rk &
                    + (redondeo_altura + 2.0_rk * error_rk4_distancia(tiempo, masa, beta, h)) / velocidad &
                    + n * (spacing(tiempo) + spacing(altura) / velocidad) / 2.0_rk

      cota_velocidad = aceleracion * cota_tiempo &
                       + 2.0_rk * error_rk4_velocidad(tiempo, masa, beta, h) &
                       + redondeo_velocidad(pasos, masa, beta, h, velocidad)

   end subroutine cotas_impacto

end module solucion_analitica

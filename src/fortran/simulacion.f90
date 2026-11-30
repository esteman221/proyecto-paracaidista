! =============================================================================
! Archivo : simulacion.f90
! Proyecto: Simulación de caída amortiguada (implementación en Fortran 2008)
!
! Propósito:
!   Simular una caída completa desde el reposo con beta fijo, avanzando con
!   pasos RK4 hasta llegar al suelo, y localizar el instante de llegada
!   dentro del último paso para que el tiempo, la distancia y la velocidad
!   de impacto correspondan al mismo instante.
!
! Relación con el diseño (docs/disenno-algoritmo.md):
!   - §9.1 a §9.6: simular_caida
!     (diagrama docs/diagramas/04-simular-caida.svg).
!   - §9.5 y §9.7: refinar_impacto
!     (diagrama docs/diagramas/05-refinar-impacto.svg).
!   - §10.7: primera de las dos bisecciones del algoritmo; aquí la variable
!     buscada es el tiempo adicional dentro del último paso.
!   - §11: funciones puras, sin entrada/salida ni variables globales
!     modificables; los datos viajan por argumentos y resultados.
! =============================================================================
module simulacion
   use, intrinsic :: iso_fortran_env, only: int64
   use, intrinsic :: ieee_arithmetic, only: ieee_is_finite
   use constantes, only: rk, largo_motivo
   use tipos, only: configuracion_numerica, resultado_impacto, resultado_caida
   use modelo, only: paso_rk4
   implicit none
   private

   public :: refinar_impacto
   public :: simular_caida

contains

   ! --------------------------------------------------------------------------
   ! refinar_impacto (§9.7, diagrama 05)
   !
   ! Propósito:
   !   Encontrar por bisección el tiempo adicional dt, entre 0 y h, en el que
   !   la distancia recorrida alcanza la altura. Todas las evaluaciones parten
   !   del mismo estado (x, v) anterior al impacto: se integra un único paso
   !   RK4 de duración variable, en lugar de acumular pasos pequeños.
   !
   ! Entradas:
   !   x                 : distancia recorrida antes del impacto, en m.
   !   v                 : velocidad antes del impacto, en m/s.
   !   masa              : masa total, en kg.
   !   beta              : constante de resistencia, en kg/s.
   !   altura            : altura del salto, en m.
   !   h                 : duración del paso que alcanzó el suelo, en s.
   !   tolerancia_tiempo : ancho máximo aceptado del intervalo, en s.
   !   max_refinamientos : máximo de iteraciones de bisección.
   !
   ! Salida (impacto, tipo resultado_impacto):
   !   exito      : verdadero si el intervalo quedó dentro de la tolerancia
   !                y el estado final es finito.
   !   motivo     : "Impacto localizado" o la causa del fallo.
   !   dt         : tiempo adicional desde el estado (x, v), en s.
   !   distancia  : distancia en el instante de impacto, en m.
   !   velocidad  : velocidad en el instante de impacto, en m/s.
   !   evaluaciones_rk4 : llamadas a paso_rk4 (contador fuera del diseño).
   !
   ! Precondiciones (§9.7):
   !   x < altura; un paso RK4 de duración h desde (x, v) alcanza o supera la
   !   altura; tolerancia_tiempo > 0; max_refinamientos > 0; entradas finitas.
   !
   ! Postcondiciones:
   !   Si exito, 0 <= dt <= h y la distancia aproxima la altura. Si no hay
   !   éxito, dt, distancia y velocidad no representan un impacto válido.
   ! --------------------------------------------------------------------------
   pure function refinar_impacto(x, v, masa, beta, altura, h, &
                                 tolerancia_tiempo, max_refinamientos) result(impacto)
      real(rk), intent(in) :: x
      real(rk), intent(in) :: v
      real(rk), intent(in) :: masa
      real(rk), intent(in) :: beta
      real(rk), intent(in) :: altura
      real(rk), intent(in) :: h
      real(rk), intent(in) :: tolerancia_tiempo
      integer,  intent(in) :: max_refinamientos
      type(resultado_impacto) :: impacto

      ! Extremos del intervalo [a, b] de tiempo adicional, en s: con dt = a
      ! todavía no se llega al suelo; con dt = b ya se alcanzó la altura.
      real(rk) :: a, b, medio
      real(rk) :: dt, x_impacto, v_impacto
      real(rk) :: x_prueba, v_prueba
      integer :: iteraciones
      logical :: fallo, exito
      character(len=largo_motivo) :: motivo
      ! Contador fuera del diseño (solo informativo, ver tipos.f90).
      integer :: evaluaciones_rk4

      a = 0.0_rk
      b = h
      iteraciones = 0
      fallo = .false.

      dt = 0.0_rk
      x_impacto = x
      v_impacto = v
      motivo = 'Refinamiento incompleto'
      evaluaciones_rk4 = 0

      do while ((b - a) > tolerancia_tiempo &
                .and. iteraciones < max_refinamientos &
                .and. .not. fallo)

         medio = a + (b - a) / 2.0_rk

         ! El diseño pregunta "medio = a O medio = b". Se escribe como
         ! "medio no está estrictamente entre a y b" para no comparar reales
         ! con igualdad (-Wcompare-reals). Es equivalente porque
         ! a <= medio <= b: el punto medio redondeado nunca sale del
         ! intervalo, así que no estar dentro equivale a coincidir con un
         ! extremo. Ocurre cuando ya no hay reales representables entre a y b.
         if (.not. (medio > a .and. medio < b)) then

            fallo = .true.
            motivo = 'No se puede reducir mas el intervalo'

         else

            ! Siempre desde el estado original (x, v), con duración medio.
            call paso_rk4(x, v, masa, beta, medio, x_prueba, v_prueba)
            evaluaciones_rk4 = evaluaciones_rk4 + 1

            if (.not. (ieee_is_finite(x_prueba) .and. ieee_is_finite(v_prueba))) then

               fallo = .true.
               motivo = 'Resultado numerico no finito'

            else

               if (x_prueba < altura) then
                  a = medio
               else
                  b = medio
               end if

            end if

         end if

         iteraciones = iteraciones + 1

      end do

      exito = (.not. fallo) .and. ((b - a) <= tolerancia_tiempo)

      if (exito) then

         dt = a + (b - a) / 2.0_rk

         call paso_rk4(x, v, masa, beta, dt, x_impacto, v_impacto)
         evaluaciones_rk4 = evaluaciones_rk4 + 1

         if (.not. (ieee_is_finite(x_impacto) .and. ieee_is_finite(v_impacto))) then
            exito = .false.
            motivo = 'Resultado numerico no finito'
         else
            motivo = 'Impacto localizado'
         end if

      end if
      ! Sin éxito se conservan exito = falso y el motivo del fallo o del
      ! refinamiento incompleto (rama "No" del diagrama 05).

      impacto%exito = exito
      impacto%motivo = motivo
      impacto%dt = dt
      impacto%distancia = x_impacto
      impacto%velocidad = v_impacto
      impacto%evaluaciones_rk4 = evaluaciones_rk4

   end function refinar_impacto

   ! --------------------------------------------------------------------------
   ! simular_caida (§9.6, diagrama 04)
   !
   ! Propósito:
   !   Calcular el tiempo y la velocidad de llegada al suelo para una masa
   !   total, una altura y un beta fijos, partiendo del reposo (§9.4).
   !   Avanza con paso_rk4 de duración fija h; cuando un paso alcanza o
   !   supera la altura, conserva el estado anterior y delega en
   !   refinar_impacto la localización del instante de llegada (§9.5).
   !
   ! Entradas:
   !   masa          : masa total, en kg.
   !   altura        : altura del salto, en m.
   !   beta          : constante de resistencia, en kg/s.
   !   configuracion : parámetros numéricos (paso_maximo, factor_paso,
   !                   max_pasos, tolerancia_tiempo y max_refinamientos).
   !
   ! Salida (resultado, tipo resultado_caida):
   !   exito     : verdadero solo si se localizó un impacto válido.
   !   motivo    : "Impacto localizado" o la causa del fallo.
   !   t         : tiempo de llegada, en s.
   !   x         : distancia recorrida al llegar (aproxima la altura), en m.
   !   v         : velocidad de llegada, en m/s.
   !   pasos_rk4 : total de llamadas a paso_rk4, bucle principal más
   !               refinamiento (contador fuera del diseño).
   !
   ! Precondiciones (§9.4):
   !   Entradas finitas; masa > 0; altura > 0; beta >= 0; configuración
   !   numérica válida (valores positivos). Se validan antes de llamar.
   !
   ! Postcondiciones:
   !   t, x y v solo representan un impacto cuando exito es verdadero (§9.6).
   ! --------------------------------------------------------------------------
   pure function simular_caida(masa, altura, beta, configuracion) result(resultado)
      real(rk), intent(in) :: masa
      real(rk), intent(in) :: altura
      real(rk), intent(in) :: beta
      type(configuracion_numerica), intent(in) :: configuracion
      type(resultado_caida) :: resultado

      ! Estado de la caída: tiempo (s), distancia (m) y velocidad (m/s).
      real(rk) :: t, x, v
      ! Paso temporal fijo de la simulación, en s, y estado tras un paso.
      real(rk) :: h
      real(rk) :: x_nuevo, v_nuevo
      ! Pasos RK4 del bucle principal; se compara con max_pasos (int64).
      integer(int64) :: pasos
      logical :: terminado, exito
      character(len=largo_motivo) :: motivo
      type(resultado_impacto) :: impacto
      ! Contador fuera del diseño (solo informativo, ver tipos.f90).
      integer :: evaluaciones_refinamiento

      t = 0.0_rk
      x = 0.0_rk
      v = 0.0_rk
      pasos = 0_int64

      terminado = .false.
      exito = .false.
      motivo = 'Limite de pasos alcanzado'
      evaluaciones_refinamiento = 0

      h = configuracion%paso_maximo

      ! Con resistencia, el paso se limita a una fracción del tiempo
      ! característico masa / beta (§9.3). El diseño escribe la fracción
      ! como el literal 0.2; aquí se toma de configuracion%factor_paso
      ! (valor por defecto 0.2, ver tipos.f90). Con beta = 0 se conserva h.
      if (beta > 0.0_rk) then
         h = min(h, configuracion%factor_paso * masa / beta)
      end if

      ! Un paso no finito o no positivo impediría avanzar; sin este caso se
      ! mantiene terminado = falso.
      if (.not. ieee_is_finite(h) .or. h <= 0.0_rk) then
         terminado = .true.
         motivo = 'Paso temporal invalido'
      end if

      do while (.not. terminado .and. pasos < configuracion%max_pasos)

         call paso_rk4(x, v, masa, beta, h, x_nuevo, v_nuevo)
         pasos = pasos + 1_int64

         if (.not. (ieee_is_finite(x_nuevo) .and. ieee_is_finite(v_nuevo))) then

            terminado = .true.
            motivo = 'Resultado numerico no finito'

         else

            if (x_nuevo >= altura) then

               ! El paso llegó al suelo: se refina desde el estado anterior
               ! (x, v), que todavía no se ha reemplazado. Solo se pasan los
               ! dos parámetros de refinamiento que necesita (§9.6).
               impacto = refinar_impacto(x, v, masa, beta, altura, h, &
                                         configuracion%tolerancia_tiempo, &
                                         configuracion%max_refinamientos)
               evaluaciones_refinamiento = impacto%evaluaciones_rk4

               terminado = .true.
               exito = impacto%exito
               motivo = impacto%motivo

               if (exito) then
                  t = t + impacto%dt
                  x = impacto%distancia
                  v = impacto%velocidad
               end if
               ! Sin éxito se conservan el estado anterior y el motivo del
               ! error (rama "No" del diagrama 04).

            else

               ! Si sumar h ya no cambia t (h despreciable frente a t), el
               ! tiempo quedaría detenido y el bucle no terminaría por altura.
               if (t + h <= t) then
                  terminado = .true.
                  motivo = 'El tiempo no puede avanzar'
               else
                  x = x_nuevo
                  v = v_nuevo
                  t = t + h
               end if

            end if

         end if

      end do

      resultado%exito = exito
      resultado%motivo = motivo
      resultado%t = t
      resultado%x = x
      resultado%v = v
      resultado%pasos_rk4 = pasos + int(evaluaciones_refinamiento, int64)

   end function simular_caida

end module simulacion

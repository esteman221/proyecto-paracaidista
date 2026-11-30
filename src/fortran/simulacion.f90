! =============================================================================
! Archivo : simulacion.f90
! Proyecto: Simulación de caída amortiguada (implementación en Fortran 2008)
!
! Propósito:
!   Localizar el instante de llegada al suelo dentro del último paso RK4,
!   para que el tiempo, la distancia y la velocidad de impacto correspondan
!   al mismo instante.
!
! Relación con el diseño (docs/disenno-algoritmo.md):
!   - §9.5 y §9.7: refinar_impacto
!     (diagrama docs/diagramas/05-refinar-impacto.svg).
!   - §10.7: primera de las dos bisecciones del algoritmo; aquí la variable
!     buscada es el tiempo adicional dentro del último paso.
!   - §11: funciones puras, sin entrada/salida ni variables globales
!     modificables; los datos viajan por argumentos y resultados.
! =============================================================================
module simulacion
   use, intrinsic :: ieee_arithmetic, only: ieee_is_finite
   use constantes, only: rk, largo_motivo
   use tipos, only: resultado_impacto
   use modelo, only: paso_rk4
   implicit none
   private

   public :: refinar_impacto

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

end module simulacion

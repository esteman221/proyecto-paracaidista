! =============================================================================
! Archivo : modelo.f90
! Proyecto: Simulación de caída amortiguada (implementación en Fortran 2008)
!
! Propósito:
!   Contener el modelo físico de la caída: la evaluación de las derivadas
!   del sistema dx/dt = v, dv/dt = g - (beta / m) v.
!
! Relación con el diseño:
!   - docs/modelo-matematico.md §5: ecuaciones diferenciales del modelo.
!   - docs/disenno-algoritmo.md §7: calcular_derivadas
!     (diagrama docs/diagramas/02-calcular-derivadas.svg).
!   - §11: las funciones son puras; no leen ni imprimen datos y no usan
!     variables globales modificables.
! =============================================================================
module modelo
   use constantes, only: rk, gravedad
   implicit none
   private

   public :: calcular_derivadas

contains

   ! --------------------------------------------------------------------------
   ! calcular_derivadas (§7, diagrama 02)
   !
   ! Propósito:
   !   Evaluar las tasas de cambio del estado de la caída para una velocidad
   !   dada. Solo evalúa; no modifica el estado ni avanza el tiempo.
   !
   ! Entradas:
   !   v    : velocidad hacia abajo, en m/s.
   !   masa : masa total (paracaidista + equipo), en kg.
   !   beta : constante de resistencia del paracaídas, en kg/s.
   !
   ! Salidas:
   !   derivada_distancia : dx/dt = v, en m/s.
   !   derivada_velocidad : dv/dt = g - (beta / masa) * v, en m/s².
   !
   ! Precondiciones:
   !   masa > 0 y finita; beta >= 0 y finita; v finita.
   !
   ! Postcondiciones:
   !   Con entradas que cumplen las precondiciones, ambas salidas son
   !   finitas. La posición y el tiempo no intervienen porque el modelo
   !   no depende explícitamente de ellos (§8).
   ! --------------------------------------------------------------------------
   pure subroutine calcular_derivadas(v, masa, beta, derivada_distancia, derivada_velocidad)
      real(rk), intent(in)  :: v
      real(rk), intent(in)  :: masa
      real(rk), intent(in)  :: beta
      real(rk), intent(out) :: derivada_distancia
      real(rk), intent(out) :: derivada_velocidad

      derivada_distancia = v
      derivada_velocidad = gravedad - (beta / masa) * v

   end subroutine calcular_derivadas

end module modelo

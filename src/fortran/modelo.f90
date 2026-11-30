! =============================================================================
! Archivo : modelo.f90
! Proyecto: Simulación de caída amortiguada (implementación en Fortran 2008)
!
! Propósito:
!   Contener el modelo físico de la caída y su integración numérica: la
!   evaluación de las derivadas del sistema dx/dt = v,
!   dv/dt = g - (beta / m) v, y un paso de Runge-Kutta de cuarto orden.
!
! Relación con el diseño:
!   - docs/modelo-matematico.md §5: ecuaciones diferenciales del modelo.
!   - docs/disenno-algoritmo.md §7: calcular_derivadas
!     (diagrama docs/diagramas/02-calcular-derivadas.svg).
!   - docs/disenno-algoritmo.md §8: paso_rk4
!     (diagrama docs/diagramas/03-paso-rk4.svg).
!   - §11: las funciones son puras; no leen ni imprimen datos y no usan
!     variables globales modificables.
! =============================================================================
module modelo
   use constantes, only: rk, gravedad
   implicit none
   private

   public :: calcular_derivadas
   public :: paso_rk4

contains

   ! --------------------------------------------------------------------------
   ! calcular_derivadas (§7, diagrama 02)
   !
   ! Propósito:
   !   Evaluar las tasas de cambio del estado de la caída para una velocidad
   !   dada. Solo evalúa; no modifica el estado ni avanza el tiempo.
   !
   ! Forma:
   !   El diseño la describe como una FUNCION que devuelve el par
   !   (derivada_distancia, derivada_velocidad). Fortran no tiene tuplas y
   !   una función devuelve un solo valor, así que se implementa como
   !   subrutina pura con dos argumentos intent(out). Es equivalente: no
   !   tiene efectos secundarios y sus únicos resultados son esas salidas.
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
   !   finitas salvo desbordamiento: si beta / masa excede el mayor real
   !   representable (por ejemplo, masa = 1e-10 y beta = 1e300), el cociente
   !   es infinito y derivada_velocidad puede resultar infinita o NaN. Esta
   !   subrutina no lo comprueba; quien llama verifica la finitud de los
   !   resultados, como ya hacen simular_caida y refinar_impacto. La
   !   posición y el tiempo no intervienen porque el modelo no depende
   !   explícitamente de ellos (§8).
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

   ! --------------------------------------------------------------------------
   ! paso_rk4 (§8, diagrama 03)
   !
   ! Propósito:
   !   Avanzar el estado (x, v) un intervalo de duración h con el método de
   !   Runge-Kutta de cuarto orden. Los valores k son pendientes y no
   !   incluyen el factor h (convención de §8). Como las derivadas no
   !   dependen de la posición ni del tiempo, cada evaluación solo necesita
   !   la velocidad intermedia (v2, v3, v4).
   !
   ! Forma:
   !   El diseño la describe como una FUNCION que devuelve el par
   !   (x_nuevo, v_nuevo). Fortran no tiene tuplas y una función devuelve
   !   un solo valor, así que se implementa como subrutina pura con dos
   !   argumentos intent(out). Es equivalente: no tiene efectos secundarios
   !   y sus únicos resultados son esas salidas.
   !
   ! Entradas:
   !   x    : distancia recorrida hacia abajo al inicio del paso, en m.
   !   v    : velocidad hacia abajo al inicio del paso, en m/s.
   !   masa : masa total, en kg.
   !   beta : constante de resistencia, en kg/s.
   !   h    : duración del paso temporal, en s.
   !
   ! Salidas:
   !   x_nuevo : distancia al final del paso, en m.
   !   v_nuevo : velocidad al final del paso, en m/s.
   !
   ! Precondiciones:
   !   masa > 0; beta >= 0; x, v y h finitos; h >= 0. Las salidas deben ser
   !   variables distintas de las entradas.
   !
   ! Postcondiciones:
   !   x y v no se modifican (intent(in)): las cuatro evaluaciones parten
   !   del mismo estado y el estado nuevo se calcula al final. El tiempo no
   !   se actualiza aquí; eso corresponde a simular_caida.
   ! --------------------------------------------------------------------------
   pure subroutine paso_rk4(x, v, masa, beta, h, x_nuevo, v_nuevo)
      real(rk), intent(in)  :: x
      real(rk), intent(in)  :: v
      real(rk), intent(in)  :: masa
      real(rk), intent(in)  :: beta
      real(rk), intent(in)  :: h
      real(rk), intent(out) :: x_nuevo
      real(rk), intent(out) :: v_nuevo

      ! Pendientes de distancia (k1x..k4x, en m/s) y de velocidad
      ! (k1v..k4v, en m/s²), y velocidades intermedias (v2..v4, en m/s).
      real(rk) :: k1x, k1v
      real(rk) :: k2x, k2v
      real(rk) :: k3x, k3v
      real(rk) :: k4x, k4v
      real(rk) :: v2, v3, v4

      ! Primera evaluación: al inicio del intervalo.
      call calcular_derivadas(v, masa, beta, k1x, k1v)

      ! Segunda evaluación: a mitad del intervalo con la pendiente k1.
      v2 = v + (h / 2.0_rk) * k1v
      call calcular_derivadas(v2, masa, beta, k2x, k2v)

      ! Tercera evaluación: a mitad del intervalo con la pendiente k2.
      v3 = v + (h / 2.0_rk) * k2v
      call calcular_derivadas(v3, masa, beta, k3x, k3v)

      ! Cuarta evaluación: al final del intervalo con la pendiente k3.
      v4 = v + h * k3v
      call calcular_derivadas(v4, masa, beta, k4x, k4v)

      ! Actualización con el promedio ponderado de las cuatro pendientes.
      x_nuevo = x + (h / 6.0_rk) * (k1x + 2.0_rk * k2x + 2.0_rk * k3x + k4x)
      v_nuevo = v + (h / 6.0_rk) * (k1v + 2.0_rk * k2v + 2.0_rk * k3v + k4v)

   end subroutine paso_rk4

end module modelo

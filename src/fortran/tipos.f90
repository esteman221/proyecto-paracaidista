! =============================================================================
! Archivo : tipos.f90
! Proyecto: Simulación de caída amortiguada (implementación en Fortran 2008)
!
! Propósito:
!   Definir los tipos derivados con los que se comunican las funciones del
!   núcleo numérico: la configuración numérica y los resultados del
!   refinamiento del impacto, de una simulación y de la búsqueda de beta.
!
! Relación con el diseño (docs/disenno-algoritmo.md):
!   - configuracion_numerica: parámetros de §9.2 (simulación e impacto) y
!     de §10.2 (búsqueda de beta).
!   - resultado_impacto : lo que devuelve refinar_impacto (§9.7,
!     diagrama 05-refinar-impacto.svg).
!   - resultado_caida   : lo que devuelve simular_caida (§9.6,
!     diagrama 04-simular-caida.svg).
!   - resultado_busqueda: lo que devuelve buscar_beta (§10.6,
!     diagrama 06-buscar-beta.svg).
!   - §11: los datos viajan por parámetros y resultados. Los tipos son
!     registros simples, sin procedimientos ligados ni herencia, porque el
!     proyecto sigue programación estructurada y no orientada a objetos.
!
! Contadores de trabajo:
!   Los componentes evaluaciones_rk4, pasos_rk4 y simulaciones NO forman
!   parte del diseño. Se agregan solo para que el demo de latencia de
!   investigacion/ pueda informar cuántas simulaciones y llamadas a
!   paso_rk4 se hicieron. Se calculan aparte y no intervienen en ninguna
!   decisión del algoritmo.
! =============================================================================
module tipos
   use, intrinsic :: iso_fortran_env, only: int64
   use constantes, only: rk, largo_motivo
   implicit none
   private

   public :: configuracion_numerica
   public :: resultado_impacto
   public :: resultado_caida
   public :: resultado_busqueda

   ! --------------------------------------------------------------------------
   ! Parámetros numéricos del algoritmo. Los valores por defecto son los
   ! propuestos en §9.2 y §10.2; configuracion_numerica() los entrega todos.
   ! --------------------------------------------------------------------------
   type :: configuracion_numerica
      ! Paso temporal máximo de RK4, en s (§9.2, §9.3).
      real(rk) :: paso_maximo = 0.02_rk
      ! Factor de escala temporal, adimensional (§9.2, §9.3): con beta > 0
      ! el paso se limita a factor_paso * masa / beta. El pseudocódigo de
      ! §9.6 escribe 0.2 como literal, pero la tabla de §9.2 lo presenta
      ! como un parámetro numérico más; por decisión del equipo se guarda
      ! aquí, para poder ajustarlo sin modificar simular_caida
      ! (principio abierto/cerrado).
      real(rk) :: factor_paso = 0.2_rk
      ! Ancho máximo aceptado del intervalo del impacto, en s (§9.2, §9.7).
      real(rk) :: tolerancia_tiempo = 1.0e-8_rk
      ! Máximo de pasos RK4 del bucle principal de una simulación (§9.2).
      ! Se usa un entero de 64 bits por holgura en los contadores.
      integer(int64) :: max_pasos = 10000000_int64
      ! Máximo de iteraciones de bisección del impacto (§9.2, §9.7).
      integer :: max_refinamientos = 80
      ! Tolerancia de la velocidad de impacto, en m/s (§10.2).
      real(rk) :: tolerancia_velocidad = 1.0e-6_rk
      ! Máximo de duplicaciones del límite superior de beta (§10.2, §10.4).
      integer :: max_expansiones = 60
      ! Máximo de iteraciones de bisección sobre beta (§10.2, §10.5).
      integer :: max_busqueda = 80
   end type configuracion_numerica

   ! --------------------------------------------------------------------------
   ! Resultado de refinar_impacto (§9.7): tiempo adicional dt dentro del
   ! último paso y el estado en el instante de llegada.
   ! --------------------------------------------------------------------------
   type :: resultado_impacto
      ! Verdadero solo si el impacto quedó localizado con la tolerancia.
      logical :: exito = .false.
      ! Causa del resultado ("Impacto localizado" o la del fallo).
      character(len=largo_motivo) :: motivo = ''
      ! Tiempo adicional desde el estado anterior al impacto, en s.
      real(rk) :: dt = 0.0_rk
      ! Distancia recorrida en el instante de impacto, en m.
      real(rk) :: distancia = 0.0_rk
      ! Velocidad hacia abajo en el instante de impacto, en m/s.
      real(rk) :: velocidad = 0.0_rk
      ! Contador (fuera del diseño): llamadas a paso_rk4 hechas durante
      ! el refinamiento, incluida la evaluación final.
      integer :: evaluaciones_rk4 = 0
   end type resultado_impacto

   ! --------------------------------------------------------------------------
   ! Resultado de simular_caida (§9.6). Su valor por defecto,
   ! resultado_caida(), representa el SIN_RESULTADO del diseño (§10.6):
   ! sin éxito, sin motivo y con el estado en cero.
   ! --------------------------------------------------------------------------
   type :: resultado_caida
      ! Verdadero solo si la caída terminó en un impacto válido.
      logical :: exito = .false.
      ! Causa del resultado ("Impacto localizado" o la del fallo).
      character(len=largo_motivo) :: motivo = ''
      ! Tiempo de llegada al suelo, en s.
      real(rk) :: t = 0.0_rk
      ! Distancia recorrida al llegar al suelo, en m (aproxima la altura).
      real(rk) :: x = 0.0_rk
      ! Velocidad de llegada, en m/s.
      real(rk) :: v = 0.0_rk
      ! Contador (fuera del diseño): TOTAL de llamadas a paso_rk4 de la
      ! simulación, sumando el bucle principal y el refinamiento.
      integer(int64) :: pasos_rk4 = 0_int64
   end type resultado_caida

   ! --------------------------------------------------------------------------
   ! Resultado de buscar_beta (§10.6). Beta y caida solo representan una
   ! solución cuando exito es verdadero.
   ! --------------------------------------------------------------------------
   type :: resultado_busqueda
      ! Verdadero solo si se encontró beta dentro de la tolerancia.
      logical :: exito = .false.
      ! Causa del resultado ("Resistencia encontrada", etc.).
      character(len=largo_motivo) :: motivo = ''
      ! Constante de resistencia encontrada (o el último candidato), en kg/s.
      real(rk) :: beta = 0.0_rk
      ! Resultado de la última simulación (el "resultado" del diseño).
      type(resultado_caida) :: caida
      ! Contador (fuera del diseño): simulaciones completas ejecutadas.
      integer :: simulaciones = 0
      ! Contador (fuera del diseño): suma de pasos_rk4 de todas las
      ! simulaciones ejecutadas en la búsqueda.
      integer(int64) :: pasos_rk4 = 0_int64
   end type resultado_busqueda

end module tipos

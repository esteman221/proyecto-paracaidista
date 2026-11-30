! =============================================================================
! Archivo : busqueda.f90
! Proyecto: Simulación de caída amortiguada (implementación en Fortran 2008)
!
! Propósito:
!   Encontrar automáticamente la constante de resistencia beta que hace que
!   la velocidad de llegada al suelo coincida, dentro de una tolerancia, con
!   la velocidad objetivo. Beta lo calcula siempre el algoritmo: no es un
!   dato del usuario ni un valor fijo en el código (modelo-matematico.md §8).
!
! Relación con el diseño (docs/disenno-algoritmo.md):
!   - §10.1 a §10.6: buscar_beta
!     (diagrama docs/diagramas/06-buscar-beta.svg).
!   - §10.7: segunda de las dos bisecciones del algoritmo; aquí la variable
!     buscada es beta y cada evaluación es una simulación completa.
!   - §11: función pura, sin entrada/salida ni variables globales
!     modificables; los datos viajan por argumentos y resultados.
! =============================================================================
module busqueda
   use, intrinsic :: iso_fortran_env, only: int64
   use, intrinsic :: ieee_arithmetic, only: ieee_is_finite
   use constantes, only: rk, gravedad, tiempo_referencia, largo_motivo
   use tipos, only: configuracion_numerica, resultado_caida, resultado_busqueda
   use simulacion, only: simular_caida
   implicit none
   private

   public :: buscar_beta

contains

   ! --------------------------------------------------------------------------
   ! buscar_beta (§10.6, diagrama 06)
   !
   ! Propósito:
   !   Buscar un beta >= 0 tal que |v_impacto(beta) - objetivo| <= tolerancia.
   !   Primero comprueba la viabilidad con la caída libre (§10.3); después
   !   encierra la solución duplicando un límite superior (§10.4) y la
   !   refina por bisección (§10.5). La velocidad de impacto disminuye al
   !   aumentar beta: una velocidad excesiva pide más resistencia.
   !
   ! Entradas:
   !   masa          : masa total, en kg.
   !   altura        : altura del salto, en m.
   !   objetivo      : velocidad de llegada deseada, en m/s (8 / 3.6).
   !   configuracion : parámetros numéricos; aquí se usan
   !                   tolerancia_velocidad, max_expansiones y max_busqueda,
   !                   y el resto llega a simular_caida.
   !
   ! Salida (busqueda, tipo resultado_busqueda):
   !   exito        : verdadero solo si se encontró beta con la tolerancia.
   !   motivo       : "Resistencia encontrada", "Objetivo alcanzado sin
   !                  resistencia" o la causa del fallo.
   !   beta         : beta encontrado (o el último candidato), en kg/s.
   !   caida        : resultado de la última simulación (tiempo, distancia
   !                  y velocidad de impacto).
   !   simulaciones : simulaciones ejecutadas (contador fuera del diseño).
   !   pasos_rk4    : suma de pasos_rk4 de esas simulaciones (contador
   !                  fuera del diseño).
   !
   ! Precondiciones (§10.6):
   !   masa > 0, altura > 0 y objetivo > 0, finitos; configuración válida.
   !   Se validan antes de llamar.
   !
   ! Postcondiciones:
   !   beta y caida solo deben presentarse como solución cuando exito es
   !   verdadero. Con éxito, beta >= 0 y |caida%v - objetivo| <= tolerancia.
   ! --------------------------------------------------------------------------
   pure function buscar_beta(masa, altura, objetivo, configuracion) result(busqueda)
      real(rk), intent(in) :: masa
      real(rk), intent(in) :: altura
      real(rk), intent(in) :: objetivo
      type(configuracion_numerica), intent(in) :: configuracion
      type(resultado_busqueda) :: busqueda

      logical :: exito, continuar, intervalo_encontrado
      character(len=largo_motivo) :: motivo
      ! Candidato actual y límites del intervalo que encierra la solución,
      ! en kg/s.
      real(rk) :: beta, inferior, superior, medio
      ! Tolerancia (m/s), velocidad de caída libre (m/s) y error de la
      ! velocidad de impacto respecto al objetivo (m/s). El nombre "error"
      ! es el del diseño; en Fortran no es palabra reservada.
      real(rk) :: tolerancia, velocidad_libre, error
      type(resultado_caida) :: resultado
      integer :: duplicaciones, iteraciones
      ! Contadores fuera del diseño (solo informativos, ver tipos.f90).
      integer :: simulaciones
      integer(int64) :: pasos_rk4

      exito = .false.
      continuar = .true.
      beta = 0.0_rk
      resultado = resultado_caida()   ! SIN_RESULTADO del diseño
      motivo = 'Busqueda incompleta'
      simulaciones = 0
      pasos_rk4 = 0_int64

      tolerancia = configuracion%tolerancia_velocidad

      ! ----------------------------------------------------------------------
      ! Viabilidad (§10.3): con beta >= 0 la mayor velocidad de llegada
      ! posible es la de caída libre, raíz(2 g H).
      ! ----------------------------------------------------------------------
      velocidad_libre = sqrt(2.0_rk * gravedad * altura)

      if (.not. ieee_is_finite(velocidad_libre)) then

         continuar = .false.
         motivo = 'Fallo numerico al comprobar viabilidad'

      else

         if (velocidad_libre < objetivo - tolerancia) then

            continuar = .false.
            motivo = 'Velocidad objetivo inalcanzable'

         else

            if (abs(velocidad_libre - objetivo) <= tolerancia) then

               ! El objetivo coincide con la caída libre: basta beta = 0
               ! (beta ya vale 0) y se comprueba con una simulación.
               resultado = simular_caida(masa, altura, 0.0_rk, configuracion)
               simulaciones = simulaciones + 1
               pasos_rk4 = pasos_rk4 + resultado%pasos_rk4

               continuar = .false.

               if (resultado%exito) then
                  exito = abs(resultado%v - objetivo) <= tolerancia

                  if (exito) then
                     motivo = 'Objetivo alcanzado sin resistencia'
                  else
                     motivo = 'Revisar precision de la simulacion'
                  end if
               else
                  motivo = resultado%motivo
               end if

            end if

         end if

      end if

      if (continuar) then

         ! -------------------------------------------------------------------
         ! Construcción del intervalo (§10.4). Con beta = 0 la velocidad es
         ! excesiva (se descartó arriba el caso límite), así que el límite
         ! inferior 0 queda del lado "velocidad excesiva". El superior empieza
         ! en masa / (1 s) y se duplica hasta obtener una velocidad menor que
         ! el objetivo.
         ! -------------------------------------------------------------------
         inferior = 0.0_rk
         superior = masa / tiempo_referencia
         duplicaciones = 0
         intervalo_encontrado = .false.

         do while (continuar .and. .not. intervalo_encontrado)

            ! Bloque de comprobación y simulación del diagrama 06. El
            ! pseudocódigo de §10.6 anida la clasificación del error dentro de
            ! estos SINO; aquí, como en el diagrama, se separa con la
            ! selección "¿continuar?" que sigue. Ambas formas ejecutan las
            ! mismas operaciones en el mismo orden.
            if (.not. ieee_is_finite(superior) .or. superior <= 0.0_rk) then

               continuar = .false.
               motivo = 'Limite superior invalido'

            else

               beta = superior
               resultado = simular_caida(masa, altura, beta, configuracion)
               simulaciones = simulaciones + 1
               pasos_rk4 = pasos_rk4 + resultado%pasos_rk4

               if (.not. resultado%exito) then
                  continuar = .false.
                  motivo = resultado%motivo
               end if

            end if

            if (continuar) then

               error = resultado%v - objetivo

               ! Clasificación del error: primero la tolerancia.
               if (abs(error) <= tolerancia) then

                  exito = .true.
                  continuar = .false.
                  motivo = 'Resistencia encontrada'

               else if (error < 0.0_rk) then

                  ! Velocidad insuficiente: la solución queda encerrada
                  ! entre inferior y superior.
                  intervalo_encontrado = .true.

               else

                  ! Velocidad todavía excesiva: hace falta más resistencia.
                  if (duplicaciones < configuracion%max_expansiones) then
                     superior = 2.0_rk * superior
                     duplicaciones = duplicaciones + 1
                  else
                     continuar = .false.
                     motivo = 'No se pudo encerrar la solucion'
                  end if

               end if

            end if
            ! Si continuar es falso se conserva el motivo del error.

         end do

         ! -------------------------------------------------------------------
         ! Bisección (§10.5). Invariante: con beta = inferior la velocidad es
         ! excesiva y con beta = superior es insuficiente.
         ! -------------------------------------------------------------------
         iteraciones = 0

         do while (continuar &
                   .and. intervalo_encontrado &
                   .and. iteraciones < configuracion%max_busqueda)

            medio = inferior + (superior - inferior) / 2.0_rk

            ! Bloque de comprobación y simulación del diagrama 06.
            ! El diseño pregunta "medio = inferior O medio = superior". Se
            ! escribe como "medio no está estrictamente entre los extremos"
            ! para no comparar reales con igualdad (-Wcompare-reals). Es
            ! equivalente porque inferior <= medio <= superior: el punto medio
            ! redondeado nunca sale del intervalo.
            if (.not. (medio > inferior .and. medio < superior)) then

               continuar = .false.
               motivo = 'No se puede reducir mas el intervalo'

            else

               beta = medio
               resultado = simular_caida(masa, altura, beta, configuracion)
               simulaciones = simulaciones + 1
               pasos_rk4 = pasos_rk4 + resultado%pasos_rk4

               if (.not. resultado%exito) then
                  continuar = .false.
                  motivo = resultado%motivo
               end if

            end if

            if (continuar) then

               error = resultado%v - objetivo

               ! Clasificación del error: primero la tolerancia.
               if (abs(error) <= tolerancia) then

                  exito = .true.
                  continuar = .false.
                  motivo = 'Resistencia encontrada'

               else if (error > 0.0_rk) then

                  ! Velocidad excesiva: la solución tiene más resistencia.
                  inferior = medio

               else

                  ! Velocidad insuficiente: la solución tiene menos
                  ! resistencia.
                  superior = medio

               end if

            end if
            ! Si continuar es falso se conserva el motivo del error.

            iteraciones = iteraciones + 1

         end do

         ! Si continuar sigue verdadero, el bucle terminó por agotar las
         ! iteraciones sin cumplir la tolerancia.
         if (continuar) then
            motivo = 'Limite de iteraciones de busqueda alcanzado'
         end if

      end if
      ! Si no hizo falta buscar, se conservan el resultado o el motivo del
      ! error de la comprobación de viabilidad.

      busqueda%exito = exito
      busqueda%motivo = motivo
      busqueda%beta = beta
      busqueda%caida = resultado
      busqueda%simulaciones = simulaciones
      busqueda%pasos_rk4 = pasos_rk4

   end function buscar_beta

end module busqueda

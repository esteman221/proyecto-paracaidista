! =============================================================================
! Archivo : validacion.f90
! Proyecto: Simulación de caída amortiguada (implementación en Fortran 2008)
!
! Propósito:
!   Comprobar que los datos del usuario cumplen las restricciones del
!   problema antes de iniciar la búsqueda de beta, y calcular la masa total.
!
! Relación con el diseño (docs/disenno-algoritmo.md):
!   - §2 "Entradas del usuario": valores finitos; masa del paracaidista y
!     altura positivas; masa del equipo cero o positiva.
!   - §5: validar_datos devuelve el indicador de validez, la causa del error
!     y la masa total.
!   - Diagrama docs/diagramas/07-entrada-datos.svg, parte validar_datos.
!   - §11: la validación es lógica pura y no lee ni imprime nada. Se separa
!     de entrada_salida.f90 por responsabilidad única: la lectura solo
!     convierte texto en números y esta función decide si esos números son
!     datos aceptables para el modelo. Así puede probarse sin consola.
! =============================================================================
module validacion
   use, intrinsic :: ieee_arithmetic, only: ieee_is_finite
   use constantes, only: rk, largo_motivo
   implicit none
   private

   public :: validar_datos

contains

   ! --------------------------------------------------------------------------
   ! validar_datos (§2 y §5, diagrama 07)
   !
   ! Propósito:
   !   Verificar que los tres datos sean finitos y tengan signos válidos, y
   !   calcular la masa total comprobando que la suma también sea finita.
   !
   ! Entradas:
   !   masa_persona : masa del paracaidista, en kg.
   !   masa_equipo  : masa del equipo, en kg.
   !   altura       : altura inicial del salto, en m.
   !
   ! Salidas:
   !   valido     : verdadero solo si los datos cumplen todas las condiciones.
   !   motivo     : "Datos validos" o la causa por la que se rechazan.
   !   masa_total : masa_persona + masa_equipo, en kg. Solo debe usarse
   !                cuando valido es verdadero.
   !
   ! Precondiciones:
   !   Ninguna: cualquier valor real, incluso infinito o NaN, es aceptado
   !   como entrada; justamente esta función es la que los clasifica.
   !
   ! Postcondiciones:
   !   Si valido, masa_persona > 0, masa_equipo >= 0, altura > 0 y
   !   masa_total es finita y positiva.
   ! --------------------------------------------------------------------------
   pure subroutine validar_datos(masa_persona, masa_equipo, altura, valido, motivo, masa_total)
      real(rk), intent(in) :: masa_persona
      real(rk), intent(in) :: masa_equipo
      real(rk), intent(in) :: altura
      logical, intent(out) :: valido
      character(len=largo_motivo), intent(out) :: motivo
      real(rk), intent(out) :: masa_total

      ! Valores iniciales del diagrama: se parte de "no válido" y solo el
      ! camino que supera todas las comprobaciones lo cambia.
      valido = .false.
      masa_total = 0.0_rk
      motivo = 'Datos invalidos'

      ! Primero la finitud: con NaN las comparaciones de signo siempre son
      ! falsas y darían un mensaje engañoso, por eso se separa esta causa.
      if (ieee_is_finite(masa_persona) .and. ieee_is_finite(masa_equipo) &
          .and. ieee_is_finite(altura)) then

         if (masa_persona > 0.0_rk .and. masa_equipo >= 0.0_rk &
             .and. altura > 0.0_rk) then

            masa_total = masa_persona + masa_equipo

            ! Dos masas finitas muy grandes pueden desbordar al sumarse
            ! (por ejemplo 1e308 + 1e308), y el núcleo exige masa finita.
            if (ieee_is_finite(masa_total)) then
               valido = .true.
               motivo = 'Datos validos'
            else
               motivo = 'La suma de masas no es finita'
            end if

         else

            motivo = 'Persona y altura deben ser positivas; equipo no negativo'

         end if

      else

         motivo = 'Los valores deben ser finitos'

      end if

   end subroutine validar_datos

end module validacion

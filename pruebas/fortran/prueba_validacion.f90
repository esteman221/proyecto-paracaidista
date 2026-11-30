! =============================================================================
! Archivo : prueba_validacion.f90
! Proyecto: Simulación de caída amortiguada (pruebas de la implementación en
!           Fortran 2008)
!
! Propósito:
!   Probar la validación de las entradas sin pasar por la consola:
!     - validar_datos (src/fortran/validacion.f90): rechazo de masas de la
!       persona y alturas no positivas, de masas del equipo negativas, de
!       valores no finitos y de una suma de masas que desborda, con el
!       motivo exacto; aceptación de la masa del equipo 0 y del caso de
!       estudio, con su masa total;
!     - convertir_texto_a_real (src/fortran/entrada_salida.f90): textos que
!       son un único número y textos que no lo son.
!
! Relación con el diseño (docs/disenno-algoritmo.md):
!   - §2 "Entradas del usuario": valores numéricos y finitos; masa de la
!     persona y altura positivas; masa del equipo cero o positiva.
!   - §5: validar_datos devuelve validez, causa y masa total.
!   - Diagrama 07-entrada-datos.svg: cada entrada completa debe convertirse
!     a un número.
!
! Tolerancias:
!   Todas las comparaciones son exactas (tolerancia 0): los valores
!   esperados son enteros o fracciones binarias exactas (80, 130, 1500,
!   1000, 0.5), que la lectura y la suma obtienen sin redondeo. 1e-5 no es
!   exacto en binario, pero la lectura y el literal 1.0e-5_rk lo redondean
!   al mismo real más cercano.
! =============================================================================
program prueba_validacion
   use, intrinsic :: ieee_arithmetic, only: ieee_value, ieee_is_finite, ieee_positive_inf, &
                                            ieee_negative_inf, ieee_quiet_nan
   use constantes, only: rk, largo_motivo
   use validacion, only: validar_datos
   use entrada_salida, only: convertir_texto_a_real
   use aserciones, only: verificar_cercano, verificar_verdadero, verificar_texto
   implicit none

   ! Motivos de validar_datos, tal como los escribe el código.
   character(len=*), parameter :: motivo_signos = &
      'Persona y altura deben ser positivas; equipo no negativo'
   character(len=*), parameter :: motivo_finitos = 'Los valores deben ser finitos'
   character(len=*), parameter :: motivo_suma = 'La suma de masas no es finita'
   character(len=*), parameter :: motivo_validos = 'Datos validos'

   ! Datos del caso de estudio: masas en kg y altura en m.
   real(rk), parameter :: persona = 80.0_rk
   real(rk), parameter :: equipo = 50.0_rk
   real(rk), parameter :: altura = 1500.0_rk
   ! Masas finitas cuya suma desborda (el mayor real es ≈ 1.8e308).
   real(rk), parameter :: masa_enorme = 1.0e308_rk

   ! Valores no finitos, generados con ieee_value porque no tienen literal.
   real(rk) :: infinito, menos_infinito, no_numero
   integer :: fallos

   fallos = 0
   infinito = ieee_value(1.0_rk, ieee_positive_inf)
   menos_infinito = ieee_value(1.0_rk, ieee_negative_inf)
   no_numero = ieee_value(1.0_rk, ieee_quiet_nan)

   ! Signos (§2).
   call probar_rechazo('masa de la persona 0', 0.0_rk, equipo, altura, motivo_signos, fallos)
   call probar_rechazo('masa de la persona -1', -1.0_rk, equipo, altura, motivo_signos, fallos)
   call probar_rechazo('altura 0', persona, equipo, 0.0_rk, motivo_signos, fallos)
   call probar_rechazo('altura -1', persona, equipo, -1.0_rk, motivo_signos, fallos)
   call probar_rechazo('masa del equipo -1', persona, -1.0_rk, altura, motivo_signos, fallos)

   ! Finitud (§2). Con NaN todas las comparaciones de signo son falsas, así
   ! que también se comprueba que el motivo sea el de finitud y no el de
   ! signos.
   call probar_rechazo('masa de la persona Inf', infinito, equipo, altura, motivo_finitos, fallos)
   call probar_rechazo('masa del equipo -Inf', persona, menos_infinito, altura, motivo_finitos, fallos)
   call probar_rechazo('altura Inf', persona, equipo, infinito, motivo_finitos, fallos)
   call probar_rechazo('masa de la persona NaN', no_numero, equipo, altura, motivo_finitos, fallos)
   call probar_rechazo('masa del equipo NaN', persona, no_numero, altura, motivo_finitos, fallos)
   call probar_rechazo('altura NaN', persona, equipo, no_numero, motivo_finitos, fallos)
   call probar_rechazo('masas 1e308 + 1e308', masa_enorme, masa_enorme, altura, motivo_suma, fallos)

   ! Datos válidos.
   call probar_aceptacion('masa del equipo 0', persona, 0.0_rk, altura, persona, fallos)
   call probar_aceptacion('caso de estudio', persona, equipo, altura, persona + equipo, fallos)

   ! Conversión de texto: textos que son un único número.
   call probar_conversion_aceptada('"80"', '80', 80.0_rk, fallos)
   call probar_conversion_aceptada('"  80  "', '  80  ', 80.0_rk, fallos)
   call probar_conversion_aceptada('80 entre tabuladores', achar(9) // '80' // achar(9), 80.0_rk, fallos)
   call probar_conversion_aceptada('"1.5e3"', '1.5e3', 1500.0_rk, fallos)
   call probar_conversion_aceptada('"1d3"', '1d3', 1000.0_rk, fallos)
   call probar_conversion_aceptada('".5"', '.5', 0.5_rk, fallos)
   call probar_conversion_aceptada('"+80"', '+80', 80.0_rk, fallos)
   call probar_conversion_aceptada('"1e-5"', '1e-5', 1.0e-5_rk, fallos)
   call probar_conversion_infinito(fallos)

   ! Conversión de texto: textos que no son un único número.
   call probar_conversion_rechazada('"abc"', 'abc', fallos)
   call probar_conversion_rechazada('""', '', fallos)
   call probar_conversion_rechazada('"80 abc"', '80 abc', fallos)
   call probar_conversion_rechazada('"80,5"', '80,5', fallos)
   call probar_conversion_rechazada('"3*5"', '3*5', fallos)
   call probar_conversion_rechazada('"80+5"', '80+5', fallos)
   call probar_conversion_rechazada('"1e"', '1e', fallos)
   call probar_conversion_rechazada('"--5"', '--5', fallos)

   ! Única salida del programa: código distinto de 0 si algo falló.
   if (fallos > 0) error stop 1

contains

   ! --------------------------------------------------------------------------
   ! probar_rechazo (§2, §5)
   !
   ! Propósito:
   !   Comprobar que validar_datos rechaza unos datos con el motivo exacto.
   !
   ! Entradas:
   !   caso                         : descripción de los datos (ASCII).
   !   masa_persona, masa_equipo    : masas, en kg.
   !   altura_salto                 : altura, en m.
   !   motivo_esperado              : causa del rechazo.
   !
   ! Entradas y salidas:
   !   fallos : contador de fallas del programa.
   ! --------------------------------------------------------------------------
   subroutine probar_rechazo(caso, masa_persona, masa_equipo, altura_salto, motivo_esperado, fallos)
      character(len=*), intent(in) :: caso
      real(rk), intent(in) :: masa_persona
      real(rk), intent(in) :: masa_equipo
      real(rk), intent(in) :: altura_salto
      character(len=*), intent(in) :: motivo_esperado
      integer, intent(inout) :: fallos

      logical :: valido
      character(len=largo_motivo) :: motivo
      real(rk) :: masa_total

      call validar_datos(masa_persona, masa_equipo, altura_salto, valido, motivo, masa_total)

      call verificar_verdadero('validar_datos, ' // caso // ': rechazado', .not. valido, fallos)
      call verificar_texto('validar_datos, ' // caso // ': motivo', motivo, motivo_esperado, fallos)

   end subroutine probar_rechazo

   ! --------------------------------------------------------------------------
   ! probar_aceptacion (§2, §5)
   !
   ! Propósito:
   !   Comprobar que validar_datos acepta unos datos y calcula la masa total.
   !
   ! Entradas:
   !   caso                      : descripción de los datos (ASCII).
   !   masa_persona, masa_equipo : masas, en kg.
   !   altura_salto              : altura, en m.
   !   masa_esperada             : masa total esperada, en kg.
   !
   ! Entradas y salidas:
   !   fallos : contador de fallas del programa.
   ! --------------------------------------------------------------------------
   subroutine probar_aceptacion(caso, masa_persona, masa_equipo, altura_salto, masa_esperada, fallos)
      character(len=*), intent(in) :: caso
      real(rk), intent(in) :: masa_persona
      real(rk), intent(in) :: masa_equipo
      real(rk), intent(in) :: altura_salto
      real(rk), intent(in) :: masa_esperada
      integer, intent(inout) :: fallos

      logical :: valido
      character(len=largo_motivo) :: motivo
      real(rk) :: masa_total

      call validar_datos(masa_persona, masa_equipo, altura_salto, valido, motivo, masa_total)

      call verificar_verdadero('validar_datos, ' // caso // ': valido', valido, fallos)
      call verificar_texto('validar_datos, ' // caso // ': motivo', motivo, motivo_validos, fallos)
      call verificar_cercano('validar_datos, ' // caso // ': masa total', masa_total, &
                             masa_esperada, 0.0_rk, fallos)

   end subroutine probar_aceptacion

   ! --------------------------------------------------------------------------
   ! probar_conversion_aceptada (diagrama 07)
   !
   ! Propósito:
   !   Comprobar que un texto que es un único número se convierte a su valor.
   !
   ! Entradas:
   !   caso     : descripción del texto para el nombre de la prueba (ASCII).
   !   texto    : texto que se convierte.
   !   esperado : valor exacto esperado.
   !
   ! Entradas y salidas:
   !   fallos : contador de fallas del programa.
   ! --------------------------------------------------------------------------
   subroutine probar_conversion_aceptada(caso, texto, esperado, fallos)
      character(len=*), intent(in) :: caso
      character(len=*), intent(in) :: texto
      real(rk), intent(in) :: esperado
      integer, intent(inout) :: fallos

      real(rk) :: valor
      logical :: correcto

      call convertir_texto_a_real(texto, valor, correcto)

      call verificar_verdadero('convertir_texto_a_real, ' // caso // ': aceptado', correcto, fallos)
      call verificar_cercano('convertir_texto_a_real, ' // caso // ': valor', valor, esperado, &
                             0.0_rk, fallos)

   end subroutine probar_conversion_aceptada

   ! --------------------------------------------------------------------------
   ! probar_conversion_infinito
   !
   ! Propósito:
   !   "Inf" se acepta a propósito como número (ver convertir_texto_a_real):
   !   la conversión no decide la finitud, eso lo hace validar_datos con
   !   "Los valores deben ser finitos".
   !
   ! Entradas y salidas:
   !   fallos : contador de fallas del programa.
   ! --------------------------------------------------------------------------
   subroutine probar_conversion_infinito(fallos)
      integer, intent(inout) :: fallos

      real(rk) :: valor
      logical :: correcto

      call convertir_texto_a_real('Inf', valor, correcto)

      call verificar_verdadero('convertir_texto_a_real, "Inf": aceptado', correcto, fallos)
      call verificar_verdadero('convertir_texto_a_real, "Inf": valor infinito positivo', &
                               .not. ieee_is_finite(valor) .and. valor > 0.0_rk, fallos)

   end subroutine probar_conversion_infinito

   ! --------------------------------------------------------------------------
   ! probar_conversion_rechazada (diagrama 07)
   !
   ! Propósito:
   !   Comprobar que un texto que no es un único número se rechaza y que el
   !   valor devuelto es 0, como documenta convertir_texto_a_real.
   !
   ! Entradas:
   !   caso  : descripción del texto para el nombre de la prueba (ASCII).
   !   texto : texto que se convierte.
   !
   ! Entradas y salidas:
   !   fallos : contador de fallas del programa.
   ! --------------------------------------------------------------------------
   subroutine probar_conversion_rechazada(caso, texto, fallos)
      character(len=*), intent(in) :: caso
      character(len=*), intent(in) :: texto
      integer, intent(inout) :: fallos

      real(rk) :: valor
      logical :: correcto

      call convertir_texto_a_real(texto, valor, correcto)

      call verificar_verdadero('convertir_texto_a_real, ' // caso // ': rechazado', &
                               .not. correcto, fallos)
      call verificar_cercano('convertir_texto_a_real, ' // caso // ': valor 0', valor, 0.0_rk, &
                             0.0_rk, fallos)

   end subroutine probar_conversion_rechazada

end program prueba_validacion

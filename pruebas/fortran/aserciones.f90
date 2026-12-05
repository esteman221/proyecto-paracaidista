! =============================================================================
! Archivo : aserciones.f90
! Proyecto: Simulación de caída amortiguada (pruebas de la implementación en
!           Fortran 2008)
!
! Propósito:
!   Reunir las verificaciones que usan todos los programas de prueba. Cada
!   una compara un valor obtenido con el esperado, escribe una línea que
!   empieza con "OK  " o con "FALLA " seguida del nombre de la prueba y, si
!   falla, suma 1 al contador de fallas que recibe.
!
! Relación con el diseño:
!   - No prueba ninguna función del diseño: es la infraestructura común de
!     pruebas/fortran/prueba_*.f90.
!   - ejecutar_pruebas.sh cuenta las líneas que empiezan con "OK  " y con
!     "FALLA " para el resumen; por eso ese prefijo no debe cambiar.
!   - Como en el código de producción (docs/disenno-algoritmo.md §11), no hay
!     variables globales modificables: el contador de fallas pertenece a cada
!     programa y viaja como argumento intent(inout).
!
! Formato de salida:
!   - Aprobada: "OK  <nombre>"; verificar_cercano agrega la diferencia
!     obtenida y la tolerancia, para ver qué margen queda.
!   - Fallida : "FALLA <nombre>" y, en las líneas siguientes, el valor
!     obtenido y el esperado (y en verificar_cercano también la diferencia
!     y la tolerancia).
!   Los mensajes están en ASCII, sin tildes, como los del programa.
! =============================================================================
module aserciones
   use, intrinsic :: iso_fortran_env, only: output_unit
   use constantes, only: rk
   implicit none
   private

   public :: verificar_cercano
   public :: verificar_verdadero
   public :: verificar_texto
   public :: verificar_entero

   ! Columna aproximada donde empiezan la diferencia y la tolerancia en las
   ! líneas "OK" de verificar_cercano. Se rellena con espacios en lugar de
   ! usar el descriptor T, porque T sobrescribiría el final de un nombre más
   ! largo.
   integer, parameter :: ancho_nombre = 62

contains

   ! --------------------------------------------------------------------------
   ! informar (auxiliar privada)
   !
   ! Propósito:
   !   Escribir la línea "OK  <nombre>" o "FALLA <nombre>" y actualizar el
   !   contador. Las verificaciones públicas solo deciden si la prueba se
   !   aprueba y qué detalle agregar.
   !
   ! Entradas:
   !   nombre   : descripción de la prueba (ASCII).
   !   aprobada : verdadero si la prueba se cumple.
   !   detalle  : texto que sigue al nombre en la misma línea (puede ser '').
   !
   ! Entradas y salidas:
   !   fallos : contador de fallas del programa; aumenta en 1 si no se aprueba.
   ! --------------------------------------------------------------------------
   subroutine informar(nombre, aprobada, detalle, fallos)
      character(len=*), intent(in) :: nombre
      logical, intent(in) :: aprobada
      character(len=*), intent(in) :: detalle
      integer, intent(inout) :: fallos

      ! Espacios que faltan para que el detalle empiece en la misma columna;
      ! al menos uno, para que no quede pegado a un nombre largo.
      integer :: relleno

      relleno = max(1, ancho_nombre - len_trim(nombre))

      if (aprobada) then
         ! Sin detalle no se rellena, para no dejar espacios al final.
         if (len_trim(detalle) > 0) then
            write(output_unit, '(A)') 'OK  ' // trim(nombre) // repeat(' ', relleno) // trim(detalle)
         else
            write(output_unit, '(A)') 'OK  ' // trim(nombre)
         end if
      else
         write(output_unit, '(A)') 'FALLA ' // trim(nombre)
         fallos = fallos + 1
      end if

   end subroutine informar

   ! --------------------------------------------------------------------------
   ! verificar_cercano
   !
   ! Propósito:
   !   Comprobar que |obtenido - esperado| <= tolerancia (tolerancia
   !   absoluta, en las unidades del valor). Con tolerancia 0 exige igualdad
   !   exacta sin comparar reales con "==" (-Wcompare-reals).
   !
   ! Entradas:
   !   nombre     : descripción de la prueba (ASCII).
   !   obtenido   : valor calculado por el código probado.
   !   esperado   : valor de referencia.
   !   tolerancia : diferencia absoluta máxima aceptada (>= 0).
   !
   ! Entradas y salidas:
   !   fallos : contador de fallas; aumenta en 1 si la prueba no se cumple.
   !
   ! Notas:
   !   Si obtenido, esperado o tolerancia es NaN, la comparación es falsa y
   !   la prueba falla, que es lo deseado: un NaN nunca es un resultado
   !   correcto.
   ! --------------------------------------------------------------------------
   subroutine verificar_cercano(nombre, obtenido, esperado, tolerancia, fallos)
      character(len=*), intent(in) :: nombre
      real(rk), intent(in) :: obtenido
      real(rk), intent(in) :: esperado
      real(rk), intent(in) :: tolerancia
      integer, intent(inout) :: fallos

      real(rk) :: diferencia
      logical :: aprobada
      ! Texto de la diferencia y la tolerancia para la línea "OK".
      character(len=64) :: detalle

      diferencia = abs(obtenido - esperado)
      aprobada = diferencia <= tolerancia

      write(detalle, '(A, ES10.3E3, A, ES10.3E3)') '|dif| = ', diferencia, '  tol = ', tolerancia
      call informar(nombre, aprobada, trim(detalle), fallos)

      if (.not. aprobada) then
         write(output_unit, '(A, ES25.16E3)') '      obtenido   : ', obtenido
         write(output_unit, '(A, ES25.16E3)') '      esperado   : ', esperado
         write(output_unit, '(A, ES25.16E3)') '      |dif|      : ', diferencia
         write(output_unit, '(A, ES25.16E3)') '      tolerancia : ', tolerancia
      end if

   end subroutine verificar_cercano

   ! --------------------------------------------------------------------------
   ! verificar_verdadero
   !
   ! Propósito:
   !   Comprobar que una condición lógica se cumple (por ejemplo, el
   !   indicador de éxito o que 0 <= dt <= h).
   !
   ! Entradas:
   !   nombre    : descripción de la prueba (ASCII).
   !   condicion : condición que debe ser verdadera.
   !
   ! Entradas y salidas:
   !   fallos : contador de fallas; aumenta en 1 si la condición es falsa.
   ! --------------------------------------------------------------------------
   subroutine verificar_verdadero(nombre, condicion, fallos)
      character(len=*), intent(in) :: nombre
      logical, intent(in) :: condicion
      integer, intent(inout) :: fallos

      call informar(nombre, condicion, '', fallos)

      if (.not. condicion) then
         write(output_unit, '(A)') '      la condicion es falsa'
      end if

   end subroutine verificar_verdadero

   ! --------------------------------------------------------------------------
   ! verificar_texto
   !
   ! Propósito:
   !   Comprobar que un texto coincide con el esperado sin contar los
   !   espacios finales. Los motivos del programa tienen largo fijo
   !   (largo_motivo) y vienen rellenados con espacios, por eso se compara
   !   con trim.
   !
   ! Entradas:
   !   nombre   : descripción de la prueba (ASCII).
   !   obtenido : texto producido por el código probado.
   !   esperado : texto exacto que se espera.
   !
   ! Entradas y salidas:
   !   fallos : contador de fallas; aumenta en 1 si los textos difieren.
   ! --------------------------------------------------------------------------
   subroutine verificar_texto(nombre, obtenido, esperado, fallos)
      character(len=*), intent(in) :: nombre
      character(len=*), intent(in) :: obtenido
      character(len=*), intent(in) :: esperado
      integer, intent(inout) :: fallos

      logical :: aprobada

      aprobada = trim(obtenido) == trim(esperado)

      call informar(nombre, aprobada, '', fallos)

      if (.not. aprobada) then
         write(output_unit, '(A)') '      obtenido : "' // trim(obtenido) // '"'
         write(output_unit, '(A)') '      esperado : "' // trim(esperado) // '"'
      end if

   end subroutine verificar_texto

   ! --------------------------------------------------------------------------
   ! verificar_entero
   !
   ! Propósito:
   !   Comprobar que un entero (por ejemplo, un contador de evaluaciones o de
   !   simulaciones) es exactamente el esperado.
   !
   ! Entradas:
   !   nombre   : descripción de la prueba (ASCII).
   !   obtenido : valor calculado por el código probado.
   !   esperado : valor exacto que se espera.
   !
   ! Entradas y salidas:
   !   fallos : contador de fallas; aumenta en 1 si los valores difieren.
   ! --------------------------------------------------------------------------
   subroutine verificar_entero(nombre, obtenido, esperado, fallos)
      character(len=*), intent(in) :: nombre
      integer, intent(in) :: obtenido
      integer, intent(in) :: esperado
      integer, intent(inout) :: fallos

      logical :: aprobada

      aprobada = obtenido == esperado

      call informar(nombre, aprobada, '', fallos)

      if (.not. aprobada) then
         write(output_unit, '(A, I0)') '      obtenido : ', obtenido
         write(output_unit, '(A, I0)') '      esperado : ', esperado
      end if

   end subroutine verificar_entero

end module aserciones

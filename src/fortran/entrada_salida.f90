! =============================================================================
! Archivo : entrada_salida.f90
! Proyecto: Simulación de caída amortiguada (implementación en Fortran 2008)
!
! Propósito:
!   Reunir toda la comunicación con la consola: solicitar y leer los datos
!   del usuario y convertir el texto leído en números reales.
!
! Relación con el diseño (docs/disenno-algoritmo.md):
!   - §2 "Entradas del usuario": masa de la persona, masa del equipo y
!     altura, que deben ser numéricas.
!   - §5: leer_datos devuelve las masas, la altura y el indicador de
!     lectura válida.
!   - Diagrama docs/diagramas/07-entrada-datos.svg, parte leer_datos.
!   - §11: el núcleo numérico (modelo, simulacion, busqueda) y la
!     validación no dependen de este módulo; solo el programa principal lo
!     usa. Así las funciones matemáticas no leen ni imprimen datos.
! =============================================================================
module entrada_salida
   use, intrinsic :: iso_fortran_env, only: input_unit, output_unit
   use constantes, only: rk
   implicit none
   private

   public :: convertir_texto_a_real
   public :: leer_datos

   ! Largo del texto donde se captura cada entrada. Sobra para cualquier
   ! número razonable; una línea que lo llena por completo se rechaza
   ! (ver capturar_entrada) para no aceptar una entrada recortada.
   integer, parameter :: largo_entrada = 256

contains

   ! --------------------------------------------------------------------------
   ! convertir_texto_a_real (diagrama 07: "Intentar convertir cada entrada
   ! completa a un número")
   !
   ! Propósito:
   !   Convertir un texto en un número real solo si TODO el texto representa
   !   un único número. Una lectura dirigida por lista (read(texto, *)) no
   !   basta por sí sola, porque se detiene en el primer separador y acepta
   !   como válidos textos que no son un número. Las pruebas con gfortran
   !   mostraron, entre otros:
   !     "80 abc" -> 80     "80,5" -> 80     "3*5" -> 5 (repetición)
   !     "/"      -> sin valor, pero sin error
   !     "80+5"   -> 8e6    "80-5" -> 8e-4   (exponente sin letra)
   !     "1.5q3"  -> 1500   (exponente Q, extensión de GNU)
   !   Por eso, antes de leer, se exige una forma estricta:
   !     1. Tras quitar los espacios de los extremos (adjustl y len_trim),
   !        el texto no puede estar vacío.
   !     2. Solo puede contener dígitos, signos (+ -), punto decimal, las
   !        letras de exponente e/E y d/D, y las letras de "Inf",
   !        "Infinity" y "NaN" (i n f t y a, en mayúscula o minúscula).
   !        Esta lista de caracteres permitidos excluye todos los
   !        separadores y caracteres especiales de la lectura dirigida por
   !        lista: espacio interno, tabulador, coma, punto y coma, barra (/),
   !        asterisco (*), comillas y paréntesis; también el exponente Q y
   !        cualquier carácter de control.
   !     3. Un signo solo puede ir al principio o justo después de una letra
   !        de exponente (e, E, d, D). Así "80-5" se rechaza en lugar de
   !        leerse como 80e-5, y "1e-5" sigue siendo válido.
   !   Si la forma es correcta, se lee con read(texto, *, iostat=estado); la
   !   conversión es correcta solo si estado = 0. Esa lectura sigue
   !   rechazando lo que no es un número aunque use letras permitidas
   !   ("T", "F", "80d", "fin", "1e").
   !
   !   Casos aceptados a propósito:
   !     - La notación de Fortran con exponente D ("1d3" = 1000).
   !     - "Inf", "Infinity" y "NaN" (con o sin signo) y los números que
   !       desbordan, como "1e999" (se leen como infinito). El diseño deja a
   !       validar_datos la comprobación de finitud, que los rechaza con
   !       "Los valores deben ser finitos".
   !     - Números tan pequeños que se redondean a cero ("1e-999" -> 0); la
   !       validación de signos decide si el cero es aceptable.
   !   El separador decimal es el punto; "80,5" no es un número válido.
   !
   ! Entradas:
   !   texto : texto capturado de la consola (puede traer espacios a los
   !           lados, que se ignoran).
   !
   ! Salidas:
   !   valor    : número leído, en las unidades que tenga el dato; vale 0
   !              cuando la conversión falla.
   !   correcto : verdadero solo si el texto completo es un número.
   !
   ! Precondiciones:
   !   Ninguna; cualquier texto es aceptado como entrada.
   ! --------------------------------------------------------------------------
   pure subroutine convertir_texto_a_real(texto, valor, correcto)
      character(len=*), intent(in) :: texto
      real(rk), intent(out) :: valor
      logical, intent(out) :: correcto

      ! Caracteres que pueden formar un número (regla 2).
      character(len=*), parameter :: caracteres_permitidos = &
         '0123456789+-.eEdDiInNfFtTyYaA'
      ! Letras tras las cuales puede aparecer un signo (regla 3).
      character(len=*), parameter :: letras_exponente = 'eEdD'

      character(len=len(texto)) :: limpio
      integer :: largo, posicion, estado
      logical :: signos_correctos, forma_correcta
      real(rk) :: leido

      valor = 0.0_rk
      correcto = .false.

      ! Regla 1: se descartan los espacios iniciales y finales.
      limpio = adjustl(texto)
      largo = len_trim(limpio)

      ! Regla 3: se recorre todo el texto (sin salidas anticipadas) y basta
      ! un signo mal ubicado para rechazarlo.
      signos_correctos = .true.
      do posicion = 2, largo
         if (scan(limpio(posicion:posicion), '+-') > 0) then
            if (scan(limpio(posicion - 1:posicion - 1), letras_exponente) == 0) then
               signos_correctos = .false.
            end if
         end if
      end do

      ! Reglas 1, 2 y 3 juntas.
      forma_correcta = largo > 0 &
                       .and. verify(limpio(1:largo), caracteres_permitidos) == 0 &
                       .and. signos_correctos

      if (forma_correcta) then

         ! La lectura interna está permitida en un procedimiento puro.
         read(limpio(1:largo), *, iostat=estado) leido

         if (estado == 0) then
            valor = leido
            correcto = .true.
         end if

      end if

   end subroutine convertir_texto_a_real

   ! --------------------------------------------------------------------------
   ! capturar_entrada (auxiliar privada de leer_datos)
   !
   ! Propósito:
   !   Mostrar una indicación y capturar una línea completa de la entrada
   !   estándar como texto, sin interpretarla. Se lee como texto ('(A)') y
   !   no como número para que convertir_texto_a_real pueda examinar la
   !   entrada completa.
   !
   ! Entradas:
   !   indicacion : texto que se muestra antes de leer (ASCII).
   !
   ! Salidas:
   !   texto     : línea leída; queda en blanco si no se pudo capturar.
   !   capturada : verdadero si se leyó una línea completa. Es falso si hubo
   !               fin de archivo, error de lectura o una línea que llenó
   !               todo el texto (pudo quedar recortada y no se puede saber
   !               si el resto era parte del número).
   !
   ! Notas:
   !   - flush asegura que la indicación aparezca antes de esperar la
   !     respuesta, incluso cuando la salida estándar no es una terminal
   !     (por ejemplo, en la consola de Git Bash o al redirigir).
   !   - Si la línea termina en un retorno de carro (archivo con finales
   !     CRLF leído en Linux), ese carácter pertenece al fin de línea y no
   !     al dato, por lo que se elimina. gfortran en Windows ya lo elimina.
   ! --------------------------------------------------------------------------
   subroutine capturar_entrada(indicacion, texto, capturada)
      character(len=*), intent(in) :: indicacion
      character(len=*), intent(out) :: texto
      logical, intent(out) :: capturada

      integer :: estado, largo

      write(output_unit, '(A)', advance='no') indicacion
      flush(output_unit)

      texto = ''
      read(input_unit, '(A)', iostat=estado) texto
      capturada = (estado == 0)

      if (capturada) then

         largo = len_trim(texto)

         if (largo == len(texto)) then
            capturada = .false.
         else if (largo > 0) then
            if (texto(largo:largo) == achar(13)) then
               texto(largo:largo) = ' '
            end if
         end if

      else

         texto = ''

      end if

   end subroutine capturar_entrada

   ! --------------------------------------------------------------------------
   ! leer_datos (§5, diagrama 07)
   !
   ! Propósito:
   !   Solicitar los tres datos del problema, capturarlos y convertirlos a
   !   números. Solo comprueba que sean números; si son aceptables para el
   !   modelo lo decide validar_datos. No hay reintentos: el resultado de
   !   una lectura fallida se informa al programa principal (diagrama 01).
   !
   ! Entradas:
   !   Tres líneas de la entrada estándar, en este orden: masa de la persona
   !   (kg), masa del equipo (kg) y altura inicial (m).
   !
   ! Salidas:
   !   masa_persona     : masa del paracaidista, en kg.
   !   masa_equipo      : masa del equipo, en kg.
   !   altura           : altura inicial del salto, en m.
   !   lectura_correcta : verdadero solo si las tres entradas se capturaron
   !                      y se convirtieron correctamente. Si es falso, las
   !                      tres salidas numéricas valen 0 y no deben usarse.
   !
   ! Precondiciones:
   !   Ninguna. Aunque una entrada falle (incluido el fin de archivo), se
   !   intenta capturar las tres, como indica el diagrama.
   ! --------------------------------------------------------------------------
   subroutine leer_datos(masa_persona, masa_equipo, altura, lectura_correcta)
      real(rk), intent(out) :: masa_persona
      real(rk), intent(out) :: masa_equipo
      real(rk), intent(out) :: altura
      logical, intent(out) :: lectura_correcta

      character(len=largo_entrada) :: texto_persona, texto_equipo, texto_altura
      logical :: capturada_persona, capturada_equipo, capturada_altura
      logical :: convertida_persona, convertida_equipo, convertida_altura
      logical :: conversiones_correctas
      real(rk) :: valor_persona, valor_equipo, valor_altura

      masa_persona = 0.0_rk
      masa_equipo = 0.0_rk
      altura = 0.0_rk
      lectura_correcta = .false.

      ! Solicitar y capturar las tres entradas.
      call capturar_entrada('Masa de la persona (kg): ', texto_persona, capturada_persona)
      call capturar_entrada('Masa del equipo (kg): ', texto_equipo, capturada_equipo)
      call capturar_entrada('Altura inicial (m): ', texto_altura, capturada_altura)

      ! Intentar convertir cada entrada completa a un número.
      call convertir_texto_a_real(texto_persona, valor_persona, convertida_persona)
      call convertir_texto_a_real(texto_equipo, valor_equipo, convertida_equipo)
      call convertir_texto_a_real(texto_altura, valor_altura, convertida_altura)

      ! Registrar si las tres conversiones fueron correctas. Una entrada no
      ! capturada cuenta como conversión fallida.
      conversiones_correctas = capturada_persona .and. convertida_persona &
                               .and. capturada_equipo .and. convertida_equipo &
                               .and. capturada_altura .and. convertida_altura

      if (conversiones_correctas) then
         masa_persona = valor_persona
         masa_equipo = valor_equipo
         altura = valor_altura
         lectura_correcta = .true.
      end if
      ! Si alguna falló, lectura_correcta sigue en falso y los valores
      ! convertidos no se utilizan.

   end subroutine leer_datos

end module entrada_salida

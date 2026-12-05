! =============================================================================
! Archivo : entrada_salida.f90
! Proyecto: Simulación de caída amortiguada (implementación en Fortran 2008)
!
! Propósito:
!   Reunir toda la comunicación con la consola: solicitar y leer los datos
!   del usuario, convertir el texto leído en números reales y presentar los
!   resultados o la causa de un error.
!
! Relación con el diseño (docs/disenno-algoritmo.md):
!   - §2 "Entradas del usuario": masa de la persona, masa del equipo y
!     altura, que deben ser numéricas.
!   - §3 "Resultados" y §5: mostrar_resultados recibe beta y el resultado
!     de la caída.
!   - §5: leer_datos devuelve las masas, la altura y el indicador de
!     lectura válida.
!   - Diagrama docs/diagramas/07-entrada-datos.svg, parte leer_datos.
!   - Diagrama docs/diagramas/08-mostrar-resultados.svg.
!   - Diagrama docs/diagramas/01-main.svg: los bloques "Mostrar error de
!     lectura", "Mostrar causa de datos inválidos" y "Mostrar motivo del
!     fallo de búsqueda" se implementan con mostrar_error.
!   - §11: el núcleo numérico (modelo, simulacion, busqueda) y la
!     validación no dependen de este módulo; solo el programa principal lo
!     usa. Así las funciones matemáticas no leen ni imprimen datos.
! =============================================================================
module entrada_salida
   use, intrinsic :: iso_fortran_env, only: input_unit, output_unit, error_unit, iostat_eor
   use constantes, only: rk, factor_kmh
   use tipos, only: resultado_caida
   implicit none
   private

   ! convertir_texto_a_real es pública aunque en el programa solo la use
   ! leer_datos: así las pruebas unitarias comprueban la conversión sin
   ! pasar por la consola, y el demo de latencia de investigacion/, que lee
   ! sus datos como argumentos de la línea de comandos, la reutiliza para
   ! convertirlos con las mismas reglas que el programa.
   public :: convertir_texto_a_real
   public :: leer_datos
   public :: mostrar_resultados
   public :: mostrar_error

   ! Largo del texto donde se captura cada entrada. Sobra para cualquier
   ! número razonable; una línea de este largo o mayor se rechaza (ver
   ! capturar_entrada) para no aceptar una entrada recortada.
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
   !     1. Los tabuladores se cambian por espacios y, tras quitar los
   !        espacios de los extremos (adjustl y len_trim), el texto no puede
   !        estar vacío. Así un tabulador a los lados se ignora igual que un
   !        espacio.
   !     2. Solo puede contener dígitos, signos (+ -), punto decimal, las
   !        letras de exponente e/E y d/D, y las letras de "Inf",
   !        "Infinity" y "NaN" (i n f t y a, en mayúscula o minúscula).
   !        Esta lista de caracteres permitidos excluye todos los
   !        separadores y caracteres especiales de la lectura dirigida por
   !        lista: espacio o tabulador internos (el tabulador ya es un
   !        espacio), coma, punto y coma, barra (/), asterisco (*), comillas
   !        y paréntesis; también el exponente Q y cualquier otro carácter
   !        de control.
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
   !   texto : texto capturado de la consola (puede traer espacios o
   !           tabuladores a los lados, que se ignoran).
   !
   ! Salidas:
   !   valor    : número leído, en las unidades que tenga el dato; vale 0
   !              cuando la conversión falla.
   !   correcto : verdadero solo si el texto completo es un número.
   !
   ! Precondiciones:
   !   Ninguna; cualquier texto es aceptado como entrada.
   !
   ! Visibilidad:
   !   Pública para las pruebas unitarias y para el demo de latencia, que
   !   convierte con ella sus argumentos de la línea de comandos (ver la
   !   declaración public al inicio del módulo).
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

      ! Regla 1: los tabuladores pasan a ser espacios (adjustl y len_trim
      ! solo reconocen el espacio) y se descartan los espacios iniciales y
      ! finales.
      limpio = texto
      do posicion = 1, len(limpio)
         if (limpio(posicion:posicion) == achar(9)) then
            limpio(posicion:posicion) = ' '
         end if
      end do
      limpio = adjustl(limpio)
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
   !   capturada : verdadero solo si se leyó la línea completa. Es falso si
   !               hubo fin de archivo o error de lectura, o si la línea
   !               tiene len(texto) caracteres o más: no cabe completa y no se
   !               puede saber si el resto era parte del número.
   !
   ! Precondiciones:
   !   - len(texto) > 0; leer_datos pasa textos de largo_entrada caracteres.
   !   - La entrada estándar (input_unit) y la salida estándar (output_unit)
   !     son las unidades preconectadas, con acceso secuencial y formato.
   !   - indicacion está en ASCII, sin tildes, como todos los mensajes de
   !     consola del proyecto.
   !
   ! Notas:
   !   - flush asegura que la indicación aparezca antes de esperar la
   !     respuesta, incluso cuando la salida estándar no es una terminal
   !     (por ejemplo, en la consola de Git Bash o al redirigir).
   !   - La lectura es no avanzante (advance='no') para distinguir una línea
   !     completa de una recortada: una lectura avanzante con '(A)' recorta
   !     en silencio lo que no cabe, y "8" seguido de 300 espacios y "abc"
   !     se habría aceptado como 8.
   !       * iostat_eor: se llegó al fin de la línea, que cabe completa.
   !       * 0: el texto se llenó y la línea continúa; se descarta el resto
   !         con una lectura avanzante sin variables, para que la siguiente
   !         entrada empiece en la línea siguiente, y se rechaza.
   !       * cualquier otro valor: fin de archivo o error de lectura.
   !   - Última línea sin salto final: con gfortran 16.2 se obtiene
   !     iostat_eor y la línea se acepta como cualquier otra. Si un
   !     compilador informara fin de archivo (iostat_end), el estándar deja
   !     indefinido el texto leído, por lo que esa entrada se cuenta como no
   !     capturada.
   !   - pad='yes' se indica en la propia lectura para no depender del modo
   !     con que el compilador preconecta input_unit: así, al llegar al fin
   !     de la línea (iostat_eor), el resto del texto queda relleno con
   !     espacios, como el estándar define para ese modo.
   !   - Si la línea empieza con una o más marcas de orden de bytes (BOM) de
   !     UTF-8, los bytes EF BB BF, se descartan todas las consecutivas.
   !     Windows PowerShell 5.1 con la consola en UTF-8 (página 65001) las
   !     antepone a la entrada al encadenar datos
   !     ('80','50','1500' | paracaidista.exe) o al usar Get-Content, y sin
   !     este paso el primer valor se rechazaría. Puede llegar más de una:
   !     con $OutputEncoding = [System.Text.Encoding]::UTF8 llegan dos, la
   !     del preámbulo de [Console]::InputEncoding y la de $OutputEncoding.
   !     Se comprueba en todas las líneas porque un BOM nunca forma parte de
   !     un número; uno que no esté al inicio se sigue rechazando al
   !     convertir.
   !   - Si la línea termina en un retorno de carro (archivo con finales
   !     CRLF leído en Linux), ese carácter pertenece al fin de línea y no
   !     al dato, por lo que se elimina. gfortran en Windows ya lo elimina.
   ! --------------------------------------------------------------------------
   subroutine capturar_entrada(indicacion, texto, capturada)
      character(len=*), intent(in) :: indicacion
      character(len=*), intent(out) :: texto
      logical, intent(out) :: capturada

      ! Marca de orden de bytes de UTF-8 (EF BB BF). Se usa char y no
      ! achar porque el estándar solo define achar entre 0 y 127; char toma
      ! la posición en la secuencia de caracteres del procesador, que en
      ! gfortran son los bytes de 0 a 255.
      character(len=*), parameter :: marca_bom = char(239) // char(187) // char(191)

      ! Resultado de la lectura de la línea y del descarte de su resto.
      integer :: estado, estado_resto
      ! Cantidad de caracteres de la línea transferidos al texto.
      integer :: leidos
      ! Verdadero mientras el texto empiece con un BOM.
      logical :: hay_bom

      write(output_unit, '(A)', advance='no') indicacion
      flush(output_unit)

      texto = ''
      leidos = 0
      read(input_unit, '(A)', advance='no', pad='yes', size=leidos, iostat=estado) texto

      if (estado == iostat_eor) then

         ! La línea está completa.
         capturada = .true.

         ! Se descartan todos los BOM iniciales consecutivos; tras cada uno
         ! el resto se desplaza al principio (la asignación con solapamiento
         ! es válida en Fortran). La comparación solo se hace si quedan al
         ! menos len(marca_bom) caracteres, porque Fortran no garantiza
         ! evaluar en cortocircuito y texto(1:3) podría salirse del texto.
         ! El bucle termina porque cada vuelta resta len(marca_bom) a leidos.
         hay_bom = .false.
         if (leidos >= len(marca_bom)) then
            hay_bom = texto(1:len(marca_bom)) == marca_bom
         end if

         do while (hay_bom)
            texto = texto(len(marca_bom) + 1:)
            leidos = leidos - len(marca_bom)

            hay_bom = .false.
            if (leidos >= len(marca_bom)) then
               hay_bom = texto(1:len(marca_bom)) == marca_bom
            end if
         end do

         if (leidos > 0) then
            if (texto(leidos:leidos) == achar(13)) then
               texto(leidos:leidos) = ' '
            end if
         end if

      else if (estado == 0) then

         ! La línea no cabe en el texto: se descarta su resto. Un fin de
         ! archivo en este descarte no cambia la decisión, por eso
         ! estado_resto no se consulta.
         read(input_unit, '(A)', iostat=estado_resto)
         capturada = .false.
         texto = ''

      else

         ! Fin de archivo o error de lectura.
         capturada = .false.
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

   ! --------------------------------------------------------------------------
   ! mostrar_valor (auxiliar privada de mostrar_resultados)
   !
   ! Propósito:
   !   Escribir una línea "etiqueta  valor  unidad" con los valores alineados
   !   en una columna y seis decimales.
   !
   ! Entradas:
   !   etiqueta : descripción del dato (ASCII, de 34 caracteres o menos).
   !   valor    : número que se muestra, en la unidad indicada.
   !   unidad   : unidad del valor (por ejemplo "kg/s").
   !
   ! Salidas:
   !   Una línea en la salida estándar: la etiqueta desde la columna 1, el
   !   valor en las columnas 35 a 52 (alineado a la derecha, 18 caracteres),
   !   un espacio y la unidad.
   !
   ! Precondiciones:
   !   - len(etiqueta) <= 34: el descriptor T35 lleva la escritura a la
   !     columna 35 y, con una etiqueta más larga, el valor sobrescribiría
   !     su final. Las etiquetas actuales miden 32 caracteres o menos.
   !   - etiqueta y unidad están en ASCII, sin tildes.
   !   - valor puede ser cualquier real, incluso cero, infinito o NaN.
   !
   ! Notas:
   !   El formato fijo F18.6 solo es adecuado en un rango intermedio:
   !   - Con 10 cifras enteras o más (beta crece con la masa y una masa
   !     absurda pero finita lo lleva ahí) se escribiría como asteriscos.
   !   - Por debajo de 1e-3 conservaría tres cifras significativas o menos,
   !     y un valor como 1e-300 (beta con masa 1e-300) se vería como
   !     0.000000, como si fuera cero.
   !   Fuera de ese rango, o si el valor no es finito, se usa notación
   !   científica ES18.6E3. Su exponente siempre tiene tres cifras y lleva la
   !   letra E; con ES18.6, gfortran omite la E en los exponentes de tres
   !   cifras ("4.414501+300"). El cero se sigue mostrando como 0.000000.
   ! --------------------------------------------------------------------------
   subroutine mostrar_valor(etiqueta, valor, unidad)
      character(len=*), intent(in) :: etiqueta
      real(rk), intent(in) :: valor
      character(len=*), intent(in) :: unidad

      ! Rango del formato fijo, en las unidades del valor: desde
      ! minimo_formato_fijo (incluido) hasta maximo_formato_fijo (excluido).
      real(rk), parameter :: minimo_formato_fijo = 1.0e-3_rk
      real(rk), parameter :: maximo_formato_fijo = 1.0e10_rk

      logical :: formato_fijo

      ! "abs(valor) <= 0" reconoce el cero sin comparar reales con igualdad
      ! (-Wcompare-reals). Con NaN todas las comparaciones son falsas, así
      ! que NaN e infinito van a la notación científica.
      formato_fijo = (abs(valor) >= minimo_formato_fijo &
                      .and. abs(valor) < maximo_formato_fijo) &
                     .or. abs(valor) <= 0.0_rk

      if (formato_fijo) then
         write(output_unit, '(A, T35, F18.6, 1X, A)') etiqueta, valor, unidad
      else
         write(output_unit, '(A, T35, ES18.6E3, 1X, A)') etiqueta, valor, unidad
      end if

   end subroutine mostrar_valor

   ! --------------------------------------------------------------------------
   ! mostrar_resultados (§3 y §5, diagrama 08)
   !
   ! Propósito:
   !   Presentar en la consola la solución encontrada: beta, el tiempo hasta
   !   el impacto, la distancia descendida y la velocidad de impacto en m/s
   !   y en km/h, en el orden del diagrama 08.
   !
   ! Entradas:
   !   beta      : constante de resistencia encontrada, en kg/s.
   !   resultado : resultado de la simulación final (tipo resultado_caida):
   !               t en s, x en m y v en m/s.
   !
   ! Salidas:
   !   Solo texto en la salida estándar.
   !
   ! Precondiciones (diagrama 08):
   !   La búsqueda y la simulación final fueron exitosas; con un resultado
   !   sin éxito los valores no representan un impacto válido (§9.6).
   ! --------------------------------------------------------------------------
   subroutine mostrar_resultados(beta, resultado)
      real(rk), intent(in) :: beta
      type(resultado_caida), intent(in) :: resultado

      real(rk) :: velocidad_kmh

      velocidad_kmh = resultado%v * factor_kmh

      ! La línea en blanco separa los resultados de las indicaciones de
      ! lectura (al redirigir la entrada, la última indicación no termina
      ! en salto de línea porque la respuesta no se muestra).
      write(output_unit, '(A)') ''
      write(output_unit, '(A)') 'Resultados'
      call mostrar_valor('Coeficiente de resistencia beta:', beta, 'kg/s')
      call mostrar_valor('Tiempo hasta el impacto:', resultado%t, 's')
      call mostrar_valor('Distancia descendida:', resultado%x, 'm')
      call mostrar_valor('Velocidad de impacto:', resultado%v, 'm/s')
      call mostrar_valor('Velocidad de impacto:', velocidad_kmh, 'km/h')

   end subroutine mostrar_resultados

   ! --------------------------------------------------------------------------
   ! mostrar_error (diagrama 01: bloques "Mostrar ...")
   !
   ! Propósito:
   !   Informar la causa por la que no se obtuvo un resultado: un error de
   !   lectura, datos inválidos o el fallo de la búsqueda (§3: se informa la
   !   causa en lugar de mostrar un resultado exitoso). Se escribe en la
   !   salida de errores para que no se mezcle con los resultados si la
   !   salida estándar se redirige.
   !
   ! Entradas:
   !   mensaje : causa del error, en ASCII y sin espacios finales (quien
   !             llama aplica trim a los motivos de largo fijo).
   !
   ! Salidas:
   !   Una línea en blanco en la salida estándar y el texto
   !   "Error: <mensaje>" en la salida de errores.
   !
   ! Precondiciones:
   !   - mensaje está en ASCII, sin tildes, y no termina en espacios; si
   !     viene de un motivo de largo fijo (largo_motivo), quien llama aplica
   !     trim.
   !   - Ninguna sobre el estado del programa: main la usa en cualquiera de
   !     sus tres ramas de error (lectura, validación y búsqueda).
   ! --------------------------------------------------------------------------
   subroutine mostrar_error(mensaje)
      character(len=*), intent(in) :: mensaje

      ! La línea en blanco cumple el mismo papel que en mostrar_resultados:
      ! con la entrada redirigida, la última indicación no termina en salto
      ! de línea y el error quedaría pegado a ella. Va en la salida estándar,
      ! donde están las indicaciones, para que la salida de errores contenga
      ! solo el mensaje. Luego se vacía esa salida para que, en la misma
      ! consola, el error aparezca después.
      write(output_unit, '(A)') ''
      flush(output_unit)
      write(error_unit, '(A, A)') 'Error: ', mensaje

   end subroutine mostrar_error

end module entrada_salida

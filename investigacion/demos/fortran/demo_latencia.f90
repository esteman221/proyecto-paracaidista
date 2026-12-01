! =============================================================================
! Archivo : demo_latencia.f90
! Proyecto: Simulación de caída amortiguada (demo de la pregunta de
!           investigación en Fortran 2008)
!
! Propósito:
!   Responder, con la implementación en Fortran, la pregunta de
!   investigación (investigacion/README.md): encontrar con el algoritmo el
!   beta con el que una persona de 80 kg con 50 kg de equipo, desde 1500 m,
!   llega al suelo a unos 8 km/h, y medir la latencia de esa búsqueda en
!   milisegundos.
!
!   El programa no es interactivo: toma los datos de la línea de comandos
!   (o usa los del caso de estudio), hace una búsqueda de calentamiento que
!   no se mide, repite la búsqueda N veces midiendo cada repetición por
!   separado y escribe el resultado, las estadísticas y los tiempos.
!
! Relación con el resto del proyecto:
!   - Reutiliza los módulos de src/fortran/ sin copiarlos: buscar_beta
!     (busqueda), validar_datos (validacion), convertir_texto_a_real
!     (entrada_salida), configuracion_numerica y resultado_busqueda (tipos)
!     y las constantes. Así se mide exactamente el código del programa.
!   - Solo se mide la llamada a buscar_beta: la conversión de los
!     argumentos, la validación y la escritura quedan fuera del intervalo.
!   - estadisticas.f90 resume los tiempos.
!   - investigacion/demos/fortran/medir.sh lo compila y ejecuta con -O0 y
!     -O2 y guarda los resultados en investigacion/resultados/.
!
! Uso:
!   demo_latencia [masa_persona [masa_equipo [altura [repeticiones]]]]
!   Los argumentos son opcionales y van en ese orden; los que faltan toman
!   los valores del caso de estudio: 80 kg, 50 kg, 1500 m y 30 repeticiones.
!
! Salida (en ASCII, sin tildes, para no depender de la consola):
!   - Líneas "clave = valor": datos del caso, resultado de la búsqueda,
!     datos de la medición y estadísticas en ms.
!   - Al final, un bloque CSV con encabezado "repeticion,ms" y una línea
!     por repetición.
!   - Las líneas que empiezan con "#" son títulos. Ninguna línea
!     "clave = valor" empieza con un dígito, así que las del CSV se
!     reconocen sin ambigüedad.
!   - Los errores se escriben con mostrar_error (entrada_salida): "Error: ..."
!     en la salida de errores, precedido de una línea en blanco en la salida
!     estándar. Si el problema está en los argumentos o en los datos, sigue
!     la forma de uso, también en la salida de errores.
!
! Código de salida:
!   0 si la medición se completó y todas las repeticiones dieron el mismo
!   resultado; 1 (stop 1, al final del programa) en cualquier otro caso.
!   Con stop 1, gfortran escribe además "STOP 1" en la salida de errores,
!   después del mensaje del programa. No se usa error stop porque gfortran
!   le agrega una traza (backtrace) que parece un fallo del programa y no
!   la causa informada.
! =============================================================================
program demo_latencia
   use, intrinsic :: iso_fortran_env, only: int64, output_unit, error_unit, &
                                            compiler_version, compiler_options
   use, intrinsic :: ieee_arithmetic, only: ieee_is_finite
   use constantes, only: rk, largo_motivo, velocidad_objetivo, factor_kmh
   use tipos, only: configuracion_numerica, resultado_busqueda
   use validacion, only: validar_datos
   use entrada_salida, only: convertir_texto_a_real, mostrar_error
   use busqueda, only: buscar_beta
   use estadisticas, only: media, minimo, maximo, mediana, desviacion_estandar
   implicit none

   ! --------------------------------------------------------------------------
   ! Constantes del demo (parameter: no son variables globales modificables).
   ! --------------------------------------------------------------------------
   ! Nombres de los argumentos, en el orden en que se reciben.
   character(len=*), parameter :: nombres_argumentos(4) = &
      [character(len=12) :: 'masa_persona', 'masa_equipo', 'altura', 'repeticiones']
   ! Valores por defecto (caso de estudio y 30 repeticiones). Se guardan
   ! como texto y se convierten con la misma función que los argumentos, así
   ! el valor usado y el que muestra la forma de uso salen del mismo dato.
   character(len=*), parameter :: valores_defecto(4) = &
      [character(len=4) :: '80', '50', '1500', '30']
   ! Posición del argumento de repeticiones.
   integer, parameter :: argumento_repeticiones = 4
   ! Máximo de repeticiones: el arreglo de tiempos ocupa a lo sumo 8 MB y el
   ! valor cabe sin problema en un entero por defecto al convertirlo.
   integer, parameter :: maximo_repeticiones = 1000000
   ! Largo del texto donde se recibe cada argumento; uno más largo se
   ! rechaza para no convertir un texto recortado.
   integer, parameter :: largo_argumento = 256
   ! Largo de los mensajes de error de los argumentos.
   integer, parameter :: largo_mensaje = 400

   ! --------------------------------------------------------------------------
   ! Variables del programa principal.
   ! --------------------------------------------------------------------------
   ! Parámetros numéricos del algoritmo (valores por defecto de §9.2 y §10.2)
   ! y velocidad objetivo en m/s, como en main.f90.
   type(configuracion_numerica) :: configuracion
   real(rk) :: objetivo
   ! Datos del caso: masas en kg y altura en m; masa total calculada por
   ! validar_datos.
   real(rk) :: masa_persona, masa_equipo, altura, masa_total
   ! Cantidad de repeticiones medidas (N).
   integer :: repeticiones
   ! Banderas: argumentos convertidos, datos válidos y resultado global.
   logical :: argumentos_correctos, valido, programa_correcto
   ! Causa del error de argumentos y de la validación.
   character(len=largo_mensaje) :: mensaje
   character(len=largo_motivo) :: motivo
   ! Cuentas por segundo de system_clock con contadores de 64 bits.
   integer(int64) :: tasa
   ! Resultado de la búsqueda de calentamiento; las repeticiones medidas se
   ! comparan con él.
   type(resultado_busqueda) :: referencia
   ! Tiempo de cada repetición, en ms, en el orden en que se midieron.
   real(rk), allocatable :: tiempos_ms(:)
   ! Repeticiones cuyo resultado difiere del de referencia (deben ser 0).
   integer :: distintas
   ! Estado de la reserva de memoria del arreglo de tiempos.
   integer :: estado_reserva

   configuracion = configuracion_numerica()
   objetivo = velocidad_objetivo
   programa_correcto = .false.

   call leer_argumentos(masa_persona, masa_equipo, altura, repeticiones, &
                        argumentos_correctos, mensaje)

   if (argumentos_correctos) then

      ! Mismas reglas que el programa: valores finitos, persona y altura
      ! positivas, equipo no negativo y masa total finita.
      call validar_datos(masa_persona, masa_equipo, altura, valido, motivo, masa_total)

      if (valido) then

         ! Con count_rate = 0 el procesador no tiene reloj y no hay nada que
         ! medir (system_clock lo indica así según el estándar).
         call system_clock(count_rate=tasa)

         if (tasa > 0_int64) then

            ! Calentamiento, sin medir: la primera llamada puede pagar
            ! costos que no son del algoritmo (cargar páginas del ejecutable
            ! y de las bibliotecas, llenar las cachés, subir la frecuencia
            ! del procesador). Su resultado es la referencia que se muestra
            ! y con la que se comparan las repeticiones.
            referencia = buscar_beta(masa_total, altura, objetivo, configuracion)

            call mostrar_caso(masa_persona, masa_equipo, masa_total, altura, objetivo, &
                              configuracion)
            call mostrar_resultado(referencia, objetivo)

            if (referencia%exito) then

               allocate(tiempos_ms(repeticiones), stat=estado_reserva)

               if (estado_reserva == 0) then

                  call medir_latencia(masa_total, altura, objetivo, configuracion, &
                                      referencia, tasa, tiempos_ms, distintas)
                  call mostrar_medicion(tiempos_ms, tasa, distintas)

                  programa_correcto = distintas == 0

                  if (.not. programa_correcto) then
                     call mostrar_error('Las repeticiones no dieron todas el mismo resultado')
                  end if

               else
                  call mostrar_error('No hay memoria para guardar los tiempos')
               end if

            else
               call mostrar_error('La busqueda de beta fallo (' // trim(referencia%motivo) &
                                  // '); no se mide la latencia')
            end if

         else
            call mostrar_error('El sistema no ofrece un reloj (system_clock)')
         end if

      else
         call mostrar_error(trim(motivo))
         call mostrar_uso()
      end if

   else
      call mostrar_error(trim(mensaje))
      call mostrar_uso()
   end if

   ! Única salida del programa, común a todas las ramas. El código 1 permite
   ! que medir.sh detecte cualquier error sin interpretar los mensajes.
   ! Antes se vacían las salidas: al redirigirlas, gfortran las guarda en un
   ! búfer y, sin flush, el texto "STOP 1" del sistema de ejecución
   ! aparecería antes que el mensaje de error del programa.
   if (.not. programa_correcto) then
      flush(output_unit)
      flush(error_unit)
      stop 1
   end if

contains

   ! --------------------------------------------------------------------------
   ! leer_argumentos
   !
   ! Propósito:
   !   Obtener los datos del caso desde la línea de comandos. Cada argumento
   !   presente se lee con get_command_argument; los que faltan toman su
   !   valor por defecto. Todos los textos se convierten con
   !   convertir_texto_a_real, la misma función que usa el programa para
   !   leer de la consola, así que se aceptan las mismas escrituras (punto
   !   decimal, exponente e o d) y se rechazan las mismas ("80,5", "80abc").
   !   Las masas y la altura solo se convierten aquí; si son aceptables lo
   !   decide validar_datos. Las repeticiones se comprueban aquí porque no
   !   son un dato del modelo.
   !
   ! Salidas:
   !   masa_persona, masa_equipo : masas en kg.
   !   altura                    : altura del salto en m.
   !   repeticiones              : N, entero entre 1 y maximo_repeticiones.
   !   correctos                 : verdadero solo si todo se pudo convertir
   !                               y N es válido.
   !   mensaje                   : causa del error; en blanco si no lo hay.
   !
   ! Notas:
   !   - Repeticiones se convierte como real y se acepta cualquier escritura
   !     de un entero en el rango (30, 30.0 o 3e1); 30.5, 0 o -1 se rechazan.
   !   - get_command_argument devuelve status = -1 si el argumento no cabe
   !     en el texto (tiene más de largo_argumento caracteres) y un valor
   !     positivo si no pudo obtenerlo. Ambos casos se rechazan, para no
   !     convertir un texto incompleto, con un mensaje distinto para cada
   !     uno.
   !   - El bucle termina en el primer error (bandera correctos) para
   !     informar una sola causa, la del primer argumento incorrecto.
   ! --------------------------------------------------------------------------
   subroutine leer_argumentos(masa_persona, masa_equipo, altura, repeticiones, &
                              correctos, mensaje)
      real(rk), intent(out) :: masa_persona
      real(rk), intent(out) :: masa_equipo
      real(rk), intent(out) :: altura
      integer, intent(out) :: repeticiones
      logical, intent(out) :: correctos
      character(len=*), intent(out) :: mensaje

      character(len=largo_argumento) :: texto
      real(rk) :: valores(size(nombres_argumentos))
      integer :: cantidad, posicion, estado
      logical :: convertido

      valores = 0.0_rk
      repeticiones = 0
      correctos = .true.
      mensaje = ''

      cantidad = command_argument_count()

      if (cantidad > size(nombres_argumentos)) then
         correctos = .false.
         write(mensaje, '(A, I0, A, I0)') 'Se recibieron ', cantidad, &
            ' argumentos; se aceptan como maximo ', size(nombres_argumentos)
      end if

      posicion = 1
      do while (correctos .and. posicion <= size(nombres_argumentos))

         if (posicion <= cantidad) then
            call get_command_argument(posicion, texto, status=estado)
         else
            texto = valores_defecto(posicion)
            estado = 0
         end if

         if (estado == -1) then
            correctos = .false.
            write(mensaje, '(A, A, A, I0, A)') 'El argumento ', &
               trim(nombres_argumentos(posicion)), ' es demasiado largo (a lo sumo ', &
               largo_argumento, ' caracteres)'
         else if (estado /= 0) then
            correctos = .false.
            mensaje = 'No se pudo leer el argumento ' // trim(nombres_argumentos(posicion))
         else
            call convertir_texto_a_real(texto, valores(posicion), convertido)
            if (.not. convertido) then
               correctos = .false.
               mensaje = 'El argumento ' // trim(nombres_argumentos(posicion)) &
                         // ' no es un numero: "' // trim(adjustl(texto)) // '"'
            end if
         end if

         posicion = posicion + 1

      end do

      if (correctos) then
         if (es_entero_en_rango(valores(argumento_repeticiones), 1, maximo_repeticiones)) then
            repeticiones = nint(valores(argumento_repeticiones))
         else
            correctos = .false.
            write(mensaje, '(A, I0)') 'repeticiones debe ser un entero entre 1 y ', &
               maximo_repeticiones
         end if
      end if

      masa_persona = valores(1)
      masa_equipo = valores(2)
      altura = valores(3)

   end subroutine leer_argumentos

   ! --------------------------------------------------------------------------
   ! es_entero_en_rango
   !
   ! Propósito:
   !   Decidir si un real representa exactamente un entero entre inferior y
   !   superior, ambos incluidos.
   !
   ! Entradas:
   !   valor    : real convertido desde el texto (puede ser Inf o NaN).
   !   inferior : menor entero aceptado.
   !   superior : mayor entero aceptado.
   !
   ! Salida:
   !   aceptado : verdadero solo si valor está en el rango y no tiene parte
   !              fraccionaria.
   !
   ! Notas:
   !   Inf y NaN se rechazan antes de compararlos: una comparación de orden
   !   con NaN es falsa, pero levanta la bandera IEEE de operación inválida y
   !   gfortran la informaría al terminar con stop. La parte
   !   fraccionaria se revisa solo dentro del rango, donde aint es exacto;
   !   "no mayor que 0" reconoce el cero sin comparar reales con igualdad
   !   (-Wcompare-reals).
   ! --------------------------------------------------------------------------
   pure function es_entero_en_rango(valor, inferior, superior) result(aceptado)
      real(rk), intent(in) :: valor
      integer, intent(in) :: inferior
      integer, intent(in) :: superior
      logical :: aceptado

      aceptado = ieee_is_finite(valor)

      if (aceptado) then
         aceptado = valor >= real(inferior, rk) .and. valor <= real(superior, rk)
      end if

      if (aceptado) then
         aceptado = .not. (abs(valor - aint(valor)) > 0.0_rk)
      end if

   end function es_entero_en_rango

   ! --------------------------------------------------------------------------
   ! medir_latencia
   !
   ! Propósito:
   !   Ejecutar buscar_beta size(tiempos_ms) veces y medir cada repetición
   !   por separado con system_clock:
   !     inicio -> llamada -> fin, y ms = (fin - inicio) * 1000 / tasa.
   !   Se mide cada repetición, y no el total, para poder dar el mínimo, la
   !   mediana, el máximo y la desviación, y para guardar cada tiempo en el
   !   CSV.
   !
   ! Por qué se usan variables volatile:
   !   buscar_beta es pure y sus argumentos no cambian entre repeticiones.
   !   Con -O2 el compilador puede tratar la llamada como un cálculo sin
   !   efectos que depende solo de sus argumentos: calcularla una sola vez
   !   fuera del bucle (y medir N veces casi 0 ms) o eliminarla si nadie usa
   !   su resultado. Para impedirlo, sin cambiar lo que se mide:
   !   - La masa y la altura se leen en cada repetición desde variables
   !     volatile (Fortran 2003). Su valor puede cambiar por medios que el
   !     compilador no ve, así que debe leerlas de nuevo cada vez y no puede
   !     suponer que la llamada recibe los mismos argumentos que en la
   !     repetición anterior.
   !   - Un resultado de cada llamada (beta) se guarda en otra variable
   !     volatile. Escribir en ella es un efecto que el compilador debe
   !     conservar, así que la llamada debe completarse antes.
   !   - Esa escritura va ANTES de la segunda lectura del reloj, para que la
   !     llamada quede dentro del intervalo medido. Fortran 2008 no garantiza
   !     el orden entre una escritura volatile y la llamada a system_clock;
   !     es el comportamiento de GCC, que en la práctica conserva el orden
   !     entre los accesos volatile y las llamadas a procedimientos
   !     externos. El ensamblador de gfortran 16.2 con -O2 lo confirma:
   !     reloj, lecturas volatile, buscar_beta, escritura volatile y reloj,
   !     en ese orden.
   !   Es una protección preventiva: con gfortran 16.2, una copia del demo
   !   sin volatile también conserva la llamada en el bucle con -O2 (y con
   !   -O2 -flto), porque el compilador no saca del bucle esta función. Otro
   !   compilador u otra versión podrían hacerlo.
   !   El costo extra son dos lecturas y una escritura de memoria, del orden
   !   de nanosegundos, frente a búsquedas de decenas de milisegundos.
   !
   ! Entradas:
   !   masa, altura, objetivo, configuracion : datos de buscar_beta.
   !   referencia : resultado del calentamiento.
   !   tasa       : cuentas por segundo de system_clock (> 0).
   !
   ! Salidas:
   !   tiempos_ms : tiempo de cada repetición, en ms. Su tamaño es N.
   !   distintas  : repeticiones cuyo resultado difiere del de referencia.
   !                Con un algoritmo determinista debe ser 0; si no, la
   !                medición no es de un cálculo repetido idéntico.
   ! --------------------------------------------------------------------------
   subroutine medir_latencia(masa, altura, objetivo, configuracion, referencia, tasa, &
                             tiempos_ms, distintas)
      real(rk), intent(in) :: masa
      real(rk), intent(in) :: altura
      real(rk), intent(in) :: objetivo
      type(configuracion_numerica), intent(in) :: configuracion
      type(resultado_busqueda), intent(in) :: referencia
      integer(int64), intent(in) :: tasa
      real(rk), intent(out) :: tiempos_ms(:)
      integer, intent(out) :: distintas

      ! Fuente de los argumentos y destino del resultado (ver arriba).
      real(rk), volatile :: masa_volatil, altura_volatil, beta_volatil
      ! Copias leídas en cada repetición, que se pasan a buscar_beta.
      real(rk) :: masa_llamada, altura_llamada
      type(resultado_busqueda) :: resultado
      ! Lecturas del reloj, en cuentas (64 bits, como tasa).
      integer(int64) :: inicio, fin
      integer :: i

      masa_volatil = masa
      altura_volatil = altura
      beta_volatil = 0.0_rk
      distintas = 0

      do i = 1, size(tiempos_ms)

         call system_clock(count=inicio)

         masa_llamada = masa_volatil
         altura_llamada = altura_volatil
         resultado = buscar_beta(masa_llamada, altura_llamada, objetivo, configuracion)
         beta_volatil = resultado%beta

         call system_clock(count=fin)

         tiempos_ms(i) = real(fin - inicio, rk) * 1000.0_rk / real(tasa, rk)

         ! La comparación queda fuera del intervalo medido. Se compara
         ! también beta_volatil, que así cumple además el papel de leer el
         ! valor guardado en la variable de destino.
         if (.not. (resultados_identicos(resultado, referencia) &
                    .and. reales_identicos(beta_volatil, referencia%beta))) then
            distintas = distintas + 1
         end if

      end do

   end subroutine medir_latencia

   ! --------------------------------------------------------------------------
   ! reales_identicos
   !
   ! Propósito:
   !   Decidir si dos reales son idénticos bit a bit. Se comparan sus bits
   !   como enteros de 64 bits (transfer) en lugar de usar ==, que gfortran
   !   señala con -Wcompare-reals; además así dos NaN con los mismos bits
   !   cuentan como iguales y 0 y -0 como distintos, que es lo que se quiere
   !   al comprobar que un cálculo repetido da exactamente lo mismo.
   !
   ! Entradas:
   !   a, b : reales de clase rk (64 bits).
   !
   ! Salida:
   !   iguales : verdadero solo si tienen los mismos bits.
   ! --------------------------------------------------------------------------
   pure function reales_identicos(a, b) result(iguales)
      real(rk), intent(in) :: a
      real(rk), intent(in) :: b
      logical :: iguales

      iguales = transfer(a, 0_int64) == transfer(b, 0_int64)

   end function reales_identicos

   ! --------------------------------------------------------------------------
   ! resultados_identicos
   !
   ! Propósito:
   !   Comparar dos resultados de buscar_beta: éxito, motivo, beta, tiempo,
   !   distancia, velocidad y contadores. Todos deben coincidir exactamente.
   !
   ! Entradas:
   !   a, b : resultados de buscar_beta.
   !
   ! Salida:
   !   iguales : verdadero solo si todos los campos coinciden.
   ! --------------------------------------------------------------------------
   pure function resultados_identicos(a, b) result(iguales)
      type(resultado_busqueda), intent(in) :: a
      type(resultado_busqueda), intent(in) :: b
      logical :: iguales

      iguales = (a%exito .eqv. b%exito) &
                .and. a%motivo == b%motivo &
                .and. reales_identicos(a%beta, b%beta) &
                .and. reales_identicos(a%caida%t, b%caida%t) &
                .and. reales_identicos(a%caida%x, b%caida%x) &
                .and. reales_identicos(a%caida%v, b%caida%v) &
                .and. a%caida%pasos_rk4 == b%caida%pasos_rk4 &
                .and. a%simulaciones == b%simulaciones &
                .and. a%pasos_rk4 == b%pasos_rk4

   end function resultados_identicos

   ! --------------------------------------------------------------------------
   ! formatear_real
   !
   ! Propósito:
   !   Convertir un real en texto sin espacios a los lados y sin asteriscos.
   !   Entre 1e-3 y 1e12 (y el cero) usa formato fijo con los decimales
   !   pedidos; fuera de ese rango, o si no es finito, notación científica
   !   con exponente de tres cifras (ES...E3, que siempre escribe la letra
   !   E). El campo de 40 caracteres sobra en ambos casos: con menos de
   !   1e12 hay a lo sumo 12 cifras enteras, el signo, el punto y los
   !   decimales.
   !
   ! Entradas:
   !   valor     : número que se escribe.
   !   decimales : cifras después del punto (de 0 a 20).
   !
   ! Salida:
   !   texto : el número alineado a la izquierda; quien llama aplica trim.
   ! --------------------------------------------------------------------------
   pure function formatear_real(valor, decimales) result(texto)
      real(rk), intent(in) :: valor
      integer, intent(in) :: decimales
      character(len=40) :: texto

      character(len=20) :: formato
      logical :: formato_fijo

      ! "abs(valor) <= 0" reconoce el cero sin comparar con igualdad; con
      ! NaN todas las comparaciones son falsas y va a notación científica.
      formato_fijo = (abs(valor) >= 1.0e-3_rk .and. abs(valor) < 1.0e12_rk) &
                     .or. abs(valor) <= 0.0_rk

      if (formato_fijo) then
         write(formato, '(A, I0, A)') '(F40.', decimales, ')'
      else
         write(formato, '(A, I0, A)') '(ES40.', decimales, 'E3)'
      end if

      write(texto, formato) valor
      texto = adjustl(texto)

   end function formatear_real

   ! --------------------------------------------------------------------------
   ! escribir_texto
   !
   ! Propósito:
   !   Escribir una línea "clave = valor" en la salida estándar, con la
   !   clave rellenada con espacios hasta 26 caracteres para alinear los
   !   valores. Para procesarla basta separar por el primer "=" y quitar los
   !   espacios de los lados.
   !
   ! Entradas:
   !   clave : nombre del dato, en minúsculas y sin espacios (ASCII).
   !   valor : texto del valor, sin espacios finales (ASCII).
   ! --------------------------------------------------------------------------
   subroutine escribir_texto(clave, valor)
      character(len=*), intent(in) :: clave
      character(len=*), intent(in) :: valor

      character(len=26) :: alineada

      alineada = clave
      write(output_unit, '(A, A, A)') alineada, ' = ', valor

   end subroutine escribir_texto

   ! --------------------------------------------------------------------------
   ! escribir_real
   !
   ! Propósito:
   !   Escribir "clave = valor" para un real, con formatear_real.
   !
   ! Entradas:
   !   clave     : nombre del dato.
   !   valor     : número.
   !   decimales : cifras después del punto.
   ! --------------------------------------------------------------------------
   subroutine escribir_real(clave, valor, decimales)
      character(len=*), intent(in) :: clave
      real(rk), intent(in) :: valor
      integer, intent(in) :: decimales

      call escribir_texto(clave, trim(formatear_real(valor, decimales)))

   end subroutine escribir_real

   ! --------------------------------------------------------------------------
   ! escribir_entero
   !
   ! Propósito:
   !   Escribir "clave = valor" para un entero, sin espacios (I0). Recibe
   !   int64 para servir tanto a los contadores de 64 bits como, convertidos
   !   con int(..., int64), a los enteros por defecto.
   !
   ! Entradas:
   !   clave : nombre del dato.
   !   valor : número entero.
   ! --------------------------------------------------------------------------
   subroutine escribir_entero(clave, valor)
      character(len=*), intent(in) :: clave
      integer(int64), intent(in) :: valor

      character(len=24) :: texto

      write(texto, '(I0)') valor
      call escribir_texto(clave, trim(texto))

   end subroutine escribir_entero

   ! --------------------------------------------------------------------------
   ! mostrar_caso
   !
   ! Propósito:
   !   Escribir los datos de entrada de la búsqueda, la configuración que
   !   influye en el resultado y el compilador con sus opciones.
   !
   ! Entradas:
   !   masa_persona, masa_equipo, masa_total : masas en kg.
   !   altura        : altura del salto en m.
   !   objetivo      : velocidad objetivo en m/s.
   !   configuracion : parámetros numéricos (se muestran las tolerancias).
   !
   ! Notas:
   !   compiler_version y compiler_options (Fortran 2008) describen la
   !   compilación de este archivo; medir.sh compila todos los módulos con
   !   las mismas opciones.
   ! --------------------------------------------------------------------------
   subroutine mostrar_caso(masa_persona, masa_equipo, masa_total, altura, objetivo, &
                           configuracion)
      real(rk), intent(in) :: masa_persona
      real(rk), intent(in) :: masa_equipo
      real(rk), intent(in) :: masa_total
      real(rk), intent(in) :: altura
      real(rk), intent(in) :: objetivo
      type(configuracion_numerica), intent(in) :: configuracion

      write(output_unit, '(A)') '# Demo de latencia de buscar_beta (Fortran 2008)'
      call escribir_texto('compilador', compiler_version())
      call escribir_texto('opciones', compiler_options())
      write(output_unit, '(A)') ''
      write(output_unit, '(A)') '# Datos del caso'
      call escribir_real('masa_persona_kg', masa_persona, 6)
      call escribir_real('masa_equipo_kg', masa_equipo, 6)
      call escribir_real('masa_total_kg', masa_total, 6)
      call escribir_real('altura_m', altura, 6)
      call escribir_real('objetivo_m_s', objetivo, 12)
      call escribir_real('objetivo_km_h', objetivo * factor_kmh, 6)
      call escribir_real('tolerancia_velocidad_m_s', configuracion%tolerancia_velocidad, 6)
      call escribir_real('tolerancia_tiempo_s', configuracion%tolerancia_tiempo, 6)

   end subroutine mostrar_caso

   ! --------------------------------------------------------------------------
   ! mostrar_resultado
   !
   ! Propósito:
   !   Escribir el resultado de la búsqueda: éxito, motivo, beta, tiempo,
   !   distancia y velocidad de llegada (m/s y km/h), la diferencia con el
   !   objetivo y el trabajo hecho (simulaciones y pasos RK4 por búsqueda).
   !
   ! Entradas:
   !   resultado : resultado de buscar_beta (el del calentamiento).
   !   objetivo  : velocidad objetivo en m/s.
   !
   ! Notas:
   !   Beta, tiempo y distancia llevan 9 decimales y la velocidad en m/s 12,
   !   para que la diferencia con el objetivo (menor que 1e-6 m/s) se vea en
   !   las cifras impresas y no quede oculta por el redondeo.
   ! --------------------------------------------------------------------------
   subroutine mostrar_resultado(resultado, objetivo)
      type(resultado_busqueda), intent(in) :: resultado
      real(rk), intent(in) :: objetivo

      character(len=2) :: exito

      if (resultado%exito) then
         exito = 'si'
      else
         exito = 'no'
      end if

      write(output_unit, '(A)') ''
      write(output_unit, '(A)') '# Resultado de la busqueda (llamada de calentamiento)'
      call escribir_texto('exito', trim(exito))
      call escribir_texto('motivo', trim(resultado%motivo))
      call escribir_real('beta_kg_s', resultado%beta, 9)
      call escribir_real('tiempo_s', resultado%caida%t, 9)
      call escribir_real('distancia_m', resultado%caida%x, 9)
      call escribir_real('velocidad_m_s', resultado%caida%v, 12)
      call escribir_real('velocidad_km_h', resultado%caida%v * factor_kmh, 9)
      call escribir_real('diferencia_velocidad_m_s', resultado%caida%v - objetivo, 6)
      call escribir_entero('simulaciones', int(resultado%simulaciones, int64))
      call escribir_entero('pasos_rk4', resultado%pasos_rk4)

   end subroutine mostrar_resultado

   ! --------------------------------------------------------------------------
   ! mostrar_medicion
   !
   ! Propósito:
   !   Escribir los datos de la medición (N, reloj, si las repeticiones
   !   coincidieron), las estadísticas en ms y el bloque CSV con el tiempo
   !   de cada repetición.
   !
   ! Entradas:
   !   tiempos_ms : tiempo de cada repetición, en ms (al menos uno).
   !   tasa       : cuentas por segundo de system_clock.
   !   distintas  : repeticiones con un resultado distinto del de referencia.
   !
   ! Notas:
   !   La resolución del reloj es 1 / tasa s = 1000 / tasa ms: ningún tiempo
   !   medido puede distinguir diferencias menores.
   ! --------------------------------------------------------------------------
   subroutine mostrar_medicion(tiempos_ms, tasa, distintas)
      real(rk), intent(in) :: tiempos_ms(:)
      integer(int64), intent(in) :: tasa
      integer, intent(in) :: distintas

      character(len=2) :: identicas
      integer :: i

      if (distintas == 0) then
         identicas = 'si'
      else
         identicas = 'no'
      end if

      write(output_unit, '(A)') ''
      write(output_unit, '(A)') '# Medicion (solo la llamada a buscar_beta; ' &
                                // '1 llamada de calentamiento sin medir)'
      call escribir_entero('repeticiones', int(size(tiempos_ms), int64))
      call escribir_entero('tasa_reloj_cuentas_s', tasa)
      call escribir_real('resolucion_reloj_ms', 1000.0_rk / real(tasa, rk), 6)
      call escribir_texto('repeticiones_identicas', trim(identicas))
      call escribir_entero('repeticiones_distintas', int(distintas, int64))

      write(output_unit, '(A)') ''
      write(output_unit, '(A)') '# Latencia de buscar_beta, en ms'
      call escribir_real('latencia_promedio_ms', media(tiempos_ms), 6)
      call escribir_real('latencia_minima_ms', minimo(tiempos_ms), 6)
      call escribir_real('latencia_mediana_ms', mediana(tiempos_ms), 6)
      call escribir_real('latencia_maxima_ms', maximo(tiempos_ms), 6)
      call escribir_real('latencia_desviacion_ms', desviacion_estandar(tiempos_ms), 6)

      write(output_unit, '(A)') ''
      write(output_unit, '(A)') '# Tiempos por repeticion (CSV)'
      write(output_unit, '(A)') 'repeticion,ms'
      do i = 1, size(tiempos_ms)
         write(output_unit, '(I0, A, A)') i, ',', trim(formatear_real(tiempos_ms(i), 6))
      end do

   end subroutine mostrar_medicion

   ! --------------------------------------------------------------------------
   ! mostrar_uso
   !
   ! Propósito:
   !   Escribir la forma de uso en la salida de errores, después del
   !   mensaje de error de los argumentos o de la validación. Los valores
   !   por defecto se toman de valores_defecto, los mismos que se convierten.
   ! --------------------------------------------------------------------------
   subroutine mostrar_uso()

      write(error_unit, '(A)') 'Uso: demo_latencia ' &
                               // '[masa_persona [masa_equipo [altura [repeticiones]]]]'
      write(error_unit, '(A)') '  masa_persona : masa del paracaidista en kg, ' &
                               // 'mayor que 0 (por defecto ' &
                               // trim(valores_defecto(1)) // ')'
      write(error_unit, '(A)') '  masa_equipo  : masa del equipo en kg, 0 o mayor (por defecto ' &
                               // trim(valores_defecto(2)) // ')'
      write(error_unit, '(A)') '  altura       : altura del salto en m, ' &
                               // 'mayor que 0 (por defecto ' &
                               // trim(valores_defecto(3)) // ')'
      write(error_unit, '(A, I0, A)') '  repeticiones : busquedas medidas, entero de 1 a ', &
                               maximo_repeticiones, ' (por defecto ' &
                               // trim(valores_defecto(argumento_repeticiones)) // ')'
      write(error_unit, '(A)') 'Los numeros usan punto decimal. ' &
                               // 'Ejemplo: demo_latencia 80 50 1500 30'

   end subroutine mostrar_uso

end program demo_latencia

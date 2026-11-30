! =============================================================================
! Archivo : prueba_busqueda.f90
! Proyecto: Simulación de caída amortiguada (pruebas de la implementación en
!           Fortran 2008)
!
! Propósito:
!   Probar la búsqueda automática de beta (src/fortran/busqueda.f90):
!     - el caso de estudio (masa total 130 kg, altura 1500 m, objetivo
!       8 / 3.6 m/s) y el mismo salto sin equipo (masa 80 kg): éxito,
!       velocidad dentro de la tolerancia, distancia igual a la altura,
!       beta frente a la que da la velocidad límite, y tiempo y velocidad
!       de impacto frente a la solución analítica con el beta hallado;
!     - objetivo inalcanzable (altura 0.1 m), objetivo alcanzado sin
!       resistencia (altura v² / (2 g)) y alturas a ambos lados del umbral
!       de viabilidad;
!     - los demás motivos de fallo: viabilidad no finita, límite superior
!       inválido, solución no encerrada, límite de iteraciones, precisión
!       insuficiente de la caída libre y fallo de una simulación, tanto al
!       encerrar la solución como al comprobar la viabilidad;
!     - el contador pasos_rk4 de la búsqueda (fuera del diseño, ver
!       tipos.f90): la suma de los de cada simulación, con una sola
!       simulación (sin resistencia) y con cinco (max_busqueda = 1).
!
! Relación con el diseño (docs/disenno-algoritmo.md):
!   - §10.2: criterio |v_impacto - objetivo| <= 1e-6 m/s.
!   - §10.3: viabilidad con la caída libre, raíz(2 g H).
!   - §10.4 y §10.5: encierro por duplicación y bisección.
!   - §10.6: motivos de buscar_beta.
!   - docs/modelo-matematico.md §8: beta lo calcula el algoritmo; la
!     prueba no escribe su valor, lo deduce de m g / objetivo.
!
! Tolerancias:
!   - Velocidad: la tolerancia de la búsqueda, 1e-6 m/s (§10.2).
!   - Beta: con 1500 m, beta T / m ≈ 3000 y la llegada ocurre a la
!     velocidad límite m g / beta (e^(-3000) es 0 en doble precisión, y
!     RK4 conserva exactamente ese punto fijo). Entonces
!     beta = m g / v y |beta - m g / objetivo| = (m g / objetivo)
!     |objetivo - v| / v <= beta_ref tol / (objetivo - tol), unos
!     2.6e-4 kg/s en el caso de estudio.
!   - Distancia, tiempo y velocidad del impacto: las cotas de
!     cotas_impacto (ver prueba_simulacion.f90 y solucion_analitica.f90).
! =============================================================================
program prueba_busqueda
   use, intrinsic :: iso_fortran_env, only: int64
   use constantes, only: rk, gravedad, velocidad_objetivo, tiempo_referencia
   use tipos, only: configuracion_numerica, resultado_caida, resultado_busqueda
   use simulacion, only: simular_caida
   use busqueda, only: buscar_beta
   use solucion_analitica, only: velocidad_analitica, tiempo_impacto_analitico, &
                                 paso_disenno, cotas_impacto
   use aserciones, only: verificar_cercano, verificar_verdadero, verificar_texto, verificar_entero
   implicit none

   ! Masa total del caso de estudio (80 + 50 kg) y la del salto con masa
   ! del equipo 0, en kg.
   real(rk), parameter :: masa_caso = 130.0_rk
   real(rk), parameter :: masa_sin_equipo = 80.0_rk
   ! Altura del caso de estudio, en m.
   real(rk), parameter :: altura = 1500.0_rk
   ! Altura con la que ni la caída libre llega al objetivo: raíz(2 g 0.1)
   ! ≈ 1.40 m/s < 2.22 m/s.
   real(rk), parameter :: altura_inalcanzable = 0.1_rk

   type(configuracion_numerica) :: configuracion
   integer :: fallos

   fallos = 0
   configuracion = configuracion_numerica()

   call probar_busqueda_exitosa('buscar_beta, caso de estudio', masa_caso, configuracion, fallos)
   call probar_busqueda_exitosa('buscar_beta, masa del equipo 0', masa_sin_equipo, configuracion, fallos)
   call probar_inalcanzable(configuracion, fallos)
   call probar_sin_resistencia(configuracion, fallos)
   call probar_borde_viabilidad(configuracion, fallos)
   call probar_viabilidad_no_finita(configuracion, fallos)
   call probar_revisar_precision(configuracion, fallos)
   call probar_viabilidad_sin_pasos(configuracion, fallos)
   call probar_limite_superior_invalido(configuracion, fallos)
   call probar_sin_encierro(configuracion, fallos)
   call probar_limite_iteraciones(configuracion, fallos)
   call probar_fallo_simulacion(configuracion, fallos)

   ! Única salida del programa: código distinto de 0 si algo falló.
   if (fallos > 0) error stop 1

contains

   ! --------------------------------------------------------------------------
   ! probar_busqueda_exitosa (§10.2 a §10.6)
   !
   ! Propósito:
   !   Buscar beta para un salto de 1500 m y comprobar la solución.
   !
   ! Entradas:
   !   etiqueta      : prefijo de los nombres de las pruebas.
   !   masa          : masa total, en kg.
   !   configuracion : parámetros numéricos por defecto.
   !
   ! Entradas y salidas:
   !   fallos : contador de fallas del programa.
   ! --------------------------------------------------------------------------
   subroutine probar_busqueda_exitosa(etiqueta, masa, configuracion, fallos)
      character(len=*), intent(in) :: etiqueta
      real(rk), intent(in) :: masa
      type(configuracion_numerica), intent(in) :: configuracion
      integer, intent(inout) :: fallos

      type(resultado_busqueda) :: resultado
      real(rk) :: tolerancia, beta_referencia, cota_beta, tiempo
      real(rk) :: cota_tiempo, cota_distancia, cota_velocidad

      resultado = buscar_beta(masa, altura, velocidad_objetivo, configuracion)

      tolerancia = configuracion%tolerancia_velocidad
      beta_referencia = masa * gravedad / velocidad_objetivo
      cota_beta = beta_referencia * tolerancia / (velocidad_objetivo - tolerancia)

      tiempo = tiempo_impacto_analitico(masa, resultado%beta, altura)
      call cotas_impacto(masa, resultado%beta, altura, paso_disenno(masa, resultado%beta, configuracion), &
                         resultado%caida%pasos_rk4, configuracion%tolerancia_tiempo, &
                         cota_tiempo, cota_distancia, cota_velocidad)

      call verificar_verdadero(etiqueta // ': exito', resultado%exito, fallos)
      call verificar_texto(etiqueta // ': motivo', resultado%motivo, 'Resistencia encontrada', fallos)
      call verificar_verdadero(etiqueta // ': simulacion final exitosa', resultado%caida%exito, fallos)
      call verificar_cercano(etiqueta // ': v = objetivo', resultado%caida%v, velocidad_objetivo, &
                             tolerancia, fallos)
      call verificar_cercano(etiqueta // ': x = H', resultado%caida%x, altura, cota_distancia, fallos)
      call verificar_cercano(etiqueta // ': beta = m g / objetivo', resultado%beta, beta_referencia, &
                             cota_beta, fallos)
      call verificar_cercano(etiqueta // ': t frente a la analitica', resultado%caida%t, tiempo, &
                             cota_tiempo, fallos)
      call verificar_cercano(etiqueta // ': v frente a la analitica', resultado%caida%v, &
                             velocidad_analitica(tiempo, masa, resultado%beta), cota_velocidad, fallos)

   end subroutine probar_busqueda_exitosa

   ! --------------------------------------------------------------------------
   ! probar_inalcanzable (§10.3)
   !
   ! Propósito:
   !   Con 0.1 m, raíz(2 g H) es menor que el objetivo menos la tolerancia:
   !   la búsqueda se rechaza sin simular.
   !
   ! Entradas y salidas:
   !   configuracion : parámetros por defecto.
   !   fallos        : contador de fallas del programa.
   ! --------------------------------------------------------------------------
   subroutine probar_inalcanzable(configuracion, fallos)
      type(configuracion_numerica), intent(in) :: configuracion
      integer, intent(inout) :: fallos

      type(resultado_busqueda) :: resultado

      resultado = buscar_beta(masa_caso, altura_inalcanzable, velocidad_objetivo, configuracion)

      call verificar_verdadero('buscar_beta, altura 0.1 m: sin exito', .not. resultado%exito, fallos)
      call verificar_texto('buscar_beta, altura 0.1 m: motivo', resultado%motivo, &
                           'Velocidad objetivo inalcanzable', fallos)
      call verificar_entero('buscar_beta, altura 0.1 m: simulaciones', resultado%simulaciones, 0, fallos)

   end subroutine probar_inalcanzable

   ! --------------------------------------------------------------------------
   ! probar_sin_resistencia (§10.3)
   !
   ! Propósito:
   !   Con H = objetivo² / (2 g), la caída libre llega justo al objetivo:
   !   basta beta = 0, confirmado con una sola simulación. Su velocidad
   !   difiere del objetivo en g * 5e-9 m/s como mucho (localización del
   !   impacto), muy por debajo de la tolerancia. Como es la única
   !   simulación, el total de pasos_rk4 de la búsqueda debe ser el de esa
   !   simulación, que es la que queda en resultado%caida.
   !
   ! Entradas y salidas:
   !   configuracion : parámetros por defecto.
   !   fallos        : contador de fallas del programa.
   ! --------------------------------------------------------------------------
   subroutine probar_sin_resistencia(configuracion, fallos)
      type(configuracion_numerica), intent(in) :: configuracion
      integer, intent(inout) :: fallos

      type(resultado_busqueda) :: resultado
      real(rk) :: altura_limite

      altura_limite = velocidad_objetivo**2 / (2.0_rk * gravedad)
      resultado = buscar_beta(masa_caso, altura_limite, velocidad_objetivo, configuracion)

      call verificar_verdadero('buscar_beta, H = v^2/(2 g): exito', resultado%exito, fallos)
      call verificar_texto('buscar_beta, H = v^2/(2 g): motivo', resultado%motivo, &
                           'Objetivo alcanzado sin resistencia', fallos)
      call verificar_cercano('buscar_beta, H = v^2/(2 g): beta = 0', resultado%beta, 0.0_rk, &
                             0.0_rk, fallos)
      call verificar_cercano('buscar_beta, H = v^2/(2 g): v = objetivo', resultado%caida%v, &
                             velocidad_objetivo, configuracion%tolerancia_velocidad, fallos)
      call verificar_entero('buscar_beta, H = v^2/(2 g): simulaciones', resultado%simulaciones, 1, fallos)
      call verificar_entero('buscar_beta, H = v^2/(2 g): pasos_rk4 = los de la simulacion', &
                            int(resultado%pasos_rk4), int(resultado%caida%pasos_rk4), fallos)

   end subroutine probar_sin_resistencia

   ! --------------------------------------------------------------------------
   ! probar_borde_viabilidad (§10.3)
   !
   ! Propósito:
   !   Comprobar el umbral de §10.3 a ambos lados y cerca de él, con alturas
   !   tales que raíz(2 g H) queda a 1.1 y a 0.9 tolerancias por debajo del
   !   objetivo:
   !     - objetivo - 1.1 tol: menor que objetivo - tol, así que es
   !       inalcanzable;
   !     - objetivo - 0.9 tol: dentro de la tolerancia, así que se alcanza
   !       sin resistencia. La caída libre simulada difiere de raíz(2 g H)
   !       en g * 5e-9 ≈ 5e-8 m/s como mucho (localización del impacto), y
   !       su velocidad queda a menos de 0.9 tol + 5e-8 ≈ 9.5e-7 m/s del
   !       objetivo, dentro de la tolerancia.
   !   Así, un umbral que se aparte de objetivo - tol en más de un 10 % (por
   !   ejemplo, objetivo - 1.5 tol) falla alguno de los dos casos. El
   !   redondeo de raíz(2 g H) es de unos 1e-15 m/s, mucho menor que la
   !   separación de 1e-7 m/s con el umbral.
   !
   ! Entradas y salidas:
   !   configuracion : parámetros por defecto.
   !   fallos        : contador de fallas del programa.
   ! --------------------------------------------------------------------------
   subroutine probar_borde_viabilidad(configuracion, fallos)
      type(configuracion_numerica), intent(in) :: configuracion
      integer, intent(inout) :: fallos

      type(resultado_busqueda) :: resultado
      real(rk) :: tolerancia, velocidad_libre

      tolerancia = configuracion%tolerancia_velocidad

      velocidad_libre = velocidad_objetivo - 1.1_rk * tolerancia
      resultado = buscar_beta(masa_caso, velocidad_libre**2 / (2.0_rk * gravedad), &
                              velocidad_objetivo, configuracion)
      call verificar_verdadero('buscar_beta, raiz(2 g H) = objetivo - 1.1 tol: sin exito', &
                               .not. resultado%exito, fallos)
      call verificar_texto('buscar_beta, raiz(2 g H) = objetivo - 1.1 tol: motivo', resultado%motivo, &
                           'Velocidad objetivo inalcanzable', fallos)

      velocidad_libre = velocidad_objetivo - 0.9_rk * tolerancia
      resultado = buscar_beta(masa_caso, velocidad_libre**2 / (2.0_rk * gravedad), &
                              velocidad_objetivo, configuracion)
      call verificar_verdadero('buscar_beta, raiz(2 g H) = objetivo - 0.9 tol: exito', &
                               resultado%exito, fallos)
      call verificar_texto('buscar_beta, raiz(2 g H) = objetivo - 0.9 tol: motivo', resultado%motivo, &
                           'Objetivo alcanzado sin resistencia', fallos)
      call verificar_cercano('buscar_beta, raiz(2 g H) = objetivo - 0.9 tol: v = objetivo', &
                             resultado%caida%v, velocidad_objetivo, tolerancia, fallos)

   end subroutine probar_borde_viabilidad

   ! --------------------------------------------------------------------------
   ! probar_viabilidad_no_finita (§10.3, §10.6)
   !
   ! Propósito:
   !   Con la mayor altura representable, 2 g H desborda y raíz(2 g H) es
   !   infinita: la búsqueda termina sin simular.
   !
   ! Entradas y salidas:
   !   configuracion : parámetros por defecto.
   !   fallos        : contador de fallas del programa.
   ! --------------------------------------------------------------------------
   subroutine probar_viabilidad_no_finita(configuracion, fallos)
      type(configuracion_numerica), intent(in) :: configuracion
      integer, intent(inout) :: fallos

      type(resultado_busqueda) :: resultado

      resultado = buscar_beta(masa_caso, huge(1.0_rk), velocidad_objetivo, configuracion)

      call verificar_verdadero('buscar_beta, altura huge: sin exito', .not. resultado%exito, fallos)
      call verificar_texto('buscar_beta, altura huge: motivo', resultado%motivo, &
                           'Fallo numerico al comprobar viabilidad', fallos)
      call verificar_entero('buscar_beta, altura huge: simulaciones', resultado%simulaciones, 0, fallos)

   end subroutine probar_viabilidad_no_finita

   ! --------------------------------------------------------------------------
   ! probar_revisar_precision (§10.3, §10.6)
   !
   ! Propósito:
   !   Con H = objetivo² / (2 g) la búsqueda simula la caída libre, pero con
   !   tolerancia_tiempo = 1e-2 s el refinamiento termina tras una sola
   !   bisección (de 0.02 a 0.01 s) y el instante del impacto puede quedar
   !   corrido hasta 5e-3 s: la velocidad difiere del objetivo en hasta
   !   g * 5e-3 ≈ 0.05 m/s, más que la tolerancia. La simulación tiene éxito,
   !   pero la búsqueda informa que hay que revisar su precisión.
   !
   ! Entradas y salidas:
   !   configuracion : parámetros por defecto (se usa una copia modificada).
   !   fallos        : contador de fallas del programa.
   ! --------------------------------------------------------------------------
   subroutine probar_revisar_precision(configuracion, fallos)
      type(configuracion_numerica), intent(in) :: configuracion
      integer, intent(inout) :: fallos

      type(configuracion_numerica) :: impacto_grueso
      type(resultado_busqueda) :: resultado

      impacto_grueso = configuracion
      impacto_grueso%tolerancia_tiempo = 1.0e-2_rk
      resultado = buscar_beta(masa_caso, velocidad_objetivo**2 / (2.0_rk * gravedad), &
                              velocidad_objetivo, impacto_grueso)

      call verificar_verdadero('buscar_beta, tolerancia_tiempo = 1e-2: sin exito', &
                               .not. resultado%exito, fallos)
      call verificar_texto('buscar_beta, tolerancia_tiempo = 1e-2: motivo', resultado%motivo, &
                           'Revisar precision de la simulacion', fallos)
      call verificar_entero('buscar_beta, tolerancia_tiempo = 1e-2: simulaciones', &
                            resultado%simulaciones, 1, fallos)

   end subroutine probar_revisar_precision

   ! --------------------------------------------------------------------------
   ! probar_viabilidad_sin_pasos (§10.3, §10.6)
   !
   ! Propósito:
   !   Con H = objetivo² / (2 g) y max_pasos = 0, la única simulación, la de
   !   la comprobación de viabilidad con beta = 0, no avanza ningún paso: la
   !   búsqueda termina con el motivo de esa simulación. A diferencia de
   !   probar_fallo_simulacion, el fallo ocurre en la rama de viabilidad y
   !   no al encerrar la solución.
   !
   ! Entradas y salidas:
   !   configuracion : parámetros por defecto (se usa una copia modificada).
   !   fallos        : contador de fallas del programa.
   ! --------------------------------------------------------------------------
   subroutine probar_viabilidad_sin_pasos(configuracion, fallos)
      type(configuracion_numerica), intent(in) :: configuracion
      integer, intent(inout) :: fallos

      type(configuracion_numerica) :: sin_pasos
      type(resultado_busqueda) :: resultado

      sin_pasos = configuracion
      sin_pasos%max_pasos = 0_int64
      resultado = buscar_beta(masa_caso, velocidad_objetivo**2 / (2.0_rk * gravedad), &
                              velocidad_objetivo, sin_pasos)

      call verificar_verdadero('buscar_beta, H = v^2/(2 g), max_pasos = 0: sin exito', &
                               .not. resultado%exito, fallos)
      call verificar_texto('buscar_beta, H = v^2/(2 g), max_pasos = 0: motivo', resultado%motivo, &
                           'Limite de pasos alcanzado', fallos)
      call verificar_entero('buscar_beta, H = v^2/(2 g), max_pasos = 0: simulaciones', &
                            resultado%simulaciones, 1, fallos)

   end subroutine probar_viabilidad_sin_pasos

   ! --------------------------------------------------------------------------
   ! probar_limite_superior_invalido (§10.4, §10.6)
   !
   ! Propósito:
   !   Con masa = 1e308 kg, el primer límite superior m / (1 s) = 1e308 kg/s
   !   es finito y su simulación (beta / m = 1, velocidad límite
   !   g ≈ 9.81 m/s) da una velocidad excesiva. Al duplicarlo, 2e308
   !   desborda a infinito y la búsqueda termina sin una segunda
   !   simulación.
   !
   ! Entradas y salidas:
   !   configuracion : parámetros por defecto.
   !   fallos        : contador de fallas del programa.
   ! --------------------------------------------------------------------------
   subroutine probar_limite_superior_invalido(configuracion, fallos)
      type(configuracion_numerica), intent(in) :: configuracion
      integer, intent(inout) :: fallos

      ! Masa cuyo doble desborda, en kg.
      real(rk), parameter :: masa_enorme = 1.0e308_rk

      type(resultado_busqueda) :: resultado

      resultado = buscar_beta(masa_enorme, altura, velocidad_objetivo, configuracion)

      call verificar_verdadero('buscar_beta, masa 1e308: sin exito', .not. resultado%exito, fallos)
      call verificar_texto('buscar_beta, masa 1e308: motivo', resultado%motivo, &
                           'Limite superior invalido', fallos)
      call verificar_entero('buscar_beta, masa 1e308: simulaciones', resultado%simulaciones, 1, fallos)

   end subroutine probar_limite_superior_invalido

   ! --------------------------------------------------------------------------
   ! probar_sin_encierro (§10.4)
   !
   ! Propósito:
   !   Con max_expansiones = 0, el primer límite superior (m / 1 s =
   !   130 kg/s, velocidad límite 9.81 m/s) todavía da una velocidad
   !   excesiva y no se puede duplicar.
   !
   ! Entradas y salidas:
   !   configuracion : parámetros por defecto (se usa una copia modificada).
   !   fallos        : contador de fallas del programa.
   ! --------------------------------------------------------------------------
   subroutine probar_sin_encierro(configuracion, fallos)
      type(configuracion_numerica), intent(in) :: configuracion
      integer, intent(inout) :: fallos

      type(configuracion_numerica) :: sin_expansiones
      type(resultado_busqueda) :: resultado

      sin_expansiones = configuracion
      sin_expansiones%max_expansiones = 0
      resultado = buscar_beta(masa_caso, altura, velocidad_objetivo, sin_expansiones)

      call verificar_verdadero('buscar_beta, max_expansiones = 0: sin exito', &
                               .not. resultado%exito, fallos)
      call verificar_texto('buscar_beta, max_expansiones = 0: motivo', resultado%motivo, &
                           'No se pudo encerrar la solucion', fallos)
      call verificar_entero('buscar_beta, max_expansiones = 0: simulaciones', &
                            resultado%simulaciones, 1, fallos)

   end subroutine probar_sin_encierro

   ! --------------------------------------------------------------------------
   ! probar_limite_iteraciones (§10.5)
   !
   ! Propósito:
   !   Con max_busqueda = 1 la bisección se detiene sin cumplir la
   !   tolerancia. Simulaciones: el encierro prueba 130, 260, 520 y
   !   1040 kg/s (velocidades límite 9.81, 4.91, 2.45 y 1.23 m/s; la última
   !   ya es menor que el objetivo) y la bisección prueba 520: cinco.
   !   El último candidato es el punto medio de [0, 1040] (§10.5, paso 1),
   !   4 m / (1 s) = 520 kg/s, exacto en binario: tolerancia 0. Otra
   !   división del intervalo también encerraría la solución y el resultado
   !   final cumpliría la tolerancia, así que solo este caso la detecta.
   !   El total de pasos_rk4 de la búsqueda debe ser la suma de pasos_rk4 de
   !   esas cinco simulaciones, que se repiten aquí con simular_caida (dan
   !   145479 pasos). Sus betas se calculan desde la masa como en §10.4 y
   !   §10.5, no se escriben como literales.
   !
   ! Entradas y salidas:
   !   configuracion : parámetros por defecto (se usa una copia modificada).
   !   fallos        : contador de fallas del programa.
   ! --------------------------------------------------------------------------
   subroutine probar_limite_iteraciones(configuracion, fallos)
      type(configuracion_numerica), intent(in) :: configuracion
      integer, intent(inout) :: fallos

      ! Simulaciones del encierro: m / (1 s) y sus tres duplicaciones; la
      ! cuarta (1040 kg/s) ya da una velocidad menor que el objetivo.
      integer, parameter :: simulaciones_encierro = 4

      type(configuracion_numerica) :: una_iteracion
      type(resultado_busqueda) :: resultado
      type(resultado_caida) :: caida
      ! Betas de las simulaciones de la búsqueda, en el orden en que se
      ! ejecutan, en kg/s: las del encierro y la del punto medio.
      real(rk) :: betas_simulados(simulaciones_encierro + 1)
      integer(int64) :: pasos_esperados
      integer :: k

      una_iteracion = configuracion
      una_iteracion%max_busqueda = 1
      resultado = buscar_beta(masa_caso, altura, velocidad_objetivo, una_iteracion)

      ! Encierro (§10.4): el límite superior parte de m / tiempo_referencia
      ! y se duplica.
      betas_simulados(1) = masa_caso / tiempo_referencia
      do k = 2, simulaciones_encierro
         betas_simulados(k) = 2.0_rk * betas_simulados(k - 1)
      end do
      ! Bisección (§10.5): punto medio de [0, último límite superior].
      betas_simulados(simulaciones_encierro + 1) = betas_simulados(simulaciones_encierro) / 2.0_rk

      ! Se usa la misma configuración que la búsqueda (max_busqueda no
      ! interviene en simular_caida), para repetir exactamente cada caída.
      pasos_esperados = 0_int64
      do k = 1, size(betas_simulados)
         caida = simular_caida(masa_caso, altura, betas_simulados(k), una_iteracion)
         pasos_esperados = pasos_esperados + caida%pasos_rk4
      end do

      call verificar_verdadero('buscar_beta, max_busqueda = 1: sin exito', &
                               .not. resultado%exito, fallos)
      call verificar_texto('buscar_beta, max_busqueda = 1: motivo', resultado%motivo, &
                           'Limite de iteraciones de busqueda alcanzado', fallos)
      call verificar_entero('buscar_beta, max_busqueda = 1: simulaciones', &
                            resultado%simulaciones, 5, fallos)
      call verificar_cercano('buscar_beta, max_busqueda = 1: beta = punto medio de [0, 1040]', &
                             resultado%beta, 4.0_rk * masa_caso / tiempo_referencia, 0.0_rk, fallos)
      call verificar_entero('buscar_beta, max_busqueda = 1: pasos_rk4 = suma de las simulaciones', &
                            int(resultado%pasos_rk4), int(pasos_esperados), fallos)

   end subroutine probar_limite_iteraciones

   ! --------------------------------------------------------------------------
   ! probar_fallo_simulacion (§10.6)
   !
   ! Propósito:
   !   Si una simulación falla, la búsqueda termina con el motivo de esa
   !   simulación. Con max_pasos = 10 la primera ya no llega al suelo.
   !
   ! Entradas y salidas:
   !   configuracion : parámetros por defecto (se usa una copia modificada).
   !   fallos        : contador de fallas del programa.
   ! --------------------------------------------------------------------------
   subroutine probar_fallo_simulacion(configuracion, fallos)
      type(configuracion_numerica), intent(in) :: configuracion
      integer, intent(inout) :: fallos

      type(configuracion_numerica) :: pocos_pasos
      type(resultado_busqueda) :: resultado

      pocos_pasos = configuracion
      pocos_pasos%max_pasos = 10_int64
      resultado = buscar_beta(masa_caso, altura, velocidad_objetivo, pocos_pasos)

      call verificar_verdadero('buscar_beta, max_pasos = 10: sin exito', &
                               .not. resultado%exito, fallos)
      call verificar_texto('buscar_beta, max_pasos = 10: motivo', resultado%motivo, &
                           'Limite de pasos alcanzado', fallos)
      call verificar_entero('buscar_beta, max_pasos = 10: simulaciones', &
                            resultado%simulaciones, 1, fallos)

   end subroutine probar_fallo_simulacion

end program prueba_busqueda

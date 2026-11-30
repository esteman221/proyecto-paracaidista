# Simulación de caída amortiguada

Proyecto de programación estructurada para simular la caída vertical
de un paracaidista mediante el método de Runge-Kutta de cuarto orden.

El mismo algoritmo se implementará en C, Pascal y Fortran.

## Objetivo

Calcular la velocidad y la distancia recorrida durante la caída,
y determinar automáticamente la constante de resistencia del
paracaídas necesaria para alcanzar una velocidad de aterrizaje
aproximada de 8 km/h.

## Entradas

- Masa del paracaidista, en kilogramos.
- Masa del equipo, en kilogramos.
- Altura del salto, en metros.

## Caso de estudio

- Masa del paracaidista: 80 kg.
- Masa del equipo: 50 kg.
- Altura del salto: 1500 m.
- Velocidad de aterrizaje objetivo: 8 km/h.

## Organización

- `src/c/`: implementación en C.
- `src/pascal/`: implementación en Pascal.
- `src/fortran/`: implementación en Fortran.
- `docs/`: modelo matemático y diseño.
- `docs/diagramas/`: diagramas Nassi-Schneiderman.
- `pruebas/`: casos de prueba y comparación de resultados.
- `investigacion/`: pregunta de investigación, demos por lenguaje
  y comparación de latencia entre lenguajes.

## Versionamiento

### v0.6.17 — Ajustes del script de compilación en Fortran

- Archivo `src/fortran/.gitattributes` que fija finales LF en los
  scripts `.sh`, para que `compilar.sh` funcione en Linux y WSL aunque
  se clone en Windows con `core.autocrlf=true`.
- `compilar.sh` anula `CDPATH` antes de calcular sus rutas.
- Se documenta que `FFLAGS=""` usa las banderas por defecto y que
  `FFLAGS` se separa por espacios.

### v0.6.16 — Comentarios de entrada y salida según la revisión

- Precondiciones documentadas en `capturar_entrada`, `mostrar_valor` y
  `mostrar_error`, y salidas en `mostrar_valor` (etiqueta de 34
  caracteres o menos por el `T35`).
- Se explica por qué `convertir_texto_a_real` es pública: pruebas
  unitarias y reutilización en el demo de latencia.

### v0.6.15 — Correcciones de la salida de resultados en Fortran

- La notación científica usa `ES18.6E3`, para que la letra E aparezca
  también con exponentes de tres cifras.
- Los valores entre 0 y 1e-3 se muestran en notación científica en
  lugar de verse como 0.000000; el cero conserva el formato fijo.
- `mostrar_error` empieza con una línea en blanco para no quedar
  pegado a la última indicación cuando la entrada se redirige.
- `main.f90` ya no imprime un título fuera del diagrama 01.

### v0.6.14 — Correcciones de la lectura de datos en Fortran

- `capturar_entrada` lee cada línea sin avanzar (`advance='no'`) para
  distinguir una línea completa de una recortada; una línea que no cabe
  se descarta y se rechaza siempre, no solo cuando su carácter 256 no
  es un espacio.
- La última línea sin salto final se sigue aceptando y se conserva la
  eliminación del retorno de carro final.
- `convertir_texto_a_real` ignora los tabuladores a los lados del
  número; los internos se siguen rechazando.

### v0.6.13 — Constante de la velocidad objetivo en Fortran

- Constante `velocidad_objetivo` (8 / 3.6 m/s) en
  `src/fortran/constantes.f90`, calculada a partir de los km/h.
- `main.f90` usa esa constante en lugar de calcular la división, para
  que el programa, las pruebas y el demo usen el mismo valor.

### v0.6.12 — Comentarios del núcleo según la revisión

- `calcular_derivadas` y `paso_rk4` documentan por qué son subrutinas
  puras: devuelven dos valores y equivalen a la FUNCION del diseño.
- La postcondición de `calcular_derivadas` aclara el caso de
  desbordamiento y que quien llama verifica la finitud.
- El comentario de `largo_motivo` indica que se usan los textos ASCII
  del pseudocódigo y no las variantes con tilde de los diagramas.

### v0.6.11 — Script de compilación en Fortran

- Script `src/fortran/compilar.sh` que compila los módulos en orden de
  dependencia y genera `build/fortran/paracaidista`.
- Compilador y banderas configurables con `FC` y `FFLAGS`.
- Funciona desde cualquier directorio en Git Bash, MSYS2 y Linux.

### v0.6.10 — Programa principal en Fortran

- Archivo `src/fortran/main.f90` con el programa `paracaidista`.
- Coordina la lectura, la validación, la búsqueda de beta y la
  presentación de resultados con selecciones anidadas, sin reintentos
  y con una sola salida al final.
- Informa la causa del error de lectura, de los datos inválidos o del
  fallo de la búsqueda.

### v0.6.9 — Salida de resultados en Fortran

- Subrutinas `mostrar_resultados` y `mostrar_error` en
  `src/fortran/entrada_salida.f90`.
- Se muestran beta, el tiempo hasta el impacto, la distancia descendida
  y la velocidad de impacto en m/s y km/h, con seis decimales.
- Los errores se escriben en la salida de errores con su causa.

### v0.6.8 — Lectura de datos en Fortran

- Archivo `src/fortran/entrada_salida.f90` con la subrutina pura
  `convertir_texto_a_real` y la subrutina `leer_datos`.
- Cada dato se captura como una línea de texto y solo se acepta si la
  entrada completa es un número; se rechazan los separadores y
  caracteres especiales de la lectura dirigida por lista.
- Sin reintentos: una lectura fallida se informa al programa principal.

### v0.6.7 — Validación de datos en Fortran

- Archivo `src/fortran/validacion.f90` con la subrutina pura
  `validar_datos`, sin entrada ni salida por consola.
- Comprueba que los valores sean finitos, que la persona y la altura
  sean positivas y que el equipo no sea negativo.
- Calcula la masa total y verifica que la suma sea finita.

### v0.6.6 — Función buscar_beta en Fortran

- Archivo `src/fortran/busqueda.f90` con la función pura `buscar_beta`.
- Comprobación de viabilidad con la velocidad de caída libre y caso
  sin resistencia.
- Expansión del límite superior por duplicación y bisección sobre beta
  hasta la tolerancia de velocidad.

### v0.6.5 — Función simular_caida en Fortran

- Función pura `simular_caida` en `src/fortran/simulacion.f90`.
- Avance con paso fijo desde el reposo y selección del paso según
  beta y la masa.
- Refinamiento del impacto desde el estado anterior al suelo.
- Causas de fallo: paso inválido, resultado no finito, tiempo detenido
  y límite de pasos.

### v0.6.4 — Función refinar_impacto en Fortran

- Archivo `src/fortran/simulacion.f90` con la función pura
  `refinar_impacto`.
- Bisección del tiempo adicional dentro del último paso, siempre desde
  el estado anterior al impacto.
- Detección de intervalo no reducible y de resultados no finitos.

### v0.6.3 — Función paso_rk4 en Fortran

- Subrutina pura `paso_rk4` en `src/fortran/modelo.f90`.
- Cuatro evaluaciones de `calcular_derivadas` con pendientes sin el
  factor h, desde el mismo estado inicial del paso.

### v0.6.2 — Función calcular_derivadas en Fortran

- Archivo `src/fortran/modelo.f90` con la subrutina pura
  `calcular_derivadas`.
- Evalúa dx/dt = v y dv/dt = g - (beta / m) v sin modificar el estado.

### v0.6.1 — Tipos de configuración y resultados en Fortran

- Archivo `src/fortran/tipos.f90` con la configuración numérica y los
  resultados del impacto, de la simulación y de la búsqueda de beta.
- Valores por defecto tomados de las tablas del diseño.
- Contadores de simulaciones y pasos RK4 para el demo de latencia.

### v0.6 — Módulo de constantes en Fortran

- Archivo `src/fortran/constantes.f90` con la clase de real de doble
  precisión, la gravedad, el tiempo de referencia de la búsqueda,
  la conversión a km/h y la velocidad objetivo.
- Solo constantes `parameter`, sin variables globales modificables.

### v0.5 — Estructura de la investigación

- Carpeta `investigacion/` para la pregunta de investigación.
- Carpetas de demos en C, Pascal y Fortran.
- README con el título y la función de cada parte.
- Plantilla `RESPUESTA.md` para la respuesta y la comparación
  de latencia entre lenguajes.

### v0.4.1 — Enunciado del Proyecto

- Se agrego el enunciado del Proyecto.
- Se modifico ligeramente el README principal.

### v0.4 — Respecto al uso de la IA

- Incorporación de USO-DE-LA-IA.md para documentar el apoyo
  de IA en la redacción y elaboración de diagramas SVG.

### v0.3.9 — Diagramas restantes realizados

- Diagramas restantes realizados. 

### v0.3.8 — Diagrama de busqueda de Beta

- Diagrama del proceso de Busqueda de Beta.
- Pendiente: diagramas de lectura, validación y presentación.

### v0.3.7 — Diagrama de refinar impacto

- Diagrama de refinamiento del impacto del paracaidista. 
- Pendiente: diagramas de búsqueda, entrada y salida.

### v0.3.6 — Diagrama de Simulacion de caida

- Diagrama de simulacion de caida.
- Pendiente: demas diagramas.

### v0.3.5 - Diagramas de RK4 y calcular derivada

- Diagramas de `calcular_derivadas` y `paso_rk4`.
- Pendiente: completar los diagramas restantes.

### v0.3.4 — Primer Diagrama

- Diagrama Nassi-Schneiderman de `main`.
- Pendiente: diagramas de las funciones auxiliares.

### v0.3.3 — Buscar_Beta (Disenno)

- Búsqueda automática de beta mediante bisección.
- Definición de tolerancias y límites de cálculo.
- Pendiente: diagramas Nassi-Schneiderman.

### v0.3.2 — Avance de Disenno

- Diseño de la simulación y refinamiento del impacto.
- Definición inicial del paso temporal y límites de cálculo.
- Pendiente: búsqueda de beta y diagramas Nassi-Schneiderman.

### v0.3.1.1 — Correcciones del README
- Agregar Readme

### v0.3.1 Correcciones a la funcion RK4

- Fórmulas y pseudocódigo de RK4 para distancia y velocidad.
- Pendiente: parámetros numéricos, detalle del impacto,
  búsqueda por bisección y diagramas Nassi-Schneiderman.

### v0.3 — Diseño del algoritmo (en desarrollo)

- Definición de las funciones y sus responsabilidades.
- Organización del flujo del programa desde `main`.
- Separación entre simulación de la caída y búsqueda de resistencia.
- Pendiente: detalle de RK4 y diagramas Nassi-Schneiderman.

### v0.2 — Modelo matemático

- Definición de supuestos, variables y unidades.
- Formulación de las ecuaciones de velocidad y distancia.
- Condiciones iniciales y criterio de llegada al suelo.
- Definición de la velocidad objetivo y del caso solicitado.
- Soluciones analíticas para verificar la simulación.
- Distinción entre velocidad límite y velocidad de impacto.

### v0.1.1 - Correccion del README
- Correccion del readme

### v0.1 — Estructura inicial

- Organización de carpetas para C, Pascal y Fortran.
- Directorios para documentación, diagramas y pruebas.
- Configuración de `.gitignore`.
- Descripción inicial del proyecto en el README.
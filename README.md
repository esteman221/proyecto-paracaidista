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

## Compilación y uso (C)

### Requisitos

- Compilador de C con soporte de C11 (`gcc` o `clang`). Se probó con
  GCC 16.2.0 de WinLibs.
- Bash para el script de compilación: Git Bash o MSYS2 en Windows, o
  el bash de Linux.

### Instalación en Windows

Opción 1: WinLibs con winget (mismo paquete que Fortran).

```powershell
winget install -e --id BrechtSanders.WinLibs.POSIX.UCRT
```

Opción 2: MSYS2, entorno UCRT64. Desde la terminal "MSYS2 UCRT64":

```bash
pacman -S mingw-w64-ucrt-x86_64-gcc
```

### Instalación en Linux

En Debian o Ubuntu:

```bash
sudo apt install gcc
```

### Compilación con el script

```bash
bash src/c/compilar.sh
```

Se puede ejecutar desde cualquier carpeta indicando la ruta del script.
Deja `paracaidista` (`paracaidista.exe` en Windows) y los `.o` en
`build/c/`, que no se versiona.

El script se configura con dos variables de entorno:

- `CC`: compilador de C. Por defecto, `gcc`.
- `CFLAGS`: banderas de compilación. Por defecto,
  `-std=c11 -Wall -Wextra -Wpedantic -Wshadow -Wconversion -Wfloat-equal -Wstrict-prototypes -Wmissing-prototypes`.
  En Windows agrega `-static` al enlazar.

Para usar otro compilador o agregar optimización:

```bash
CC=clang bash src/c/compilar.sh
CFLAGS="-std=c11 -Wall -Wextra -Wpedantic -O2" bash src/c/compilar.sh
```

### Compilación manual

Desde la raíz del repositorio en Bash:

```bash
mkdir -p build/c
gcc -std=c11 -Wall -Wextra -Wpedantic -Wshadow -Wconversion \
  -Wfloat-equal -Wstrict-prototypes -Wmissing-prototypes \
  src/c/tipos.c src/c/modelo.c src/c/simulacion.c src/c/busqueda.c \
  src/c/validacion.c src/c/entrada_salida.c src/c/main.c \
  -lm -o build/c/paracaidista
```

En Windows, agregue `-static` si desea un ejecutable sin dependencia de
DLLs externas.

### Ejecución y errores

Desde la raíz del repositorio:

- Git Bash o MSYS2: `build/c/paracaidista.exe`
- Linux: `build/c/paracaidista`
- PowerShell: `.\build\c\paracaidista.exe`

Acepta las mismas tres entradas por línea, reglas de formato (punto
decimal, notación científica con `e` o `d`, BOM UTF-8, LF/CRLF, menos de
256 caracteres), formato de salida y mensajes de error en `stderr` que la
implementación en Fortran (ver sección "Compilación y uso (Fortran)").

### Demo de latencia

`investigacion/demos/c/demo_latencia.c` mide la latencia de `buscar_beta`
en C11 (por defecto para el caso de estudio, 1 llamada de calentamiento y
N repeticiones). Para medir con `-O0` y `-O2`:

```bash
bash investigacion/demos/c/medir.sh [repeticiones]
```

Los resultados quedan en `investigacion/resultados/c-latencia.md`,
`c-latencia.csv`, `c-salida-O0.txt` y `c-salida-O2.txt`.

### Pruebas

Las pruebas de la implementación en C están en `pruebas/c/` y cubren
las mismas 271 verificaciones que la versión en Fortran (`prueba_constantes`,
`prueba_modelo`, `prueba_simulacion`, `prueba_busqueda`,
`prueba_validacion` y `prueba_programa.sh`):

```bash
bash pruebas/c/ejecutar_pruebas.sh
```

Compila en `build/pruebas-c/` con las banderas estrictas de C11, exige 0
advertencias, ejecuta las pruebas unitarias y de integración, y resume
los resultados.

## Compilación y uso (Fortran)

### Requisitos

- gfortran con soporte de Fortran 2008. Se probó con GNU Fortran
  16.2.0 de WinLibs.
- Bash para el script de compilación: Git Bash o MSYS2 en Windows, o
  el bash de Linux.

### Instalación en Windows

Opción 1: WinLibs con winget. Es la que se usó en el proyecto.

```powershell
winget install -e --id BrechtSanders.WinLibs.POSIX.UCRT
```

winget agrega la carpeta `bin` de gfortran al PATH del usuario, pero
las terminales que ya estaban abiertas no ven el cambio. Después de
instalar, abra una terminal nueva y compruebe con `gfortran --version`.

Opción 2: MSYS2, entorno UCRT64. Desde la terminal "MSYS2 UCRT64":

```bash
pacman -S mingw-w64-ucrt-x86_64-gcc-fortran
```

Compile y ejecute desde esa misma terminal, donde gfortran ya está en
el PATH.

### Instalación en Linux

En Debian o Ubuntu:

```bash
sudo apt install gfortran
```

### Compilación con el script

```bash
bash src/fortran/compilar.sh
```

Se puede ejecutar desde cualquier carpeta indicando la ruta del script.
Muestra cada comando antes de ejecutarlo y deja `paracaidista`
(`paracaidista.exe` en Windows), los `.o` y los `.mod` en
`build/fortran/`, que no se versiona.

El script se configura con dos variables de entorno:

- `FC`: compilador de Fortran. Por defecto, `gfortran`.
- `FFLAGS`: banderas de compilación y enlace. Por defecto,
  `-std=f2008 -Wall -Wextra -pedantic -fcheck=all`: Fortran 2008
  estricto, advertencias adicionales y comprobaciones en tiempo de
  ejecución. En Windows se agrega `-static` (ver la nota sobre las DLL).
  Si se define y no está vacía, reemplaza a las banderas
  por defecto; se separa por espacios, sin interpretar comillas.

Para usar otro compilador o agregar optimización:

```bash
FC=gfortran-14 bash src/fortran/compilar.sh   # por ejemplo, en Linux
FFLAGS="-std=f2008 -Wall -Wextra -pedantic -fcheck=all -O2" bash src/fortran/compilar.sh
```

Si no encuentra el compilador, el script termina con este mensaje:

```text
Error: no se encontro el compilador 'gfortran'. Instalelo o indique otro con FC.
```

En Windows, ejecute el script desde Git Bash o MSYS2. En PowerShell o
cmd, `bash` puede abrir el de WSL en lugar del de Git Bash.

### Orden de compilación de los módulos

En Fortran, `use modulo` lee el archivo `.mod` que el compilador
genera al compilar ese módulo. Por eso cada archivo se compila después
de los módulos que usa; con otro orden, la compilación falla porque
falta un `.mod`. El script sigue este orden:

1. `constantes.f90`: constantes compartidas. No usa otros módulos.
2. `tipos.f90`: usa `constantes`.
3. `modelo.f90`: usa `constantes`.
4. `simulacion.f90`: usa `constantes`, `tipos` y `modelo`.
5. `busqueda.f90`: usa `constantes`, `tipos` y `simulacion`.
6. `validacion.f90`: usa `constantes`.
7. `entrada_salida.f90`: usa `constantes` y `tipos`.
8. `main.f90`: usa `constantes`, `tipos`, `validacion`, `entrada_salida` y `busqueda`.

### Compilación manual

Sin el script, desde la raíz del repositorio y en Bash, con los
archivos en el orden de la lista anterior:

```bash
mkdir -p build/fortran
gfortran -std=f2008 -Wall -Wextra -pedantic -fcheck=all -J build/fortran \
  src/fortran/constantes.f90 src/fortran/tipos.f90 src/fortran/modelo.f90 \
  src/fortran/simulacion.f90 src/fortran/busqueda.f90 \
  src/fortran/validacion.f90 src/fortran/entrada_salida.f90 \
  src/fortran/main.f90 -o build/fortran/paracaidista
```

- La carpeta se crea antes porque gfortran no crea la de `-J`: si no
  existe, falla al escribir el primer `.mod`.
- `-J build/fortran` indica dónde se escriben y se buscan los `.mod`.

En PowerShell solo cambian la creación de la carpeta y el carácter de
continuación de línea:

```powershell
New-Item -ItemType Directory -Force build/fortran | Out-Null
gfortran -std=f2008 -Wall -Wextra -pedantic -fcheck=all -J build/fortran `
  src/fortran/constantes.f90 src/fortran/tipos.f90 src/fortran/modelo.f90 `
  src/fortran/simulacion.f90 src/fortran/busqueda.f90 `
  src/fortran/validacion.f90 src/fortran/entrada_salida.f90 `
  src/fortran/main.f90 -o build/fortran/paracaidista
```

### Ejecución

Desde la raíz del repositorio:

- Git Bash o MSYS2: `build/fortran/paracaidista.exe`
- Linux: `build/fortran/paracaidista`
- PowerShell: `.\build\fortran\paracaidista.exe`

El programa pide tres datos, en este orden y uno por línea, y cada uno
se confirma con Enter:

1. `Masa de la persona (kg):`, mayor que 0
2. `Masa del equipo (kg):`, 0 o mayor
3. `Altura inicial (m):`, mayor que 0

Cada valor debe cumplir estas reglas:

- El separador decimal es el punto: `80.5` es válido y `80,5` no.
- Un solo valor por línea; se ignoran los espacios y tabuladores a los
  lados.
- Se admite notación científica con `e` o `d`, como `1.5e3` o `1d3`.
- La línea debe tener menos de 256 caracteres.

Con datos correctos, el programa busca beta y muestra los resultados.
No hay reintentos: ante un dato incorrecto, informa la causa y
termina.

### Ejemplo con el caso de estudio

Los ejemplos usan el nombre de Windows; en Linux, quite `.exe`.

```text
$ printf '80\n50\n1500\n' | build/fortran/paracaidista.exe
Masa de la persona (kg): Masa del equipo (kg): Altura inicial (m): 
Resultados
Coeficiente de resistencia beta:          573.885155 kg/s
Tiempo hasta el impacto:                  675.226708 s
Distancia descendida:                    1500.000000 m
Velocidad de impacto:                       2.222222 m/s
Velocidad de impacto:                       7.999998 km/h
```

Como la entrada llega por una tubería, los valores no se muestran y
las tres indicaciones quedan en una sola línea. En una ejecución
interactiva, cada valor aparece después de su indicación.

La velocidad de impacto coincide con el objetivo de 8 km/h dentro de
la tolerancia de la búsqueda, 1e-6 m/s.

### Entrada redirigida

Los datos también pueden venir de un archivo con un valor por línea:

```bash
build/fortran/paracaidista.exe < datos.txt
build/fortran/paracaidista.exe < datos.txt > resultados.txt
```

PowerShell no tiene el operador `<`; en su lugar se usa una tubería:

```powershell
Get-Content datos.txt | .\build\fortran\paracaidista.exe
```

donde `datos.txt` contiene:

```text
80
50
1500
```

`datos.txt` puede estar en ASCII o UTF-8, con o sin BOM. Se aceptan
finales de línea LF y CRLF, y la última línea puede no terminar en
salto de línea.

### Errores

Si no puede dar un resultado, el programa escribe `Error: ` seguido de
la causa en la salida de errores estándar (stderr) y termina. Las
indicaciones y los resultados van a la salida estándar, de modo que al
redirigir solo la salida estándar (`> resultados.txt`) el error sigue
apareciendo en la terminal.

- `Lectura incorrecta; se requieren valores numericos`: algún dato no
  es un número o no cumple las reglas anteriores, la línea está vacía
  o faltan líneas en la entrada.
- `Los valores deben ser finitos`: `Inf`, `Infinity`, `NaN` o un número
  que desborda, como `1e999`.
- `Persona y altura deben ser positivas; equipo no negativo`: la masa
  de la persona o la altura es menor o igual a 0, o la masa del equipo
  es negativa.
- `La suma de masas no es finita`: las masas son finitas, pero su suma
  desborda, por ejemplo `1e308` y `1e308`.
- `Velocidad objetivo inalcanzable`: ni en caída libre se llega a
  8 km/h. Ocurre con alturas menores que unos 0.252 m.
- Otras causas, como `Limite de pasos alcanzado` (con alturas de
  cientos de kilómetros o más, como `1e6`), indican un fallo de la
  búsqueda o de la simulación.

Con `2>` el error se guarda aparte y no aparece en la terminal:

```text
$ printf 'abc\n50\n1500\n' | build/fortran/paracaidista.exe 2> errores.txt
Masa de la persona (kg): Masa del equipo (kg): Altura inicial (m): 
$ cat errores.txt
Error: Lectura incorrecta; se requieren valores numericos
```

El código de salida es 0 también cuando hay un error; para detectarlo
hay que revisar la salida de errores.

### Nota sobre las DLL en Windows

En Windows, `compilar.sh`, `ejecutar_pruebas.sh` y `medir.sh` enlazan
con `-static`, así que los ejecutables no dependen de las DLL de
gfortran (`libgfortran-5.dll`, `libgcc_s_seh-1.dll`) y funcionan en
cualquier terminal o computadora.

Sin `-static` (por ejemplo, con un `FFLAGS` propio que no lo incluya),
el programa necesita la carpeta `bin` de gfortran en el PATH y que
ninguna otra carpeta con DLL de MinGW, como la de otro MSYS2, aparezca
antes. Si falla, el programa termina sin pedir los datos: en PowerShell
con el código -1073741515 (DLL no encontrada) o -1073741511 (DLL de
otra versión).

### Pruebas

Las pruebas de la implementación en Fortran están en `pruebas/fortran/` y
se ejecutan con un solo comando, desde la raíz del repositorio o desde
cualquier carpeta indicando la ruta del script:

```bash
bash pruebas/fortran/ejecutar_pruebas.sh
```

El compilador se elige con `FC`, como en `compilar.sh` (por defecto,
`gfortran`). Las banderas son siempre las de `compilar.sh` por defecto,
`-std=f2008 -Wall -Wextra -pedantic -fcheck=all` (más `-static` en
Windows), porque las pruebas deben compilar sin advertencias con ellas.
En Windows, ejecútelo desde Git Bash o MSYS2. Las pruebas suponen la
aritmética de doble precisión que gfortran usa por defecto en x86-64; con
`-mfpmath=387` o `-ffast-math` algunos casos de desbordamiento y de `NaN`
cambian de resultado.

El script hace cuatro pasos:

1. Compila en `build/pruebas/` los módulos de `src/fortran/`, salvo
   `main.f90`, y los módulos de apoyo de las pruebas. Cualquier mensaje del
   compilador, aunque sea una advertencia, cuenta como problema.
2. Compila y ejecuta cada `pruebas/fortran/prueba_*.f90`. Si existe
   `timeout` de GNU coreutils, cada programa tiene un tiempo límite de
   300 s; todos terminan en pocos segundos.
3. Compila el programa con `compilar.sh`, que sobrescribe
   `build/fortran/`, y ejecuta `prueba_programa.sh` sobre
   `build/fortran/paracaidista`. Antes borra el ejecutable anterior: si la
   compilación falla, `prueba_programa` no se ejecuta y cuenta como una
   falla.
4. Muestra un resumen y termina con código 0 solo si todo pasa.

Qué cubre cada programa:

- `prueba_constantes.f90`: la gravedad, la velocidad objetivo, el factor
  de km/h, el tiempo de referencia y la configuración por defecto, frente
  a los datos del enunciado y del diseño escritos en la prueba.
- `prueba_modelo.f90`: `calcular_derivadas` con resultados exactos y
  `paso_rk4` integrado durante unos 10 s con beta = 0, 1, 10, 100, 600 y
  2000 kg/s, frente a la solución analítica; también comprueba que el
  método sea de orden 4.
- `prueba_simulacion.f90`: `simular_caida` con H = 1500 m y beta = 0, 1,
  10, 100 y 600 kg/s, con un impacto dentro del primer paso (H = 1 mm) y
  con H = 1.5 cm y beta = 2000 kg/s, donde el paso queda limitado por
  0.2 m / beta (distancia final igual a la altura, y tiempo y velocidad
  frente a la analítica); beta = 2000 kg/s solo se prueba con 1.5 cm,
  porque con 1500 m llega a la velocidad límite y no muestra el error de
  RK4. Con H = 1 mm, que el contador `pasos_rk4` sume el paso del bucle y
  las evaluaciones del refinamiento; `refinar_impacto` desde un estado
  exacto anterior al suelo; límite de pasos, paso inválido, resultados no
  finitos y fallos del refinamiento; el aviso de no convergencia del
  tiempo de impacto analítico.
- `prueba_busqueda.f90`: `buscar_beta` en el caso de estudio y con masa del
  equipo 0, con la velocidad a menos de 1e-6 m/s del objetivo; objetivo
  inalcanzable con 0.1 m, alcanzado sin resistencia y a 1.1 y 0.9
  tolerancias del borde de la viabilidad; todos los demás motivos de
  fallo; que el contador `pasos_rk4` sea la suma de los de sus
  simulaciones, sin resistencia y con `max_busqueda = 1`.
- `prueba_validacion.f90`: `validar_datos` con masas y alturas no válidas,
  `Inf`, `NaN` y una suma que desborda; `convertir_texto_a_real` con textos
  aceptados y rechazados.
- `prueba_programa.sh`: el ejecutable con la entrada por una tubería;
  compara beta y la velocidad en km/h como números con los valores que
  dan los datos del problema, y comprueba los mensajes de la salida de
  errores y el código de salida.

Los módulos de apoyo son `aserciones.f90`, con las verificaciones, y
`solucion_analitica.f90`, con la solución exacta del modelo (§9 de
`docs/modelo-matematico.md`) y las cotas de error. Las tolerancias se
calculan en cada caso a partir del error de RK4, que es O(h⁴), de la
tolerancia de tiempo del impacto (1e-8 s) y de la de velocidad
(1e-6 m/s); cada archivo explica las suyas.

Cada verificación escribe una línea:

- `OK  <nombre>`: se cumple. En las comparaciones numéricas siguen la
  diferencia obtenida (`|dif|`) y la tolerancia (`tol`), para ver el
  margen.
- `FALLA <nombre>`: no se cumple. Las líneas siguientes muestran el valor
  obtenido y el esperado y, en las numéricas, la diferencia y la
  tolerancia.

El resumen final cuenta las verificaciones aprobadas y fallidas de cada
programa. Si un programa termina con error sin escribir ninguna línea
`FALLA`, por ejemplo por una comprobación de `-fcheck=all` o por agotar el
tiempo límite, se muestra el motivo y cuenta como una falla. `Problemas de
compilacion` cuenta los errores y las advertencias del compilador.

Ejemplo real, con partes omitidas (`...`):

```text
$ bash pruebas/fortran/ejecutar_pruebas.sh
== Compilacion de los modulos en build/pruebas ==
gfortran -std=f2008 -Wall -Wextra -pedantic -fcheck=all -J build/pruebas -c src/fortran/constantes.f90 -o build/pruebas/constantes.o
...
== prueba_busqueda ==
OK  buscar_beta, caso de estudio: exito
OK  buscar_beta, caso de estudio: motivo
OK  buscar_beta, caso de estudio: simulacion final exitosa
OK  buscar_beta, caso de estudio: v = objetivo                    |dif| = 5.991E-007  tol = 1.000E-006
OK  buscar_beta, caso de estudio: x = H                           |dif| = 9.279E-009  tol = 1.111E-008
OK  buscar_beta, caso de estudio: beta = m g / objetivo           |dif| = 1.547E-004  tol = 2.582E-004
OK  buscar_beta, caso de estudio: t frente a la analitica         |dif| = 4.845E-009  tol = 8.649E-009
OK  buscar_beta, caso de estudio: v frente a la analitica         |dif| = 2.220E-015  tol = 5.255E-015
...
== prueba_programa ==
OK  programa, caso de estudio: codigo de salida 0
OK  programa, caso de estudio: salida de errores vacia
OK  programa, caso de estudio: beta = m g / objetivo              |dif| = 1.550E-04  tol = 2.587E-04
OK  programa, caso de estudio: velocidad = 8 km/h                 |dif| = 2.000E-06  tol = 4.100E-06
...
== Resumen ==
  prueba_busqueda        53 aprobadas,    0 fallidas
  prueba_constantes      14 aprobadas,    0 fallidas
  prueba_modelo          35 aprobadas,    0 fallidas
  prueba_simulacion      73 aprobadas,    0 fallidas
  prueba_validacion      64 aprobadas,    0 fallidas
  prueba_programa        32 aprobadas,    0 fallidas
  Total                 271 aprobadas,    0 fallidas
  Problemas de compilacion: 0
Resultado: todas las pruebas pasaron.
```

En `prueba_programa`, beta y la velocidad se leen de la salida con seis
decimales, por eso su diferencia es la del valor impreso.

### Demo de latencia

`investigacion/demos/fortran/demo_latencia.f90` responde en Fortran la
pregunta de investigación: busca beta, por defecto para el caso de
estudio, y mide cuánto tarda. Solo mide la llamada a `buscar_beta`, con
`system_clock`: tras una búsqueda de calentamiento sin medir, la repite
N veces y mide cada repetición por separado. Para medir, desde Bash
(en Windows, Git Bash o MSYS2):

```bash
bash investigacion/demos/fortran/medir.sh [repeticiones]
```

Por defecto hace 30 repeticiones; el compilador se elige con `FC`. El
script compila el demo con las banderas por defecto de `compilar.sh`,
comprueba que no haya advertencias y ejecuta esa versión con 1
repetición como prueba de humo, fuera de los resultados. Luego compila
sin `-fcheck` una versión con `-O0` y otra con `-O2`, en
`build/demo-fortran/O0/` y `build/demo-fortran/O2/`, y ejecuta ambas con
el caso de estudio. Deja en `investigacion/resultados/` el resumen
`fortran-latencia.md`, los tiempos en `fortran-latencia.csv` y las
salidas del demo. Esos archivos están versionados: cada ejecución los
reemplaza.

Después, cada versión se puede ejecutar directamente (en Linux, sin
`.exe`):

```bash
build/demo-fortran/O2/demo_latencia.exe [masa_persona [masa_equipo [altura [repeticiones]]]]
```

Los argumentos son opcionales y van en ese orden; los que faltan toman
los valores del caso de estudio: 80 kg, 50 kg, 1500 m y 30
repeticiones. Con un dato no válido, el demo escribe en la salida de
errores el mensaje y la forma de uso, y gfortran agrega al final la
línea `STOP 1`; el código de salida es 1. No crea archivos: su salida
son líneas `clave = valor` y un bloque CSV con el tiempo de cada
repetición. Ejemplo real, con partes omitidas (`...`):

```text
$ build/demo-fortran/O2/demo_latencia.exe 80 50 1500 3
...
beta_kg_s                  = 573.885154724
...
latencia_promedio_ms       = 17.780767
...
repeticion,ms
1,16.406300
2,18.211500
3,18.724500
```

La respuesta de la investigación está en `investigacion/RESPUESTA.md`,
y las mediciones completas, en `investigacion/resultados/`.

## Compilación y uso (Pascal)

### Requisitos

- Free Pascal Compiler (`fpc`), versión 3.2.2 o superior con soporte x86-64
  (`-Px86_64` en Windows para usar aritmética IEEE 754 de 64 bits en SSE2).
- Bash para los scripts: Git Bash o MSYS2 en Windows, o Bash en Linux.

### Instalación en Windows

Desde una terminal de PowerShell como Administrador:

```powershell
winget install -e --id FreePascal.FreePascalCompiler
```

Después de instalar, abra una terminal nueva y compruebe con `fpc -iV`.
Si `fpc` no aparece en el PATH, agregue `C:\FPC\3.2.2\bin\i386-win32`.

### Instalación en Linux

En Debian o Ubuntu:

```bash
sudo apt install fp-compiler
```

### Compilación con el script

```bash
bash src/pascal/compilar.sh
```

Deja el ejecutable `paracaidista` (`paracaidista.exe` en Windows) y los
archivos `.ppu`/`.o` en `build/pascal/`, que no se versiona. Por defecto
compila con `-Px86_64 -vewn -Sew -Cr -Co -Ci -Ct` en Windows (y sin
`-Px86_64` en Linux), tratando advertencias como errores y activando
comprobaciones de rango, desbordamiento, E/S y pila. Se puede personalizar
con `FPC` y `FPCFLAGS`.

### Ejecución

Desde la raíz del repositorio:

- Git Bash o MSYS2: `build/pascal/paracaidista.exe`
- Linux: `build/pascal/paracaidista`
- PowerShell: `.\build\pascal\paracaidista.exe`

Acepta las mismas entradas, reglas de formato y mensajes de error que la
versión en Fortran:

```text
$ printf '80\n50\n1500\n' | build/pascal/paracaidista.exe
Masa de la persona (kg): Masa del equipo (kg): Altura inicial (m): 
Resultados
Coeficiente de resistencia beta:          573.885155 kg/s
Tiempo hasta el impacto:                  675.226708 s
Distancia descendida:                    1500.000000 m
Velocidad de impacto:                       2.222222 m/s
Velocidad de impacto:                       7.999998 km/h
```

### Pruebas

```bash
bash pruebas/pascal/ejecutar_pruebas.sh
```

Compila sin advertencias ni notas las unidades de `src/pascal/`, los
módulos de apoyo (`aserciones.pas`, `solucion_analitica.pas`), los cinco
programas `prueba_*.pas` y el ejecutable principal, ejecutando las 271
verificaciones (incluyendo `prueba_programa.sh`).

### Demo de latencia

```bash
bash investigacion/demos/pascal/medir.sh [repeticiones]
```

Por defecto hace 30 repeticiones (los resultados versionados se generaron
con 100). Comprueba primero la compilación estricta con una prueba de humo
de 1 repetición, y luego compila y mide `-O-` y `-O2` sin comprobaciones
en tiempo de ejecución, dejando `pascal-latencia.md`, `pascal-latencia.csv`,
`pascal-salida-O0.txt` y `pascal-salida-O2.txt` en `investigacion/resultados/`.

## Versionamiento

### v0.14.1 — Versiones de C y Pascal identificadas por lenguaje

- Las entradas de C y de Pascal llevan el lenguaje entre paréntesis
  (por ejemplo `v0.10 (C)` y `v0.10.0 (Pascal)`), porque ambas se
  numeraron en paralelo desde v0.10.
- `AGENTS.md` actualizado: C y Pascal terminados, sus comandos y la
  regla del paréntesis para trabajos en paralelo.

### v0.14 — Integración de la versión en Pascal

- Integración de Pascal con `main`, que ya tenía C.
- Conflictos resueltos en el README y en `investigacion/RESPUESTA.md`:
  se conservan las filas y entradas de C y de Pascal.

### v0.12.2 (Pascal) — Datos de suscripción y prompts en USO-IA-PASCAL

- `docs/USO-IA-PASCAL.md` completado con la suscripción Google AI Pro
  (descuento estudiantil, ₡2 600 mensuales; ₡86.67 proporcionales a 1 día
  de uso) y la secuencia completa de prompts, incluida la revisión
  independiente de la Etapa 4.

### v0.12.1 (Pascal) — Correcciones tras la revisión independiente en Pascal

- Constantes tipadas declaradas inmutables (`{$J-}`) en `constantes.pas`,
  `estadisticas.pas` y `demo_latencia.pas`, y eliminación de `largo_motivo`
  sin uso en `constantes.pas`.
- En `entrada_salida.pas`: manejo exacto de líneas CRLF de 255 caracteres
  útiles en `capturar_entrada` y desempate por orden de magnitud efectivo
  entre desbordamiento y subdesbordamiento en `convertir_texto_a_real`.
- Comentario de dependencias corregido en `src/pascal/compilar.sh`,
  encabezados de subprograma completados en el demo y salida natural con
  `ExitCode := 1` en `demo_latencia.pas`.

### v0.12.0 (Pascal) — Demo de latencia, resultados y documentación en Pascal

- `investigacion/demos/pascal/`: `estadisticas.pas`, `demo_latencia.pas`
  (reutilizando `src/pascal/` con reloj de alta resolución de 64 bits),
  `medir.sh` y `.gitattributes` (LF para `.sh`).
- Medición con 100 repeticiones en `investigacion/resultados/`
  (`pascal-latencia.md`, `pascal-latencia.csv`, `pascal-salida-O0.txt`,
  `pascal-salida-O2.txt`): beta = 573.885155 kg/s, 25 simulaciones y
  837 049 pasos RK4; latencia promedio de 37.39 ms con `-O-` y 20.13 ms
  con `-O2`.
- Filas de Pascal actualizadas en `investigacion/RESPUESTA.md`, sección
  "Compilación y uso (Pascal)" en `README.md` y nota técnica
  `docs/USO-IA-PASCAL.md`.

### v0.11.0 (Pascal) — Suite de pruebas en Pascal

- Carpeta `pruebas/pascal/` con las unidades de apoyo `aserciones.pas` y
  `solucion_analitica.pas`, cinco programas de prueba (`prueba_constantes`,
  `prueba_modelo`, `prueba_simulacion`, `prueba_busqueda` y
  `prueba_validacion`), la prueba de integración `prueba_programa.sh`, el
  ejecutor `ejecutar_pruebas.sh` y `.gitattributes` (LF para `.sh`).
- 271 verificaciones aprobadas y 0 fallidas, compilando sin advertencias
  ni notas con `fpc -Px86_64 -vewn -Sew -Cr -Co -Ci -Ct`.

### v0.10.0 (Pascal) — Implementación principal en Pascal

- Unidades en `src/pascal/`: `constantes.pas`, `tipos.pas`, `modelo.pas`,
  `simulacion.pas`, `busqueda.pas`, `validacion.pas`, `entrada_salida.pas`
  y programa principal `main.pas`.
- Implementación estructurada en Free Pascal (sin POO), fiel al diseño y a
  los 8 diagramas Nassi-Schneiderman, con aritmética IEEE 754 de doble
  precisión (`-Px86_64`) y máscara de excepciones de coma flotante para
  manejar `Inf` y `NaN`.
- Script `src/pascal/compilar.sh` (con `.gitattributes` en LF) que compila
  sin advertencias con `-vewn -Sew -Cr -Co -Ci -Ct`.
- Verificación del caso de estudio (80 kg, 50 kg, 1500 m): beta =
  573.885155 kg/s, tiempo = 675.226708 s, velocidad = 7.999998 km/h.
### v0.13.1 (C) — Costo del plan estudiantil en USO-IA-C

- `docs/USO-IA-C.md`: registra el plan para estudiantes de ₡2 600
  mensuales (proporcional de ₡86.67 para 1 día) y aclara que la
  interfaz no expone el contador de tokens por conversación.

### v0.13 (C) — Documento de uso de la IA en C

- `docs/USO-IA-C.md`: registro del asistente, modelos usados,
  justificación del cambio de modelo, subagentes delegados y secuencia
  de prompts de la versión en C.

### v0.12 (C) — Suite de pruebas en C

- `pruebas/c/`: módulos de apoyo (`aserciones`, `solucion_analitica`),
  pruebas unitarias (`prueba_constantes`, `prueba_modelo`,
  `prueba_simulacion`, `prueba_busqueda`, `prueba_validacion`), pruebas
  del ejecutable (`prueba_programa.sh`) y ejecutor (`ejecutar_pruebas.sh`).
- 271 verificaciones aprobadas y 0 fallidas, compilando sin advertencias
  con las banderas estrictas de C11.
- Subsección "Pruebas" agregada en `README.md`.

### v0.11 (C) — Demo de latencia e investigación en C

- `investigacion/demos/c/demo_latencia.c`, `estadisticas.h/.c`,
  `medir.sh` y `.gitattributes`: demo de latencia en C11 reutilizando
  los módulos de `src/c/`.
- Mediciones de 100 repeticiones con `-O0` (43.50 ms promedio) y `-O2`
  (12.21 ms promedio) en `investigacion/resultados/c-latencia.*`.
- Actualización de `investigacion/RESPUESTA.md` y `README.md` con los
  resultados y uso del demo en C.

### v0.10.7 (C) — Instrucciones de compilación y uso en C

- Sección "Compilación y uso (C)" en `README.md` con requisitos,
  instalación, compilación con `src/c/compilar.sh` y manual, y uso
  del ejecutable.

### v0.10.6 (C) — Programa principal y script de compilación en C

- `src/c/main.c`: programa principal que solo coordina lectura,
  validación, búsqueda y salida (diagrama 01, código de salida 0).
- `src/c/compilar.sh` y `src/c/.gitattributes`: script de compilación
  con banderas estrictas de C11, enlace con `-lm` y `-static` en Windows.
- Verificado con el caso de estudio (`80`, `50`, `1500` -> `beta =
  573.885155 kg/s`) y casos de error.

### v0.10.5 (C) — Entrada y salida en C

- `src/c/entrada_salida.h` y `src/c/entrada_salida.c`:
  `convertir_texto_a_real`, `leer_datos`, `mostrar_resultados` y
  `mostrar_error` (diagramas 07 y 08).
- Conversión estricta con tolerancia a BOM UTF-8 y CRLF, exponentes
  `e`/`E`/`d`/`D`, rechazo de hexadecimales y signos fuera de lugar.

### v0.10.4 (C) — Validación de datos en C

- `src/c/validacion.h` y `src/c/validacion.c`: función
  `validar_datos` (diagrama 07) con comprobación de finitud, signos y
  desbordamiento en la suma de masas.

### v0.10.3 (C) — Búsqueda de beta en C

- `src/c/busqueda.h` y `src/c/busqueda.c`: función `buscar_beta`
  (diagrama 06) con viabilidad en caída libre, expansión del límite
  superior y bisección.

### v0.10.2 (C) — Simulación de la caída en C

- `src/c/simulacion.h` y `src/c/simulacion.c`: `refinar_impacto` y
  `simular_caida` (diagramas 04 y 05), evitando `-Wfloat-equal` con
  `!(medio > a && medio < b)`.

### v0.10.1 (C) — Modelo y paso RK4 en C

- `src/c/modelo.h` y `src/c/modelo.c`: `calcular_derivadas` y
  `paso_rk4` (diagramas 02 y 03).

### v0.10 (C) — Constantes y tipos en C

- `src/c/constantes.h`: constantes físicas y numéricas compartidas
  (`GRAVEDAD`, `TIEMPO_REFERENCIA`, `FACTOR_KMH`, `VELOCIDAD_OBJETIVO_KMH`,
  `VELOCIDAD_OBJETIVO`, `LARGO_MOTIVO`).
- `src/c/tipos.h` y `src/c/tipos.c`: registros `configuracion_numerica`,
  `resultado_impacto`, `resultado_caida`, `resultado_busqueda` y la
  función `configuracion_por_defecto()`.

### v0.9.3 — Enlace estático en Windows para Fortran

- `compilar.sh`, `ejecutar_pruebas.sh` y `medir.sh` enlazan con
  `-static` en Windows: los ejecutables ya no dependen de las DLL de
  gfortran, que fallaban si otro MSYS2 estaba antes en el PATH.
- Nota del README sobre las DLL actualizada.

### v0.9.2 — Instrucciones para asistentes de IA

- `AGENTS.md` con las reglas del proyecto para cualquier asistente;
  `CLAUDE.md`, `GEMINI.md` y `.github/copilot-instructions.md` remiten
  a él.
- Skill `orquestar-tarea` para tareas de varios pasos, con una sola
  revisión independiente.

### v0.9.1 — Nota técnica del uso de la IA en Fortran

- `docs/USO-IA-FORTRAN.md`: asistente de programación, plan Claude
  Pro, desglose de tokens, costo en colones y secuencia de prompts.
- Prompt inicial del orquestador en
  `docs/prompts/prompt-orquestador-fortran.md`.

### v0.9 — Integración de la versión en Fortran

- Integración a `main` de la implementación, las pruebas y el demo
  en Fortran.
- El uso de la IA en Fortran pasa a `docs/USO-IA-FORTRAN.md`, según
  la convención de v0.4.2 de un archivo por integrante.

### v0.8.11 — Ajustes finales del script de medición en Fortran

- Si `LoadPercentage` llega vacío, `medir.sh` registra la carga del
  procesador como "desconocida", en lugar de " % (...)".
- La prueba de humo con `-fcheck=all` guarda aparte la salida de
  errores y exige que quede vacía, como en las mediciones: un aviso en
  tiempo de ejecución también la detiene.

### v0.8.10 — Precisiones en el uso de la IA y en el demo

- `docs/USO-DE-LA-IA.md`: los cambios los revisaron agentes revisores
  distintos de su autor; precisiones en los ejemplos de la revisión,
  en el origen del diseño y en dónde se anotaron las discrepancias.
- "Demo de latencia": `medir.sh` se ejecuta desde Bash, también en
  Linux, y hace antes una prueba de humo con la versión estricta.
- Ante un error, el demo termina con la línea `STOP 1` de gfortran y
  código 1; la carpeta `bin` en el PATH se pide solo en Windows.

### v0.8.9 — Precisiones sobre el error de RK4 en la respuesta

- §2 de `RESPUESTA.md` define el factor de amplificación de RK4,
  R(q) = 1 − q + q²/2 − q³/6 + q⁴/24, y da el error exacto de v y el de
  x: ambos llevan el factor e^(−βt/m), no son solo proporcionales a él.
- El estancamiento de v se sitúa después del paso 388 (t = 7.76 s), el
  último que cambia la velocidad.

### v0.8.8 — Correcciones del script de medición en Fortran

- `medir.sh` rechaza más de 1000000 repeticiones antes de compilar, como
  indica su encabezado.
- Antes de escribir resultados comprueba que la salida del demo tenga
  todas las claves que usa y un tiempo por repetición, y que el mínimo
  supere la resolución del reloj; así no hay celdas vacías ni división
  entre cero.
- Ejecuta una vez la versión con `-fcheck=all`, con 1 repetición, como
  prueba de humo; no entra en los resultados.
- En Linux lee `lscpu` una sola vez y procesa su texto sin tuberías,
  para no detenerse por SIGPIPE con `pipefail`.

### v0.8.7 — Correcciones del demo de latencia en Fortran

- El demo termina con `stop 1` en lugar de `error stop 1`: escribe
  "STOP 1" sin la traza de gfortran y el código de salida sigue en 1.
- Un argumento de más de 256 caracteres tiene su propio mensaje, que
  toma el límite de `largo_argumento`; uno de 256 se acepta.
- El comentario de `medir_latencia` aclara que el orden entre la
  escritura `volatile` y el reloj lo da GCC, no el estándar, y que con
  gfortran 16.2 la llamada se queda en el bucle aun sin `volatile`.
- Líneas de código de 100 caracteres o menos; la salida no cambia.

### v0.8.6 — Precisiones en la respuesta de la investigación en Fortran

- La verificación analítica muestra 16 o 17 cifras, la convención del
  signo de la diferencia y el β numérico exacto; los valores analíticos
  se evaluaron en precisión extendida.
- Diferencia de velocidad corregida a -2.5e-15 m/s, explicada por el
  estancamiento de v desde t ≈ 7.8 s, y desglose de la diferencia de
  tiempo.
- La carga de otros programas y la conexión a la corriente se presentan
  como observaciones de quien midió, porque el script no las registra.
- `-O2` aparece idéntico a `-O0` en las cifras impresas y bit a bit
  entre las repeticiones de cada versión.

### v0.8.5 — Instrucciones del demo en Fortran

- Subsección "Demo de latencia" en "Compilación y uso (Fortran)": qué
  mide el demo, qué compila `medir.sh` y dónde deja los resultados.
- Ejecución directa del demo, con sus argumentos opcionales, sus
  valores por defecto y un fragmento real de su salida.
- Referencias a `investigacion/RESPUESTA.md` y a
  `investigacion/resultados/`.

### v0.8.4 — Uso de la IA en la implementación en Fortran

- `docs/USO-DE-LA-IA.md` describe cómo se usó la IA en la versión en
  Fortran: Claude Code con el modelo Claude, un orquestador y seis
  agentes con tareas distintas.
- Revisión cruzada de cada cambio por otro agente, con dos ejemplos de
  lo que se corrigió.
- Lo que aprobó el estudiante y la aclaración de que el diseño y los
  diagramas no se modificaron.

### v0.8.3 — Respuesta de la investigación en Fortran

- `investigacion/RESPUESTA.md` con el beta de Fortran, su comparación
  con la solución analítica y la causa de cada diferencia.
- Filas de Fortran en los resultados numéricos y en la latencia, con
  `-O0` y `-O2`, y el entorno de medición.
- Análisis y conclusión limitados a los datos de Fortran; las filas de
  C y Pascal no cambian.

### v0.8.2 — Resultados de latencia en Fortran

- `investigacion/resultados/`: `fortran-latencia.md`,
  `fortran-latencia.csv` y las salidas del demo, generados con
  `medir.sh 100`.
- 100 repeticiones por versión: con 30, el promedio de `-O2` cambió
  cerca de un 10 % entre dos ejecuciones.
- Beta de 573.885155 kg/s, con 25 simulaciones y 837049 pasos RK4 por
  búsqueda, idéntico con `-O0` y con `-O2`.
- Latencia promedio de 29.87 ms con `-O0` y de 19.14 ms con `-O2`.

### v0.8.1 — Script de medición de la latencia en Fortran

- `investigacion/demos/fortran/medir.sh`: comprueba que el demo compile
  sin advertencias y luego lo compila con `-O0` y con `-O2`, sin
  `-fcheck`, para medir.
- Ejecuta ambas versiones con el caso de estudio; las repeticiones se
  indican con un argumento o con `REPETICIONES` (por defecto 30).
- Registra el sistema operativo, el procesador, la memoria, el plan de
  energía, la carga, el compilador, las banderas y la fecha.
- Genera en `investigacion/resultados/` el resumen `.md`, los tiempos
  en `.csv` y las salidas del demo.
- `.gitattributes` con finales LF para los scripts `.sh`.

### v0.8 — Demo de latencia en Fortran

- Programa `investigacion/demos/fortran/demo_latencia.f90`, no
  interactivo: masas, altura y repeticiones como argumentos opcionales;
  por defecto, el caso de estudio y 30 repeticiones.
- Reutiliza `buscar_beta`, `validar_datos` y `convertir_texto_a_real`.
- Mide solo `buscar_beta` con `system_clock` de 64 bits, cada repetición
  por separado y después de una llamada de calentamiento.
- Variables `volatile` para que la optimización no saque la llamada del
  bucle ni la elimine.
- Módulo `estadisticas.f90`: media, mínimo, máximo, mediana y desviación
  estándar muestral.
- Salida en líneas `clave = valor` y un bloque CSV con cada tiempo.

### v0.7.16 — Precisiones en las instrucciones de las pruebas

- Ejemplo y totales de la subsección "Pruebas" tomados de la salida real
  con las pruebas de los contadores.
- Aclara que beta = 2000 kg/s solo se prueba con H = 1.5 cm, no con
  1500 m como daba a entender "con esas betas".
- La lista de lo que cubre cada programa incluye los contadores
  `pasos_rk4`.

### v0.7.15 — Pruebas de los contadores de pasos RK4

- `prueba_simulacion` comprueba que `pasos_rk4` de `simular_caida` sume
  el bucle principal y el refinamiento: con H = 1 mm, 1 + 21 + 1 = 23.
- `prueba_busqueda` comprueba que `pasos_rk4` de `buscar_beta` sea la
  suma de sus simulaciones: sin resistencia y con `max_busqueda = 1`.
- Los betas de esa suma se calculan desde la masa, como en §10.4 y §10.5.
- Detectan un contador que omita el refinamiento o que quede en 0.

### v0.7.14 — Prueba del punto medio en la bisección de beta

- `prueba_busqueda` comprueba que, con `max_busqueda = 1`, el último
  candidato sea exactamente el punto medio de [0, 1040] kg/s (§10.5).
- Una división del intervalo distinta de la mitad sigue dando un
  resultado dentro de la tolerancia, así que ningún otro caso la
  detectaba desde que la prueba del programa compara números.
- Totales del ejemplo de la subsección "Pruebas" actualizados.

### v0.7.13 — Actualización de las instrucciones de las pruebas

- La subsección "Pruebas" incluye `prueba_constantes`, los casos nuevos
  de cada programa y la comparación numérica de `prueba_programa.sh`.
- Indica el tiempo límite, que el paso 3 sobrescribe `build/fortran/` y
  la aritmética que suponen las pruebas.
- Ejemplo y totales tomados de la salida real actual.

### v0.7.12 — Aviso de no convergencia del oráculo

- `tiempo_impacto_analitico` devuelve NaN si Newton no converge en 100
  iteraciones, para que las pruebas que lo usan fallen en lugar de
  comparar con un tiempo incorrecto.
- `prueba_simulacion` comprueba ese aviso con beta = 1e-25 kg/s, un caso
  en el que Newton no llega a converger.

### v0.7.11 — Robustez del ejecutor de pruebas

- `ejecutar_pruebas.sh` borra el ejecutable antes de compilar el programa
  principal; si la compilación falla, no ejecuta `prueba_programa` y lo
  cuenta como una falla, en lugar de probar un ejecutable viejo.
- Cada programa de prueba tiene un tiempo límite de 300 s cuando existe
  `timeout` de GNU coreutils.
- El encabezado del script indica la aritmética que suponen las pruebas
  (IEEE de doble precisión, sin x87 ni `-ffast-math`).

### v0.7.10 — Prueba de las constantes del enunciado

- Programa `pruebas/fortran/prueba_constantes.f90`.
- Compara `gravedad`, `factor_kmh`, la velocidad objetivo (8 km/h,
  8 / 3.6 y 20 / 9 m/s) y `tiempo_referencia` con los datos del
  enunciado escritos en la prueba.
- Compara los valores por defecto de `configuracion_numerica()` con las
  tablas de §9.2 y §10.2 del diseño, porque las demás pruebas los toman
  del código.

### v0.7.9 — Pruebas de los motivos restantes de búsqueda y refinamiento

- `buscar_beta`: "Limite superior invalido" con masa 1e308, "Revisar
  precision de la simulacion" con una tolerancia de tiempo de 1e-2 s y
  fallo de la simulación dentro de la comprobación de viabilidad.
- El borde de viabilidad se prueba a 1.1 y a 0.9 tolerancias del
  objetivo, para detectar umbrales cercanos a objetivo − tolerancia.
- `refinar_impacto` con 5 refinamientos comprueba también que se hagan
  exactamente 5 evaluaciones.

### v0.7.8 — Pruebas del paso limitado y de resultados no finitos

- `prueba_modelo` integra también con beta = 2000 kg/s, cuyo paso queda
  limitado por 0.2 m / beta (q = 0.2).
- `prueba_simulacion` simula 1.5 cm con beta = 2000 kg/s: el impacto
  ocurre con el error de RK4 todavía apreciable y detecta un paso mayor
  que el del diseño.
- Motivo "Resultado numerico no finito" en `simular_caida` y en
  `refinar_impacto`, dentro de la bisección y en la evaluación final,
  con la cantidad de llamadas a `paso_rk4`.

### v0.7.7 — Comparación numérica en la prueba del programa

- `prueba_programa.sh` extrae con awk beta y la velocidad en km/h de la
  salida y los compara como números, en lugar de buscar dígitos fijos.
- Beta se compara con m g / objetivo, calculada en el script con los
  datos del problema, con la cota de la tolerancia de velocidad más el
  redondeo de la impresión.
- La velocidad se acepta por encima o por debajo de 8 km/h dentro de
  3.6e-6 km/h más ese redondeo.

### v0.7.6 — Instrucciones de las pruebas en Fortran

- Subsección "Pruebas" en "Compilación y uso (Fortran)": el comando, qué
  cubre cada programa, cómo leer el resumen y un ejemplo real.
- `prueba_busqueda` agrega alturas a ambos lados del umbral de
  viabilidad, que faltaban para detectar un umbral distinto de
  objetivo − tolerancia.

### v0.7.5 — Pruebas del programa principal

- Script `pruebas/fortran/prueba_programa.sh`, que recibe la ruta del
  ejecutable y le entrega los datos por una tubería.
- Comprueba por separado la salida estándar, la salida de errores y el
  código de salida.
- Caso de estudio, masa del equipo 0 y entradas con BOM, con CRLF o sin
  salto de línea final; errores con texto no numérico, masa negativa,
  altura 0.1 m y fin de archivo prematuro.

### v0.7.4 — Pruebas de validación de entradas

- Programa `pruebas/fortran/prueba_validacion.f90`.
- `validar_datos`: rechazo de masas de la persona y alturas 0 o
  negativas, de masas del equipo negativas, de `Inf` y `NaN` y de una
  suma de masas que desborda, con el motivo exacto; aceptación de la
  masa del equipo 0 y del caso de estudio.
- `convertir_texto_a_real`: textos que son un número, con espacios,
  tabuladores, exponentes `e` y `d` o signo, y textos que no lo son.

### v0.7.3 — Pruebas de buscar_beta

- Programa `pruebas/fortran/prueba_busqueda.f90`.
- Caso de estudio y salto con masa del equipo 0: velocidad dentro de
  1e-6 m/s, distancia igual a la altura, beta frente a m g / objetivo, y
  tiempo y velocidad frente a la solución analítica.
- Objetivo inalcanzable con 0.1 m y alcanzado sin resistencia con
  H = v² / (2 g).
- Demás motivos de fallo de la búsqueda.

### v0.7.2 — Pruebas de simular_caida y refinar_impacto

- Programa `pruebas/fortran/prueba_simulacion.f90`.
- `simular_caida` con beta = 0, 1, 10, 100 y 600 kg/s y con un impacto
  dentro del primer paso: éxito, distancia final igual a la altura, y
  tiempo y velocidad frente a la solución analítica.
- `refinar_impacto` desde un estado exacto anterior al suelo y sus
  caminos de error; límite de pasos y paso inválido en `simular_caida`.
- Cota de redondeo de la velocidad que tiene en cuenta el amortiguamiento
  de RK4, también en `prueba_modelo`.

### v0.7.1 — Pruebas de RK4 contra la solución analítica

- Programa `pruebas/fortran/prueba_modelo.f90`.
- `calcular_derivadas` con valores de resultado exacto y en la velocidad
  límite; `paso_rk4` con h = 0.
- Integración con el paso del diseño hasta 10 s, con beta = 0, 1, 10,
  100 y 600 kg/s, frente a la solución analítica: estado final y error
  máximo del recorrido.
- Orden observado de RK4 al dividir el paso entre 2.

### v0.7 — Base de pruebas en Fortran

- Carpeta `pruebas/fortran/` con el módulo `aserciones`, que informa cada
  verificación con `OK` o `FALLA` y cuenta las fallas.
- Módulo `solucion_analitica` con la solución exacta del modelo, estable
  cuando beta·t/m es pequeño, el tiempo de impacto por Newton y las cotas
  de error de RK4 y del impacto.
- Script `ejecutar_pruebas.sh`: compila sin advertencias, ejecuta los
  programas de prueba y resume los resultados.
- `.gitattributes` con finales LF para los scripts `.sh`.

### v0.6.23 — Precisiones en las instrucciones de uso en Fortran

- La nota de las DLL indica cuándo falla el programa y qué significa
  el código de PowerShell.
- La compilación manual recuerda el orden de los archivos y el error de
  lectura incluye los datos que no son números.

### v0.6.22 — Revisión de las instrucciones de uso en Fortran

- La entrada redirigida en PowerShell usa `Get-Content`; se quita
  `cmd /c`.
- Los archivos de datos pueden estar en UTF-8 con BOM.
- Límite de altura alcanzable corregido a unos 0.252 m.
- Ejemplo de `-static` con las banderas por defecto.
- Menos repeticiones; lista de módulos y nota de las DLL más breves.
- Bloques de código con su lenguaje.

### v0.6.21 — Descarte de varios BOM al inicio de la línea en Fortran

- `capturar_entrada` descarta todos los BOM de UTF-8 consecutivos al
  inicio de la línea, con un bucle controlado por bandera.
- Corrige la entrada desde Windows PowerShell 5.1 con
  `$OutputEncoding = [System.Text.Encoding]::UTF8`, que antepone dos BOM.

### v0.6.20 — Precisiones en comentarios de Fortran

- `mostrar_valor` aclara que, por debajo de 1e-3, el formato fijo
  conserva tres cifras significativas o menos.
- El encabezado de `compilar.sh` indica qué módulos usa `main`
  directamente y cuáles solo de forma indirecta.

### v0.6.19 — Lectura tolerante al BOM en Fortran

- `capturar_entrada` descarta la marca de orden de bytes de UTF-8
  (EF BB BF) al inicio de una línea, que Windows PowerShell 5.1 antepone
  a la entrada encadenada con la consola en UTF-8.
- La lectura no avanzante indica `pad='yes'` para no depender del modo
  con que se preconecta la entrada estándar.

### v0.6.18 — Instrucciones de compilación y uso en Fortran

- Sección "Compilación y uso (Fortran)" en el README: requisitos,
  instalación de gfortran en Windows y Linux, compilación con
  `compilar.sh` o manual y orden de compilación de los módulos.
- Ejecución con el caso de estudio y con entrada redirigida, y mensajes
  de error, que salen por la salida de errores estándar.
- Nota sobre `libgfortran-5.dll` en Windows y la compilación con
  `-static`.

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

### v0.4.2 — Actualizacion del uso de la IA

- Se creo "USO-IA-P1.md" que dice el uso de IA de la persona 1. 
- Se elimina USO-DE-LA-IA.md. 
- La idea es que cada integrante documente el uso de la IA en su caso.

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
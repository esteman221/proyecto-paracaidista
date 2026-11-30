#!/usr/bin/env bash
# =============================================================================
# Archivo : medir.sh
# Proyecto: Simulación de caída amortiguada (demo de la pregunta de
#           investigación en Fortran 2008)
#
# Propósito:
#   Medir de forma reproducible la latencia de buscar_beta en Fortran para
#   la pregunta de investigación (investigacion/README.md): compila el demo,
#   lo ejecuta sin optimización (-O0) y con optimización (-O2) en el caso de
#   estudio, registra el entorno y guarda los resultados en
#   investigacion/resultados/.
#
# Uso (desde cualquier directorio; funciona en Git Bash, MSYS2 y Linux):
#   bash investigacion/demos/fortran/medir.sh          # 30 repeticiones
#   bash investigacion/demos/fortran/medir.sh 100      # 100 repeticiones
#   REPETICIONES=100 bash investigacion/demos/fortran/medir.sh
#   FC=gfortran-14 bash investigacion/demos/fortran/medir.sh
#
# Variables de entorno:
#   FC           : compilador de Fortran (por defecto gfortran).
#   REPETICIONES : repeticiones medidas por versión, si no se da como
#                  argumento (por defecto 30). Entero de 1 a 1000000.
#   Las banderas son fijas para que la medición sea comparable.
#
# Pasos:
#   1. Compila en build/demo-fortran/estricto/ los módulos de src/fortran/
#      (todos menos main.f90), estadisticas.f90 y demo_latencia.f90, en ese
#      orden, con -std=f2008 -Wall -Wextra -pedantic -fcheck=all, solo para
#      comprobar que no haya advertencias. Si el compilador escribe algo,
#      aunque sea una advertencia, el script falla.
#   2. Compila las dos versiones que se miden, SIN -fcheck para no medir
#      las comprobaciones en tiempo de ejecución:
#        -std=f2008 -O0 en build/demo-fortran/O0/
#        -std=f2008 -O2 en build/demo-fortran/O2/
#   3. Ejecuta cada versión con el caso de estudio (80 kg, 50 kg, 1500 m) y
#      N repeticiones; primero -O0 y después -O2, una tras otra. Falla si el
#      demo termina con error, escribe algo en la salida de errores, la
#      búsqueda no tiene éxito o las repeticiones no dan todas lo mismo.
#   4. Registra el entorno: sistema operativo, procesador, memoria,
#      compilador, banderas, fecha y repeticiones.
#   5. Escribe en investigacion/resultados/:
#        fortran-latencia.md      : entorno, resultados y estadísticas;
#        fortran-latencia.csv     : tiempo de cada repetición
#                                   (optimizacion,repeticion,ms);
#        fortran-salida-O0.txt y fortran-salida-O2.txt : salidas del demo.
#      Los archivos se preparan en build/demo-fortran/ y solo se copian al
#      final, si todo salió bien, para no dejar resultados a medias.
#
# Recomendaciones para medir:
#   Cerrar otros programas que usen el procesador y conectar el equipo a la
#   corriente. El script registra la carga del procesador al empezar, pero
#   no puede comprobar qué hacen otros programas durante la medición.
#
# Nota: este archivo debe conservar finales de línea LF; con CRLF, bash no
# puede interpretarlo (ver investigacion/demos/fortran/.gitattributes).
# =============================================================================
set -euo pipefail

# Igual que en compilar.sh: con CDPATH definida, cd puede imprimir el
# directorio de destino y romper las rutas calculadas abajo.
unset CDPATH

# Las rutas se calculan desde la ubicación del script, no desde el
# directorio actual.
directorio_script="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" > /dev/null && pwd)"
raiz="$(cd -- "$directorio_script/../../.." > /dev/null && pwd)"

uso="Uso: bash investigacion/demos/fortran/medir.sh [repeticiones]"

FC="${FC:-gfortran}"

if [ "$#" -gt 1 ]; then
   echo "Error: se acepta un solo argumento, las repeticiones." >&2
   echo "$uso" >&2
   exit 1
fi

# Repeticiones: argumento, variable REPETICIONES o 30. Se exige un entero
# positivo escrito solo con dígitos (a lo sumo 7, para no desbordar la
# aritmética de bash); el demo rechaza los mayores que 1000000.
repeticiones="${1:-${REPETICIONES:-30}}"
if ! [[ "$repeticiones" =~ ^[1-9][0-9]{0,6}$ ]]; then
   echo "Error: las repeticiones deben ser un entero positivo (se recibio '$repeticiones')." >&2
   echo "$uso" >&2
   exit 1
fi

# Caso de estudio de la pregunta de investigación: masa de la persona (kg),
# masa del equipo (kg) y altura (m).
caso=(80 50 1500)

banderas_estrictas=(-std=f2008 -Wall -Wextra -pedantic -fcheck=all)
banderas_O0=(-std=f2008 -O0)
banderas_O2=(-std=f2008 -O2)

# En Windows (Git Bash/MSYS2/Cygwin) los ejecutables llevan sufijo .exe.
case "$(uname -s)" in
   MINGW* | MSYS* | CYGWIN*) sistema="windows"; sufijo=".exe" ;;
   Linux*) sistema="linux"; sufijo="" ;;
   *) sistema="otro"; sufijo="" ;;
esac

if ! command -v "$FC" > /dev/null 2>&1; then
   echo "Error: no se encontro el compilador '$FC'. Instalelo o indique otro con FC." >&2
   exit 1
fi

# Se trabaja desde la raíz para mostrar rutas relativas cortas (la ruta del
# repositorio puede tener espacios) y para que las opciones que el demo
# informa (compiler_options) no incluyan rutas propias de cada equipo.
cd "$raiz"
fuentes="src/fortran"
demo="investigacion/demos/fortran"
salida="build/demo-fortran"
resultados="investigacion/resultados"

# Módulos de producción en orden de dependencia, el de compilar.sh sin main
# (ver su encabezado). Luego los del demo: estadisticas usa constantes, y
# demo_latencia usa estadisticas y los módulos de producción.
modulos_produccion=(constantes tipos modelo simulacion busqueda validacion entrada_salida)
archivos_demo=(estadisticas demo_latencia)

# -----------------------------------------------------------------------------
# compilar <comando...>
#   Muestra el comando, lo ejecuta y termina el script con error si el
#   compilador falla o escribe cualquier mensaje (una advertencia cuenta
#   como falla, igual que en pruebas/fortran/ejecutar_pruebas.sh).
# -----------------------------------------------------------------------------
compilar() {
   local registro estado=0
   echo "$*"
   registro="$("$@" 2>&1)" || estado=$?
   if [ -n "$registro" ]; then
      printf '%s\n' "$registro"
   fi
   if [ "$estado" -ne 0 ]; then
      echo "Error: fallo la compilacion (codigo $estado)." >&2
      exit 1
   fi
   if [ -n "$registro" ]; then
      echo "Error: el compilador escribio mensajes; se exige compilar sin advertencias." >&2
      exit 1
   fi
}

# -----------------------------------------------------------------------------
# construir <carpeta> <banderas...>
#   Compila en una carpeta vacía los módulos y el demo, en orden, y enlaza
#   <carpeta>/demo_latencia (con .exe en Windows).
# -----------------------------------------------------------------------------
construir() {
   local carpeta="$1"
   shift
   local objetos=() modulo
   rm -rf -- "$carpeta"
   mkdir -p "$carpeta"
   for modulo in "${modulos_produccion[@]}"; do
      compilar "$FC" "$@" -J "$carpeta" -c "$fuentes/$modulo.f90" -o "$carpeta/$modulo.o"
      objetos+=("$carpeta/$modulo.o")
   done
   for modulo in "${archivos_demo[@]}"; do
      compilar "$FC" "$@" -J "$carpeta" -c "$demo/$modulo.f90" -o "$carpeta/$modulo.o"
      objetos+=("$carpeta/$modulo.o")
   done
   compilar "$FC" "$@" "${objetos[@]}" -o "$carpeta/demo_latencia$sufijo"
}

# -----------------------------------------------------------------------------
# valor <archivo> <clave>
#   Escribe el valor de la primera línea "clave = valor" del archivo, sin
#   espacios a los lados. Termina el script si la clave no está.
# -----------------------------------------------------------------------------
valor() {
   local texto
   texto="$(awk -v clave="$2" '
      index($0, "=") > 0 {
         k = substr($0, 1, index($0, "=") - 1)
         gsub(/[ \t]+$/, "", k)
         if (k == clave) {
            v = substr($0, index($0, "=") + 1)
            gsub(/^[ \t]+|[ \t]+$/, "", v)
            print v
            exit
         }
      }' "$1")"
   if [ -z "$texto" ]; then
      echo "Error: no se encontro '$2' en $1." >&2
      exit 1
   fi
   printf '%s\n' "$texto"
}

# -----------------------------------------------------------------------------
# medir <version>
#   Ejecuta build/demo-fortran/<version>/demo_latencia con el caso de
#   estudio y guarda su salida, sin retornos de carro (gfortran en Windows
#   termina las líneas con CRLF), en build/demo-fortran/fortran-salida-
#   <version>.txt. Termina el script si el demo falla, escribe algo en la
#   salida de errores, la búsqueda no tiene éxito o alguna repetición dio un
#   resultado distinto.
# -----------------------------------------------------------------------------
medir() {
   local version="$1"
   local ejecutable="$salida/$version/demo_latencia$sufijo"
   local crudo="$salida/fortran-salida-$version.txt"
   local errores="$salida/errores-$version.txt"
   local estado=0
   echo "$ejecutable ${caso[*]} $repeticiones"
   "$ejecutable" "${caso[@]}" "$repeticiones" 2> "$errores" | tr -d '\r' > "$crudo" || estado=$?
   if [ "$estado" -ne 0 ] || [ -s "$errores" ]; then
      cat "$crudo"
      cat "$errores" >&2
      echo "Error: el demo $version termino con codigo $estado o escribio errores." >&2
      exit 1
   fi
   if [ "$(valor "$crudo" exito)" != "si" ] || [ "$(valor "$crudo" repeticiones_identicas)" != "si" ]; then
      cat "$crudo"
      echo "Error: el demo $version no encontro beta o sus repeticiones no coinciden." >&2
      exit 1
   fi
}

# -----------------------------------------------------------------------------
# registrar_entorno
#   Guarda en variables los datos del equipo. En Windows los toma de
#   PowerShell (Get-CimInstance); en Linux, de /etc/os-release, lscpu y
#   /proc. Lo que no se pueda obtener queda como "desconocido".
#   uname se usa con -s -r -v -m -o, que es "uname -a" sin el nombre del
#   equipo (-n): no influye en la medición y no conviene publicarlo.
# -----------------------------------------------------------------------------
registrar_entorno() {
   local powershell="" candidato="" informe=""
   uname_texto="$(uname -s -r -v -m -o 2> /dev/null || uname -s -r -v -m)"
   so="desconocido"
   version_so="desconocida"
   cpu="desconocido"
   nucleos="desconocido"
   hilos="desconocido"
   frecuencia="desconocida"
   memoria="desconocida"
   plan_energia="no aplica"
   carga="desconocida"

   if [ "$sistema" = "windows" ]; then
      # powershell.exe no siempre está en el PATH de Git Bash; se busca
      # también en su carpeta de Windows.
      if command -v powershell.exe > /dev/null 2>&1; then
         powershell="powershell.exe"
      elif [ -n "${SYSTEMROOT:-}" ] && command -v cygpath > /dev/null 2>&1; then
         candidato="$(cygpath -u "$SYSTEMROOT")/System32/WindowsPowerShell/v1.0/powershell.exe"
         if [ -x "$candidato" ]; then
            powershell="$candidato"
         fi
      fi
      if [ -n "$powershell" ]; then
         # La salida se pide en UTF-8 porque el nombre del sistema puede
         # estar en otro idioma. El plan de energía se identifica por su
         # GUID, que no depende del idioma; los planes conocidos se nombran
         # y los demás se dejan como GUID. En "`$1" el acento grave evita
         # que PowerShell tome $1 como una variable.
         informe="$("$powershell" -NoProfile -NonInteractive -Command '
            [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
            $os = Get-CimInstance Win32_OperatingSystem
            $cpus = @(Get-CimInstance Win32_Processor)
            $cs = Get-CimInstance Win32_ComputerSystem
            $guid = ((powercfg /getactivescheme) -join " ") -replace ".*([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}).*", "`$1"
            $planes = @{
               "381b4222-f694-41f0-9685-ff5bb260df2e" = "Equilibrado"
               "8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c" = "Alto rendimiento"
               "a1841308-3541-4fab-bc81-f71556f20b4a" = "Economizador"
               "e9a42b02-d5df-448d-aa00-03f14749eb61" = "Maximo rendimiento"
            }
            $plan = $planes[$guid]
            if (-not $plan) { $plan = $guid }
            "so=" + $os.Caption
            "version=" + $os.Version
            "cpu=" + $cpus[0].Name.Trim()
            "nucleos=" + ($cpus | Measure-Object -Property NumberOfCores -Sum).Sum
            "hilos=" + ($cpus | Measure-Object -Property NumberOfLogicalProcessors -Sum).Sum
            "frecuencia=" + $cpus[0].MaxClockSpeed + " MHz (MaxClockSpeed de Win32_Processor)"
            "memoria=" + [math]::Round($cs.TotalPhysicalMemory / 1GB, 1) + " GiB"
            "plan=" + $plan
            "carga=" + $cpus[0].LoadPercentage + " % (LoadPercentage de Win32_Processor)"
         ' 2> /dev/null | tr -d '\r' || true)"
      fi
      so="$(dato_informe "$informe" so "$so")"
      version_so="$(dato_informe "$informe" version "$version_so")"
      cpu="$(dato_informe "$informe" cpu "$cpu")"
      nucleos="$(dato_informe "$informe" nucleos "$nucleos")"
      hilos="$(dato_informe "$informe" hilos "$hilos")"
      frecuencia="$(dato_informe "$informe" frecuencia "$frecuencia")"
      memoria="$(dato_informe "$informe" memoria "$memoria")"
      plan_energia="$(dato_informe "$informe" plan "desconocido")"
      carga="$(dato_informe "$informe" carga "$carga")"
   elif [ "$sistema" = "linux" ]; then
      if [ -r /etc/os-release ]; then
         so="$(awk -F= '$1 == "PRETTY_NAME" { gsub(/"/, "", $2); print $2 }' /etc/os-release)"
         so="${so:-desconocido}"
      fi
      version_so="$(uname -r)"
      # LC_ALL=C para que lscpu no traduzca los nombres de los campos.
      if command -v lscpu > /dev/null 2>&1; then
         cpu="$(LC_ALL=C lscpu | awk -F: '/^Model name/ { gsub(/^[ \t]+/, "", $2); print $2; exit }')"
         # Núcleos físicos: pares (núcleo, zócalo) distintos.
         nucleos="$(LC_ALL=C lscpu -p=core,socket | grep -v '^#' | sort -u | wc -l | tr -d ' ')"
         frecuencia="$(LC_ALL=C lscpu | awk -F: '/^CPU max MHz/ { gsub(/^[ \t]+/, "", $2); print $2 " MHz (CPU max MHz de lscpu)"; exit }')"
      elif [ -r /proc/cpuinfo ]; then
         cpu="$(awk -F: '/^model name/ { gsub(/^[ \t]+/, "", $2); print $2; exit }' /proc/cpuinfo)"
      fi
      cpu="${cpu:-desconocido}"
      nucleos="${nucleos:-desconocido}"
      frecuencia="${frecuencia:-desconocida}"
      hilos="$(getconf _NPROCESSORS_ONLN 2> /dev/null || echo desconocido)"
      if [ -r /proc/meminfo ]; then
         memoria="$(awk '/^MemTotal:/ { printf "%.1f GiB", $2 / 1048576 }' /proc/meminfo)"
      fi
      if [ -r /proc/loadavg ]; then
         carga="$(awk '{ print $1 " " $2 " " $3 " (promedios de 1, 5 y 15 min de /proc/loadavg)" }' /proc/loadavg)"
      fi
   fi
   compilador="$("$FC" --version | head -n 1 | tr -d '\r')"
   fecha="$(date '+%Y-%m-%d %H:%M:%S %z')"
}

# -----------------------------------------------------------------------------
# dato_informe <informe> <clave> <valor por defecto>
#   Escribe el valor de la línea "clave=valor" del informe de PowerShell, o
#   el valor por defecto si no está o está vacío.
# -----------------------------------------------------------------------------
dato_informe() {
   local texto
   texto="$(printf '%s\n' "$1" | awk -v clave="$2" 'index($0, "=") > 0 && substr($0, 1, index($0, "=") - 1) == clave { print substr($0, index($0, "=") + 1); exit }')"
   printf '%s\n' "${texto:-$3}"
}

# --- 1. Comprobación sin advertencias ----------------------------------------
echo "== Compilacion estricta (solo comprueba que no haya advertencias) =="
construir "$salida/estricto" "${banderas_estrictas[@]}"

# --- 2. Versiones que se miden -----------------------------------------------
echo
echo "== Compilacion de las versiones medidas =="
construir "$salida/O0" "${banderas_O0[@]}"
construir "$salida/O2" "${banderas_O2[@]}"

# --- 3. Entorno y mediciones -------------------------------------------------
# El entorno se registra antes de medir, para que la carga del procesador
# no incluya la propia medición.
echo
echo "== Entorno =="
registrar_entorno
echo "Sistema: $so, version $version_so"
echo "Procesador: $cpu ($nucleos nucleos, $hilos hilos)"
echo "Carga del procesador: $carga"

echo
echo "== Medicion con $repeticiones repeticiones por version =="
medir O0
medir O2

# --- 4. Resultados ------------------------------------------------------------
crudo_O0="$salida/fortran-salida-O0.txt"
crudo_O2="$salida/fortran-salida-O2.txt"
md="$salida/fortran-latencia.md"
csv="$salida/fortran-latencia.csv"

# Campos del resultado que deben coincidir entre las dos versiones.
campos_resultado=(beta_kg_s tiempo_s distancia_m velocidad_m_s simulaciones pasos_rk4)
iguales="si"
for campo in "${campos_resultado[@]}"; do
   if [ "$(valor "$crudo_O0" "$campo")" != "$(valor "$crudo_O2" "$campo")" ]; then
      iguales="no"
   fi
done

# Relación entre las latencias de -O0 y -O2 (cuántas veces más rápida es
# -O2), con el promedio y con la mediana.
relacion() {
   awk -v a="$(valor "$crudo_O0" "$1")" -v b="$(valor "$crudo_O2" "$1")" 'BEGIN { printf "%.2f", a / b }'
}
relacion_promedio="$(relacion latencia_promedio_ms)"
relacion_mediana="$(relacion latencia_mediana_ms)"

# fila_resultado <título> <clave>: fila con el valor de -O0 y el de -O2.
fila_resultado() {
   printf '| %s | %s | %s |\n' "$1" "$(valor "$crudo_O0" "$2")" "$(valor "$crudo_O2" "$2")"
}

# fila_latencia <versión>: estadísticas de una versión, en ms.
fila_latencia() {
   local crudo="$salida/fortran-salida-$1.txt"
   printf '| `-std=f2008 -%s` | %s | %s | %s | %s | %s |\n' "$1" \
      "$(valor "$crudo" latencia_promedio_ms)" "$(valor "$crudo" latencia_minima_ms)" \
      "$(valor "$crudo" latencia_mediana_ms)" "$(valor "$crudo" latencia_maxima_ms)" \
      "$(valor "$crudo" latencia_desviacion_ms)"
}

{
   echo "# Latencia de la búsqueda de beta en Fortran"
   echo
   echo "Archivo generado por \`investigacion/demos/fortran/medir.sh\`; no se edita"
   echo "a mano. Para repetir la medición:"
   echo
   echo '```bash'
   echo "bash investigacion/demos/fortran/medir.sh $repeticiones"
   echo '```'
   echo
   echo "## Entorno"
   echo
   echo "| Dato | Valor |"
   echo "|---|---|"
   printf '| %s | %s |\n' "Fecha" "$fecha"
   printf '| %s | %s |\n' "Sistema operativo" "$so, versión $version_so"
   printf '| %s | %s |\n' "uname (sin el nombre del equipo)" "$uname_texto"
   printf '| %s | %s |\n' "Procesador" "$cpu"
   printf '| %s | %s |\n' "Núcleos / hilos" "$nucleos / $hilos"
   printf '| %s | %s |\n' "Frecuencia informada" "$frecuencia"
   printf '| %s | %s |\n' "Memoria" "$memoria"
   printf '| %s | %s |\n' "Plan de energía" "$plan_energia"
   printf '| %s | %s |\n' "Carga del procesador antes de medir" "$carga"
   printf '| %s | %s |\n' "Compilador" "$compilador"
   printf '| %s | %s |\n' "Comprobación de advertencias" "\`${banderas_estrictas[*]}\`: ninguna"
   printf '| %s | %s |\n' "Versiones medidas" "\`${banderas_O0[*]}\` y \`${banderas_O2[*]}\` (sin \`-fcheck\`)"
   printf '| %s | %s |\n' "Caso" "${caso[0]} kg, ${caso[1]} kg, ${caso[2]} m"
   printf '| %s | %s |\n' "Repeticiones" "$repeticiones por versión, más 1 llamada de calentamiento sin medir"
   printf '| %s | %s |\n' "Orden" "primero \`-O0\` y después \`-O2\`, una tras otra"
   printf '| %s | %s |\n' "Reloj" "\`system_clock\` con enteros de 64 bits: $(valor "$crudo_O2" tasa_reloj_cuentas_s) cuentas/s (resolución $(valor "$crudo_O2" resolucion_reloj_ms) ms)"
   echo
   echo "## Resultados numéricos"
   echo
   echo "| Dato | -O0 | -O2 |"
   echo "|---|---:|---:|"
   fila_resultado "Éxito" exito
   fila_resultado "Beta (kg/s)" beta_kg_s
   fila_resultado "Tiempo de llegada (s)" tiempo_s
   fila_resultado "Distancia recorrida (m)" distancia_m
   fila_resultado "Velocidad de llegada (m/s)" velocidad_m_s
   fila_resultado "Velocidad de llegada (km/h)" velocidad_km_h
   fila_resultado "Diferencia con el objetivo (m/s)" diferencia_velocidad_m_s
   fila_resultado "Simulaciones por búsqueda" simulaciones
   fila_resultado "Pasos RK4 por búsqueda" pasos_rk4
   fila_resultado "Repeticiones con otro resultado" repeticiones_distintas
   echo
   echo "Resultados idénticos con -O0 y -O2: $iguales."
   echo
   echo "## Latencia de buscar_beta (ms)"
   echo
   echo "| Versión | Promedio | Mínimo | Mediana | Máximo | Desviación |"
   echo "|---|---:|---:|---:|---:|---:|"
   fila_latencia O0
   fila_latencia O2
   echo
   echo "Relación -O0 / -O2: $relacion_promedio con el promedio y $relacion_mediana con la mediana."
   echo
   echo "Se mide solo la llamada a \`buscar_beta\`; la desviación es la muestral"
   echo "(n − 1). Los tiempos de cada repetición están en \`fortran-latencia.csv\`"
   echo "y las salidas completas del demo en \`fortran-salida-O0.txt\` y"
   echo "\`fortran-salida-O2.txt\`."
} > "$md"

{
   echo "optimizacion,repeticion,ms"
   awk '/^[0-9]+,/ { print "O0," $0 }' "$crudo_O0"
   awk '/^[0-9]+,/ { print "O2," $0 }' "$crudo_O2"
} > "$csv"

# Solo ahora, con todo generado, se reemplazan los resultados anteriores.
mkdir -p "$resultados"
cp -- "$md" "$csv" "$crudo_O0" "$crudo_O2" "$resultados/"

echo
echo "== Latencia de buscar_beta (ms) =="
awk '/^\| (Versión|`)/' "$md"
echo "Relacion -O0 / -O2: $relacion_promedio (promedio), $relacion_mediana (mediana)"
echo
echo "Resultados en $resultados/:"
echo "  fortran-latencia.md, fortran-latencia.csv,"
echo "  fortran-salida-O0.txt, fortran-salida-O2.txt"

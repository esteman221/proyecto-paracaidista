#!/usr/bin/env bash
# =============================================================================
# Archivo : medir.sh
# Proyecto: Simulación de caída amortiguada (demo de la pregunta de
#           investigación en Free Pascal)
#
# Propósito:
#   Medir de forma reproducible la latencia de buscar_beta en Pascal para
#   la pregunta de investigación (investigacion/README.md): compila el demo,
#   comprueba que no haya advertencias con banderas estrictas, lo ejecuta sin
#   optimización (-O-) y con optimización (-O2) en el caso de estudio,
#   registra el entorno y guarda los resultados en investigacion/resultados/.
#
# Uso (desde cualquier directorio; funciona en Git Bash, MSYS2 y Linux):
#   bash investigacion/demos/pascal/medir.sh          # 30 repeticiones
#   bash investigacion/demos/pascal/medir.sh 100      # 100 repeticiones
#   REPETICIONES=100 bash investigacion/demos/pascal/medir.sh
#   FPC=/ruta/a/fpc bash investigacion/demos/pascal/medir.sh
#
# Nota: este archivo debe conservar finales de línea LF (ver
# investigacion/demos/pascal/.gitattributes).
# =============================================================================
set -euo pipefail

unset CDPATH

directorio_script="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" > /dev/null && pwd)"
raiz="$(cd -- "$directorio_script/../../.." > /dev/null && pwd)"

uso="Uso: bash investigacion/demos/pascal/medir.sh [repeticiones]"

FPC="${FPC:-fpc}"

if [ "$#" -gt 1 ]; then
   echo "Error: se acepta un solo argumento, las repeticiones." >&2
   echo "$uso" >&2
   exit 1
fi

maximo_repeticiones=1000000
repeticiones="${1:-${REPETICIONES:-30}}"
if ! [[ "$repeticiones" =~ ^[1-9][0-9]{0,6}$ ]] || ! [ "$repeticiones" -le "$maximo_repeticiones" ]; then
   echo "Error: las repeticiones deben ser un entero de 1 a $maximo_repeticiones (se recibio '$repeticiones')." >&2
   echo "$uso" >&2
   exit 1
fi

caso=(80 50 1500)

banderas_estrictas=(-vewn -Sew -Cr -Co -Ci -Ct)
banderas_O0=(-O-)
banderas_O2=(-O2)

case "$(uname -s)" in
   MINGW* | MSYS* | CYGWIN*) sistema="windows"; sufijo=".exe" ;;
   Linux*) sistema="linux"; sufijo="" ;;
   *) sistema="otro"; sufijo="" ;;
esac

if [ "$sistema" = "windows" ]; then
   banderas_estrictas=(-Px86_64 "${banderas_estrictas[@]}")
   banderas_O0=(-Px86_64 "${banderas_O0[@]}")
   banderas_O2=(-Px86_64 "${banderas_O2[@]}")
fi

if ! command -v "$FPC" > /dev/null 2>&1; then
   echo "Error: no se encontro el compilador '$FPC'. Instalelo o indique otro con FPC." >&2
   exit 1
fi

cd "$raiz"
fuentes="src/pascal"
demo="investigacion/demos/pascal"
salida="build/demo-pascal"
resultados="investigacion/resultados"

compilar_estricto() {
   local registro estado=0
   echo "$*"
   registro="$("$@" 2>&1)" || estado=$?
   if [ "$estado" -ne 0 ]; then
      printf '%s\n' "$registro"
      echo "Error: fallo la compilacion (codigo $estado)." >&2
      exit 1
   fi
   if printf '%s\n' "$registro" | grep -qE '(Warning:|Note:|Error:|Fatal:)'; then
      printf '%s\n' "$registro"
      echo "Error: el compilador escribio advertencias o notas; se exige compilar limpio." >&2
      exit 1
   fi
}

compilar_medicion() {
   local registro estado=0
   echo "$*"
   registro="$("$@" 2>&1)" || estado=$?
   if [ "$estado" -ne 0 ]; then
      printf '%s\n' "$registro"
      echo "Error: fallo la compilacion (codigo $estado)." >&2
      exit 1
   fi
}

construir() {
   local modo="$1"
   local carpeta="$2"
   shift 2
   rm -rf -- "$carpeta"
   mkdir -p "$carpeta"
   if [ "$modo" = "estricto" ]; then
      compilar_estricto "$FPC" "$@" -B -Fu"$fuentes" -Fu"$demo" -FU"$carpeta" \
         -o"$carpeta/demo_latencia$sufijo" "$demo/demo_latencia.pas"
   else
      compilar_medicion "$FPC" "$@" -B -Fu"$fuentes" -Fu"$demo" -FU"$carpeta" \
         -o"$carpeta/demo_latencia$sufijo" "$demo/demo_latencia.pas"
   fi
}

claves_usadas=(exito repeticiones_identicas repeticiones_distintas
   beta_kg_s tiempo_s distancia_m velocidad_m_s velocidad_km_h
   diferencia_velocidad_m_s simulaciones pasos_rk4
   tasa_reloj_cuentas_s resolucion_reloj_ms
   latencia_promedio_ms latencia_minima_ms latencia_mediana_ms
   latencia_maxima_ms latencia_desviacion_ms)

buscar_valor() {
   awk -v clave="$2" '
      !visto && index($0, "=") > 0 {
         k = substr($0, 1, index($0, "=") - 1)
         gsub(/[ \t]+$/, "", k)
         if (k == clave) {
            v = substr($0, index($0, "=") + 1)
            gsub(/^[ \t]+|[ \t]+$/, "", v)
            print v
            visto = 1
         }
      }' "$1"
}

valor() {
   local texto
   texto="$(buscar_valor "$1" "$2")"
   if [ -z "$texto" ]; then
      echo "Error: no se encontro '$2' en $1." >&2
      exit 1
   fi
   printf '%s\n' "$texto"
}

comprobar_claves() {
   local archivo="$1" clave faltan=() lineas_csv
   for clave in "${claves_usadas[@]}"; do
      if [ -z "$(buscar_valor "$archivo" "$clave")" ]; then
         faltan+=("$clave")
      fi
   done
   if [ "${#faltan[@]}" -gt 0 ]; then
      echo "Error: faltan claves en $archivo: ${faltan[*]}." >&2
      exit 1
   fi
   lineas_csv="$(awk '/^[0-9]+,/ { n++ } END { print n + 0 }' "$archivo")"
   if [ "$lineas_csv" -ne "$repeticiones" ]; then
      echo "Error: $archivo tiene $lineas_csv tiempos y se esperaban $repeticiones." >&2
      exit 1
   fi
}

medir() {
   local version="$1"
   local ejecutable="$salida/$version/demo_latencia$sufijo"
   local crudo="$salida/pascal-salida-$version.txt"
   local errores="$salida/errores-$version.txt"
   local estado=0 minimo resolucion
   echo "$ejecutable ${caso[*]} $repeticiones"
   "$ejecutable" "${caso[@]}" "$repeticiones" 2> "$errores" | tr -d '\r' > "$crudo" || estado=$?
   if [ "$estado" -ne 0 ] || [ -s "$errores" ]; then
      cat "$crudo"
      cat "$errores" >&2
      echo "Error: el demo $version termino con codigo $estado o escribio errores." >&2
      exit 1
   fi
   comprobar_claves "$crudo"
   if [ "$(valor "$crudo" exito)" != "si" ] || [ "$(valor "$crudo" repeticiones_identicas)" != "si" ]; then
      cat "$crudo"
      echo "Error: el demo $version no encontro beta o sus repeticiones no coinciden." >&2
      exit 1
   fi
   minimo="$(valor "$crudo" latencia_minima_ms)"
   resolucion="$(valor "$crudo" resolucion_reloj_ms)"
   if ! awk -v a="$minimo" -v r="$resolucion" 'BEGIN { exit !(a + 0 > r + 0) }'; then
      echo "Error: con $version, la latencia minima ($minimo ms) no supera la resolucion" \
           "del reloj ($resolucion ms); la medicion no es valida." >&2
      exit 1
   fi
}

dato_informe() {
   local texto
   texto="$(awk -v clave="$2" '!visto && index($0, "=") > 0 && substr($0, 1, index($0, "=") - 1) == clave { print substr($0, index($0, "=") + 1); visto = 1 }' <<< "$1")"
   printf '%s\n' "${texto:-$3}"
}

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
      if command -v powershell.exe > /dev/null 2>&1; then
         powershell="powershell.exe"
      elif [ -n "${SYSTEMROOT:-}" ] && command -v cygpath > /dev/null 2>&1; then
         candidato="$(cygpath -u "$SYSTEMROOT")/System32/WindowsPowerShell/v1.0/powershell.exe"
         if [ -x "$candidato" ]; then
            powershell="$candidato"
         fi
      fi
      if [ -n "$powershell" ]; then
         informe="$("$powershell" -NoProfile -NonInteractive -Command '
            [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
            $os = Get-CimInstance Win32_OperatingSystem
            $cpus = @(Get-CimInstance Win32_Processor)
            $carga = $cpus[0].LoadPercentage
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
            if ($null -ne $carga) {
               "carga=" + $carga + " % (LoadPercentage de Win32_Processor)"
            }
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
      local lscpu_texto="" lscpu_nucleos=""
      lscpu_texto="$(LC_ALL=C lscpu 2> /dev/null || true)"
      lscpu_nucleos="$(LC_ALL=C lscpu -p=core,socket 2> /dev/null || true)"
      if [ -r /etc/os-release ]; then
         so="$(awk -F= '$1 == "PRETTY_NAME" && !visto { gsub(/"/, "", $2); print $2; visto = 1 }' /etc/os-release)"
      fi
      version_so="$(uname -r)"
      cpu="$(awk -F: '/^Model name/ && !visto { gsub(/^[ \t]+/, "", $2); print $2; visto = 1 }' <<< "$lscpu_texto")"
      nucleos="$(awk -F, '!/^#/ && NF >= 2 { pares[$1 "," $2] = 1 }
                         END { n = 0; for (p in pares) n++; if (n > 0) print n }' <<< "$lscpu_nucleos")"
      frecuencia="$(awk -F: '/^CPU max MHz/ && !visto { gsub(/^[ \t]+/, "", $2); print $2 " MHz (CPU max MHz de lscpu)"; visto = 1 }' <<< "$lscpu_texto")"
      hilos="$(getconf _NPROCESSORS_ONLN 2> /dev/null || true)"
      if [ -r /proc/meminfo ]; then
         memoria="$(awk '/^MemTotal:/ { printf "%.1f GiB", $2 / 1048576 }' /proc/meminfo)"
      fi
      if [ -r /proc/loadavg ]; then
         carga="$(awk '{ print $1 " " $2 " " $3 " (promedios de 1, 5 y 15 min de /proc/loadavg)" }' /proc/loadavg)"
      fi
      so="${so:-desconocido}"
      cpu="${cpu:-desconocido}"
      nucleos="${nucleos:-desconocido}"
      frecuencia="${frecuencia:-desconocida}"
      hilos="${hilos:-desconocido}"
      memoria="${memoria:-desconocida}"
      carga="${carga:-desconocida}"
   fi
   compilador="Free Pascal $("$FPC" -iV 2> /dev/null | tr -d '\r' || echo desconocido)"
   fecha="$(date '+%Y-%m-%d %H:%M:%S %z')"
}

# --- 1. Comprobación sin advertencias ----------------------------------------
echo "== Compilacion estricta (solo comprueba que no haya advertencias) =="
construir estricto "$salida/estricto" "${banderas_estrictas[@]}"

echo
echo "== Prueba de humo de la version estricta (1 repeticion) =="
humo="$salida/humo-estricto.txt"
humo_errores="$salida/humo-estricto-errores.txt"
estado_humo=0
echo "$salida/estricto/demo_latencia$sufijo ${caso[*]} 1"
"$salida/estricto/demo_latencia$sufijo" "${caso[@]}" 1 > "$humo" 2> "$humo_errores" || estado_humo=$?
if [ "$estado_humo" -ne 0 ] || [ -s "$humo_errores" ]; then
   tr -d '\r' < "$humo"
   tr -d '\r' < "$humo_errores" >&2
   echo "Error: la version estricta termino con codigo $estado_humo o escribio errores." >&2
   exit 1
fi
echo "Sin errores."

# --- 2. Versiones que se miden -----------------------------------------------
echo
echo "== Compilacion de las versiones medidas =="
construir medicion "$salida/O0" "${banderas_O0[@]}"
construir medicion "$salida/O2" "${banderas_O2[@]}"

# --- 3. Entorno y mediciones -------------------------------------------------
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
crudo_O0="$salida/pascal-salida-O0.txt"
crudo_O2="$salida/pascal-salida-O2.txt"
md="$salida/pascal-latencia.md"
csv="$salida/pascal-latencia.csv"

campos_resultado=(beta_kg_s tiempo_s distancia_m velocidad_m_s simulaciones pasos_rk4)
iguales="si"
for campo in "${campos_resultado[@]}"; do
   if [ "$(valor "$crudo_O0" "$campo")" != "$(valor "$crudo_O2" "$campo")" ]; then
      iguales="no"
   fi
done

relacion() {
   awk -v a="$(valor "$crudo_O0" "$1")" -v b="$(valor "$crudo_O2" "$1")" 'BEGIN { printf "%.2f", a / b }'
}
relacion_promedio="$(relacion latencia_promedio_ms)"
relacion_mediana="$(relacion latencia_mediana_ms)"

fila_resultado() {
   printf '| %s | %s | %s |\n' "$1" "$(valor "$crudo_O0" "$2")" "$(valor "$crudo_O2" "$2")"
}

fila_latencia() {
   local etiqueta="$1"
   local version="$2"
   local crudo="$salida/pascal-salida-$version.txt"
   printf '| `%s` | %s | %s | %s | %s | %s |\n' "$etiqueta" \
      "$(valor "$crudo" latencia_promedio_ms)" "$(valor "$crudo" latencia_minima_ms)" \
      "$(valor "$crudo" latencia_mediana_ms)" "$(valor "$crudo" latencia_maxima_ms)" \
      "$(valor "$crudo" latencia_desviacion_ms)"
}

{
   echo "# Latencia de la búsqueda de beta en Pascal"
   echo
   echo "Archivo generado por \`investigacion/demos/pascal/medir.sh\`; no se edita"
   echo "a mano. Para repetir la medición:"
   echo
   echo '```bash'
   echo "bash investigacion/demos/pascal/medir.sh $repeticiones"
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
   printf '| %s | %s |\n' "Versiones medidas" "\`${banderas_O0[*]}\` y \`${banderas_O2[*]}\` (sin comprobaciones en ejecución)"
   printf '| %s | %s |\n' "Caso" "${caso[0]} kg, ${caso[1]} kg, ${caso[2]} m"
   printf '| %s | %s |\n' "Repeticiones" "$repeticiones por versión, más 1 llamada de calentamiento sin medir"
   printf '| %s | %s |\n' "Orden" "primero \`-O-\` y después \`-O2\`, una tras otra"
   printf '| %s | %s |\n' "Reloj" "alta resolución (64 bits): $(valor "$crudo_O2" tasa_reloj_cuentas_s) cuentas/s (resolución $(valor "$crudo_O2" resolucion_reloj_ms) ms)"
   echo
   echo "## Resultados numéricos"
   echo
   echo "| Dato | -O- | -O2 |"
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
   echo "Resultados idénticos con -O- y -O2: $iguales."
   echo
   echo "## Latencia de buscar_beta (ms)"
   echo
   echo "| Versión | Promedio | Mínimo | Mediana | Máximo | Desviación |"
   echo "|---|---:|---:|---:|---:|---:|"
   fila_latencia "${banderas_O0[*]}" O0
   fila_latencia "${banderas_O2[*]}" O2
   echo
   echo "Relación -O- / -O2: $relacion_promedio con el promedio y $relacion_mediana con la mediana."
   echo
   echo "Se mide solo la llamada a \`buscar_beta\`; la desviación es la muestral"
   echo "(n − 1). Los tiempos de cada repetición están en \`pascal-latencia.csv\`"
   echo "y las salidas completas del demo en \`pascal-salida-O0.txt\` y"
   echo "\`pascal-salida-O2.txt\`."
} > "$md"

{
   echo "optimizacion,repeticion,ms"
   awk '/^[0-9]+,/ { print "O0," $0 }' "$crudo_O0"
   awk '/^[0-9]+,/ { print "O2," $0 }' "$crudo_O2"
} > "$csv"

mkdir -p "$resultados"
cp -- "$md" "$csv" "$crudo_O0" "$crudo_O2" "$resultados/"

echo
echo "== Latencia de buscar_beta (ms) =="
awk '/^\| (Versión|`)/' "$md"
echo "Relacion -O- / -O2: $relacion_promedio (promedio), $relacion_mediana (mediana)"
echo
echo "Resultados en $resultados/:"
echo "  pascal-latencia.md, pascal-latencia.csv,"
echo "  pascal-salida-O0.txt, pascal-salida-O2.txt"

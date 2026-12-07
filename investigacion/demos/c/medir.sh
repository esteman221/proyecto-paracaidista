#!/usr/bin/env bash
# =============================================================================
# Archivo : medir.sh
# Proyecto: Simulación de caída amortiguada (demo de la pregunta de
#           investigación en C11)
#
# Propósito:
#   Medir de forma reproducible la latencia de buscar_beta en C para la
#   pregunta de investigación (investigacion/README.md): compila el demo,
#   lo ejecuta sin optimización (-O0) y con optimización (-O2) en el caso de
#   estudio, registra el entorno y guarda los resultados en
#   investigacion/resultados/.
#
# Uso (desde cualquier directorio; funciona en Git Bash, MSYS2 y Linux):
#   bash investigacion/demos/c/medir.sh          # 30 repeticiones
#   bash investigacion/demos/c/medir.sh 100      # 100 repeticiones
#   REPETICIONES=100 bash investigacion/demos/c/medir.sh
#   CC=clang bash investigacion/demos/c/medir.sh
# =============================================================================
set -euo pipefail

unset CDPATH

directorio_script="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" > /dev/null && pwd)"
raiz="$(cd -- "$directorio_script/../../.." > /dev/null && pwd)"

uso="Uso: bash investigacion/demos/c/medir.sh [repeticiones]"
CC="${CC:-gcc}"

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

banderas_estrictas=(-std=c11 -Wall -Wextra -Wpedantic -Wshadow -Wconversion -Wfloat-equal -Wstrict-prototypes -Wmissing-prototypes)
banderas_O0=(-std=c11 -O0)
banderas_O2=(-std=c11 -O2)

case "$(uname -s)" in
   MINGW* | MSYS* | CYGWIN*) sistema="windows"; sufijo=".exe" ;;
   Linux*) sistema="linux"; sufijo="" ;;
   *) sistema="otro"; sufijo="" ;;
esac

enlace=()
if [ "$sistema" = "windows" ]; then
   enlace=(-static)
fi

if ! command -v "$CC" > /dev/null 2>&1; then
   echo "Error: no se encontro el compilador '$CC'. Instalelo o indique otro con CC." >&2
   exit 1
fi

cd "$raiz"
trabajo="build/demo-c"
resultados="investigacion/resultados"
mkdir -p "$trabajo/estricto" "$trabajo/O0" "$trabajo/O2" "$resultados"

modulos_src=(tipos modelo simulacion busqueda validacion entrada_salida)

compilar_version() {
   local carpeta="$1"
   shift
   local banderas=("$@")
   local objs=()
   local m

   for m in "${modulos_src[@]}"; do
      "$CC" "${banderas[@]}" -c "src/c/$m.c" -o "$carpeta/$m.o"
      objs+=("$carpeta/$m.o")
   done
   "$CC" "${banderas[@]}" -c "investigacion/demos/c/estadisticas.c" -o "$carpeta/estadisticas.o"
   objs+=("$carpeta/estadisticas.o")
   "$CC" "${banderas[@]}" -Isrc/c -c "investigacion/demos/c/demo_latencia.c" -o "$carpeta/demo_latencia.o"
   objs+=("$carpeta/demo_latencia.o")

   "$CC" "${banderas[@]}" "${enlace[@]}" "${objs[@]}" -lm -o "$carpeta/demo_latencia$sufijo"
}

echo "Comprobando compilacion estricta..."
aviso_compilador="$(compilar_version "$trabajo/estricto" "${banderas_estrictas[@]}" 2>&1)"
if [ -n "$aviso_compilador" ]; then
   echo "$aviso_compilador" >&2
   echo "Error: la compilacion estricta produjo advertencias." >&2
   exit 1
fi

echo "Ejecutando prueba de humo (1 repeticion)..."
"$trabajo/estricto/demo_latencia$sufijo" "${caso[@]}" 1 > "$trabajo/humo.txt" 2> "$trabajo/humo.err"
if [ -s "$trabajo/humo.err" ]; then
   cat "$trabajo/humo.err" >&2
   exit 1
fi

echo "Compilando -O0 y -O2..."
compilar_version "$trabajo/O0" "${banderas_O0[@]}"
compilar_version "$trabajo/O2" "${banderas_O2[@]}"

echo "Midiendo -O0 ($repeticiones repeticiones)..."
"$trabajo/O0/demo_latencia$sufijo" "${caso[@]}" "$repeticiones" > "$trabajo/c-salida-O0.txt" 2> "$trabajo/O0.err"
if [ -s "$trabajo/O0.err" ]; then
   cat "$trabajo/O0.err" >&2
   exit 1
fi

echo "Midiendo -O2 ($repeticiones repeticiones)..."
"$trabajo/O2/demo_latencia$sufijo" "${caso[@]}" "$repeticiones" > "$trabajo/c-salida-O2.txt" 2> "$trabajo/O2.err"
if [ -s "$trabajo/O2.err" ]; then
   cat "$trabajo/O2.err" >&2
   exit 1
fi

extraer_clave() {
   local archivo="$1"
   local clave="$2"
   awk -F' = ' -v k="$clave" '$1 ~ "^"k"[[:space:]]*$" { gsub(/^[[:space:]]+|[[:space:]]+$/, "", $2); print $2; exit }' "$archivo"
}

extraer_csv() {
   local archivo="$1"
   local opt="$2"
   awk -v opt="$opt" '/^repeticion,ms$/ { en_csv=1; next } en_csv && /^[0-9]+,/ { print opt","$0 }' "$archivo"
}

{
   echo "optimizacion,repeticion,ms"
   extraer_csv "$trabajo/c-salida-O0.txt" "O0"
   extraer_csv "$trabajo/c-salida-O2.txt" "O2"
} > "$trabajo/c-latencia.csv"

fecha="$(date '+%Y-%m-%d %H:%M:%S %z')"
compilador_ver="$("$CC" --version | head -n 1)"
so_uname="$(uname -srm)"

o0_prom="$(extraer_clave "$trabajo/c-salida-O0.txt" "latencia_promedio_ms")"
o0_min="$(extraer_clave "$trabajo/c-salida-O0.txt" "latencia_minima_ms")"
o0_med="$(extraer_clave "$trabajo/c-salida-O0.txt" "latencia_mediana_ms")"
o0_max="$(extraer_clave "$trabajo/c-salida-O0.txt" "latencia_maxima_ms")"
o0_desv="$(extraer_clave "$trabajo/c-salida-O0.txt" "latencia_desviacion_ms")"

o2_prom="$(extraer_clave "$trabajo/c-salida-O2.txt" "latencia_promedio_ms")"
o2_min="$(extraer_clave "$trabajo/c-salida-O2.txt" "latencia_minima_ms")"
o2_med="$(extraer_clave "$trabajo/c-salida-O2.txt" "latencia_mediana_ms")"
o2_max="$(extraer_clave "$trabajo/c-salida-O2.txt" "latencia_maxima_ms")"
o2_desv="$(extraer_clave "$trabajo/c-salida-O2.txt" "latencia_desviacion_ms")"

cat > "$trabajo/c-latencia.md" << EOF
# Latencia de la búsqueda de beta en C

Archivo generado por \`investigacion/demos/c/medir.sh\`; no se edita
a mano. Para repetir la medición:

\`\`\`bash
bash investigacion/demos/c/medir.sh $repeticiones
\`\`\`

## Entorno

| Dato | Valor |
|---|---|
| Fecha | $fecha |
| uname (sin el nombre del equipo) | $so_uname |
| Compilador | $compilador_ver |
| Comprobación de advertencias | \`-std=c11 -Wall -Wextra -Wpedantic -Wshadow -Wconversion -Wfloat-equal -Wstrict-prototypes -Wmissing-prototypes\`: ninguna |
| Versiones medidas | \`-std=c11 -O0\` y \`-std=c11 -O2\` |
| Caso | 80 kg, 50 kg, 1500 m |
| Repeticiones | $repeticiones por versión, más 1 llamada de calentamiento sin medir |
| Orden | primero \`-O0\` y después \`-O2\`, una tras otra |
| Reloj | $(extraer_clave "$trabajo/c-salida-O0.txt" "tasa_reloj_cuentas_s") cuentas/s (resolución $(extraer_clave "$trabajo/c-salida-O0.txt" "resolucion_reloj_ms") ms) |

## Resultados numéricos

| Dato | -O0 | -O2 |
|---|---:|---:|
| Éxito | $(extraer_clave "$trabajo/c-salida-O0.txt" "exito") | $(extraer_clave "$trabajo/c-salida-O2.txt" "exito") |
| Beta (kg/s) | $(extraer_clave "$trabajo/c-salida-O0.txt" "beta_kg_s") | $(extraer_clave "$trabajo/c-salida-O2.txt" "beta_kg_s") |
| Tiempo de llegada (s) | $(extraer_clave "$trabajo/c-salida-O0.txt" "tiempo_s") | $(extraer_clave "$trabajo/c-salida-O2.txt" "tiempo_s") |
| Distancia recorrida (m) | $(extraer_clave "$trabajo/c-salida-O0.txt" "distancia_m") | $(extraer_clave "$trabajo/c-salida-O2.txt" "distancia_m") |
| Velocidad de llegada (m/s) | $(extraer_clave "$trabajo/c-salida-O0.txt" "velocidad_m_s") | $(extraer_clave "$trabajo/c-salida-O2.txt" "velocidad_m_s") |
| Velocidad de llegada (km/h) | $(extraer_clave "$trabajo/c-salida-O0.txt" "velocidad_km_h") | $(extraer_clave "$trabajo/c-salida-O2.txt" "velocidad_km_h") |
| Diferencia con el objetivo (m/s) | $(extraer_clave "$trabajo/c-salida-O0.txt" "diferencia_velocidad_m_s") | $(extraer_clave "$trabajo/c-salida-O2.txt" "diferencia_velocidad_m_s") |
| Simulaciones por búsqueda | $(extraer_clave "$trabajo/c-salida-O0.txt" "simulaciones") | $(extraer_clave "$trabajo/c-salida-O2.txt" "simulaciones") |
| Pasos RK4 por búsqueda | $(extraer_clave "$trabajo/c-salida-O0.txt" "pasos_rk4") | $(extraer_clave "$trabajo/c-salida-O2.txt" "pasos_rk4") |
| Repeticiones con otro resultado | $(extraer_clave "$trabajo/c-salida-O0.txt" "repeticiones_distintas") | $(extraer_clave "$trabajo/c-salida-O2.txt" "repeticiones_distintas") |

## Latencia de buscar_beta (ms)

| Versión | Promedio | Mínimo | Mediana | Máximo | Desviación |
|---|---:|---:|---:|---:|---:|
| \`-std=c11 -O0\` | $o0_prom | $o0_min | $o0_med | $o0_max | $o0_desv |
| \`-std=c11 -O2\` | $o2_prom | $o2_min | $o2_med | $o2_max | $o2_desv |

Se mide solo la llamada a \`buscar_beta\`; la desviación es la muestral
(n − 1). Los tiempos de cada repetición están en \`c-latencia.csv\` y las
salidas completas del demo en \`c-salida-O0.txt\` y \`c-salida-O2.txt\`.
EOF

cp "$trabajo/c-latencia.md" "$resultados/c-latencia.md"
cp "$trabajo/c-latencia.csv" "$resultados/c-latencia.csv"
cp "$trabajo/c-salida-O0.txt" "$resultados/c-salida-O0.txt"
cp "$trabajo/c-salida-O2.txt" "$resultados/c-salida-O2.txt"

echo "Resultados guardados en $resultados/"

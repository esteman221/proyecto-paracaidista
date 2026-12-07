#!/usr/bin/env bash
# =============================================================================
# Archivo : prueba_programa.sh
# Proyecto: Simulacion de caida amortiguada (pruebas de la implementacion en
#           C11)
#
# Proposito:
#   Prueba de integracion del ejecutable completo (src/c/main.c y todos sus
#   modulos). Le entrega los datos por una tuberia, como en el README
#   (printf ... | paracaidista), y comprueba por separado la salida estandar,
#   la salida de errores y el codigo de salida:
#     - caso de estudio y masa del equipo 0: sin errores, y beta y la
#       velocidad en km/h comparadas numericamente con valores calculados
#       aqui a partir de los datos del problema;
#     - texto no numerico, masa negativa, altura 0.1 m y fin de archivo
#       prematuro: el mensaje exacto "Error: <motivo>" en la salida de
#       errores y ningun resultado;
#     - entrada con BOM de UTF-8, con finales CRLF y sin salto de linea
#       final: se aceptan.
#
# Relacion con el diseno:
#   - docs/disenno-algoritmo.md seccion 6 y diagrama 01-main.svg: lectura,
#     validacion, busqueda y resultados o causa del error, sin reintentos.
#
# Uso:
#   bash pruebas/c/prueba_programa.sh <ruta del ejecutable>
#   Lo llama ejecutar_pruebas.sh con build/c/paracaidista(.exe).
#
# Salida:
#   Una linea "OK  ..." o "FALLA ..." por verificacion, como los programas
#   de prueba en C. Termina con codigo 1 si alguna falla y con 2 si no
#   recibe un ejecutable valido.
#
# Nota: este archivo debe conservar finales de linea LF (ver
# pruebas/c/.gitattributes).
# =============================================================================
set -euo pipefail

unset CDPATH

if [ "$#" -ne 1 ]; then
   echo "Uso: bash prueba_programa.sh <ruta del ejecutable>" >&2
   exit 2
fi
ejecutable="$1"
if [ ! -f "$ejecutable" ]; then
   echo "Error: no existe el ejecutable '$ejecutable'." >&2
   exit 2
fi

temporal="$(mktemp -d)"
trap 'rm -rf -- "$temporal"' EXIT

error_lectura="Error: Lectura incorrecta; se requieren valores numericos"
error_signos="Error: Persona y altura deben ser positivas; equipo no negativo"
error_inalcanzable="Error: Velocidad objetivo inalcanzable"

persona=80
equipo=50
altura=1500

gravedad=9.81
objetivo_kmh=8
factor_kmh=3.6
tolerancia_velocidad=1e-6
redondeo_impresion=5e-7

ancho_nombre=62

fallos=0

ejecutar() {
   local estados
   set +e
   printf '%b' "$1" | "$ejecutable" > "$temporal/salida.txt" 2> "$temporal/errores.txt"
   estados=("${PIPESTATUS[@]}")
   set -e
   codigo="${estados[1]}"
   salida="$(tr -d '\r' < "$temporal/salida.txt")"
   errores="$(tr -d '\r' < "$temporal/errores.txt")"
}

informar() {
   local nombre="$1" aprobada="$2" detalle="$3" detalle_ok="${4:-}" relleno
   if [ "$aprobada" -eq 0 ]; then
      if [ -n "$detalle_ok" ]; then
         relleno=$((ancho_nombre - ${#nombre}))
         if [ "$relleno" -lt 1 ]; then relleno=1; fi
         printf 'OK  %s%*s%s\n' "$nombre" "$relleno" '' "$detalle_ok"
      else
         echo "OK  $nombre"
      fi
   else
      echo "FALLA $nombre"
      printf '%s\n' "$detalle" | sed 's/^/      /'
      fallos=$((fallos + 1))
   fi
}

verificar_codigo() {
   local aprobada=1
   if [ "$codigo" -eq 0 ]; then aprobada=0; fi
   informar "programa, $1: codigo de salida 0" "$aprobada" "codigo obtenido: $codigo"
}

verificar_error() {
   local aprobada=1
   if [ "$errores" = "$2" ]; then aprobada=0; fi
   informar "programa, $1: mensaje de error" "$aprobada" \
      "$(printf 'obtenido: "%s"\nesperado: "%s"' "$errores" "$2")"
   aprobada=1
   if ! grep -q '^Resultados$' <<< "$salida"; then aprobada=0; fi
   informar "programa, $1: sin resultados" "$aprobada" "$(printf 'salida estandar:\n%s' "$salida")"
}

valor_resultado() {
   awk -v etiqueta="$1" -v unidad="$2" '
      index($0, etiqueta) == 1 && $NF == unidad { valor = $(NF - 1); n++ }
      END { if (n == 1) print valor }' <<< "$salida"
}

verificar_cercano() {
   local nombre="$1" obtenido="$2" esperado="$3" tolerancia="$4"
   local aprobada diferencia tolerancia_texto
   read -r aprobada diferencia tolerancia_texto < <(awk -v x="$obtenido" -v e="$esperado" -v t="$tolerancia" '
      BEGIN {
         if (x !~ /^[-+]?([0-9]+[.]?[0-9]*|[.][0-9]+)([eE][-+]?[0-9]+)?$/) {
            printf "1 - %.3E\n", t
         } else {
            d = x - e
            if (d < 0) d = -d
            printf "%d %.3E %.3E\n", (d <= t) ? 0 : 1, d, t
         }
      }')
   informar "$nombre" "$aprobada" \
      "$(printf 'obtenido   : "%s"\nesperado   : %s\n|dif|      : %s\ntolerancia : %s\nsalida estandar:\n%s' \
         "$obtenido" "$esperado" "$diferencia" "$tolerancia_texto" "$salida")" \
      "|dif| = $diferencia  tol = $tolerancia_texto"
}

referencia_beta() {
   awk -v persona="$1" -v equipo="$2" -v g="$gravedad" -v vk="$objetivo_kmh" -v f="$factor_kmh" \
       -v tol="$tolerancia_velocidad" -v r="$redondeo_impresion" '
      BEGIN {
         objetivo = vk / f
         beta = (persona + equipo) * g / objetivo
         printf "%.17g %.17g\n", beta, beta * tol / (objetivo - tol) + r
      }'
}

referencia_kmh() {
   awk -v vk="$objetivo_kmh" -v f="$factor_kmh" -v tol="$tolerancia_velocidad" -v r="$redondeo_impresion" '
      BEGIN { printf "%.17g %.17g\n", vk, tol * f + r }'
}

verificar_exito() {
   local caso="$1" aprobada=1 beta_ref cota_beta kmh_ref cota_kmh
   if [ -z "$errores" ]; then aprobada=0; fi
   informar "programa, $caso: salida de errores vacia" "$aprobada" \
      "$(printf 'salida de errores:\n%s' "$errores")"
   read -r beta_ref cota_beta < <(referencia_beta "$2" "$3")
   verificar_cercano "programa, $caso: beta = m g / objetivo" \
      "$(valor_resultado 'Coeficiente de resistencia beta:' 'kg/s')" "$beta_ref" "$cota_beta"
   read -r kmh_ref cota_kmh < <(referencia_kmh)
   verificar_cercano "programa, $caso: velocidad = 8 km/h" \
      "$(valor_resultado 'Velocidad de impacto:' 'km/h')" "$kmh_ref" "$cota_kmh"
}

# --- Ejecuciones exitosas -----------------------------------------------------
ejecutar "$persona\n$equipo\n$altura\n"
verificar_codigo "caso de estudio"
verificar_exito "caso de estudio" "$persona" "$equipo"

ejecutar "$persona\n0\n$altura\n"
verificar_codigo "masa del equipo 0"
verificar_exito "masa del equipo 0" "$persona" 0

ejecutar "\xef\xbb\xbf$persona\n$equipo\n$altura\n"
verificar_codigo "entrada con BOM"
verificar_exito "entrada con BOM" "$persona" "$equipo"

ejecutar "$persona\r\n$equipo\r\n$altura\r\n"
verificar_codigo "finales CRLF"
verificar_exito "finales CRLF" "$persona" "$equipo"

ejecutar "$persona\n$equipo\n$altura"
verificar_codigo "sin salto de linea final"
verificar_exito "sin salto de linea final" "$persona" "$equipo"

# --- Errores ------------------------------------------------------------------
ejecutar "abc\n$equipo\n$altura\n"
verificar_codigo "texto abc"
verificar_error "texto abc" "$error_lectura"

ejecutar "-$persona\n$equipo\n$altura\n"
verificar_codigo "masa de la persona negativa"
verificar_error "masa de la persona negativa" "$error_signos"

ejecutar "$persona\n$equipo\n0.1\n"
verificar_codigo "altura 0.1 m"
verificar_error "altura 0.1 m" "$error_inalcanzable"

ejecutar "$persona\n$equipo\n"
verificar_codigo "fin de archivo prematuro"
verificar_error "fin de archivo prematuro" "$error_lectura"

if [ "$fallos" -gt 0 ]; then
   exit 1
fi
exit 0

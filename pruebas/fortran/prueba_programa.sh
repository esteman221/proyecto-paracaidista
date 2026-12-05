#!/usr/bin/env bash
# =============================================================================
# Archivo : prueba_programa.sh
# Proyecto: Simulación de caída amortiguada (pruebas de la implementación en
#           Fortran 2008)
#
# Propósito:
#   Prueba de integración del ejecutable completo (src/fortran/main.f90 y
#   todos sus módulos). Le entrega los datos por una tubería, como en el
#   README (printf ... | paracaidista), y comprueba por separado la salida
#   estándar, la salida de errores y el código de salida:
#     - caso de estudio y masa del equipo 0: sin errores, y beta y la
#       velocidad en km/h comparadas numéricamente con valores calculados
#       aquí a partir de los datos del problema;
#     - texto no numérico, masa negativa, altura 0.1 m y fin de archivo
#       prematuro: el mensaje exacto "Error: <motivo>" en la salida de
#       errores y ningún resultado;
#     - entrada con BOM de UTF-8, con finales CRLF y sin salto de línea
#       final: se aceptan.
#
# Relación con el diseño:
#   - docs/disenno-algoritmo.md §6 y diagrama 01-main.svg: lectura,
#     validación, búsqueda y resultados o causa del error, sin reintentos.
#   - README, "Compilación y uso (Fortran)": los errores van a la salida
#     de errores como "Error: <motivo>" y el código de salida es 0 también
#     cuando hay un error.
#
# Uso:
#   bash pruebas/fortran/prueba_programa.sh <ruta del ejecutable>
#   Lo llama ejecutar_pruebas.sh con build/fortran/paracaidista(.exe).
#
# Salida:
#   Una línea "OK  ..." o "FALLA ..." por verificación, como los programas
#   de prueba en Fortran. Termina con código 1 si alguna falla y con 2 si
#   no recibe un ejecutable válido.
#
# Nota: este archivo debe conservar finales de línea LF (ver
# pruebas/fortran/.gitattributes).
# =============================================================================
set -euo pipefail

# Igual que en compilar.sh: CDPATH podría alterar las rutas relativas.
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

# Carpeta temporal para las salidas de cada ejecución; se borra al salir.
temporal="$(mktemp -d)"
trap 'rm -rf -- "$temporal"' EXIT

# Mensajes de error del programa (README, sección "Errores").
error_lectura="Error: Lectura incorrecta; se requieren valores numericos"
error_signos="Error: Persona y altura deben ser positivas; equipo no negativo"
error_inalcanzable="Error: Velocidad objetivo inalcanzable"

# Datos del caso de estudio, en kg y m.
persona=80
equipo=50
altura=1500

# Datos del problema, escritos aquí a partir del enunciado y de los
# documentos, y no tomados del programa: g = 9.81 m/s² (modelo-matematico.md
# §3), objetivo de 8 km/h con 1 m/s = 3.6 km/h (§7) y tolerancia de la
# velocidad de impacto de 1e-6 m/s (disenno-algoritmo.md §10.2). Beta no se
# escribe: se deduce de ellos (modelo-matematico.md §8).
gravedad=9.81
objetivo_kmh=8
factor_kmh=3.6
tolerancia_velocidad=1e-6
# Los resultados se muestran con seis decimales, así que el valor impreso
# difiere del calculado en hasta 5e-7 por el redondeo de la impresión.
redondeo_impresion=5e-7

# Columna aproximada de la diferencia y la tolerancia en las líneas "OK",
# la misma de aserciones.f90.
ancho_nombre=62

fallos=0

# -----------------------------------------------------------------------------
# ejecutar <datos>
#   Ejecuta el programa con los datos en la entrada estándar (por una
#   tubería) y deja en "salida", "errores" y "codigo" la salida estándar, la
#   salida de errores (sin retornos de carro: gfortran en Windows escribe
#   CRLF) y el código de salida del programa. Los datos pasan por
#   printf '%b', que interpreta \n, \r y \xHH.
#   El código se toma de PIPESTATUS para no confundirlo con el de printf.
# -----------------------------------------------------------------------------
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

# -----------------------------------------------------------------------------
# informar <nombre> <aprobada: 0 o 1> <detalle> [detalle de la línea OK]
#   Escribe "OK  <nombre>" o "FALLA <nombre>" seguido del detalle sangrado.
#   Si se da un detalle para la línea OK, se escribe en la misma línea,
#   alineado como en aserciones.f90.
# -----------------------------------------------------------------------------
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

# verificar_codigo <caso>: el programa termina siempre con código 0.
verificar_codigo() {
   local aprobada=1
   if [ "$codigo" -eq 0 ]; then aprobada=0; fi
   informar "programa, $1: codigo de salida 0" "$aprobada" "codigo obtenido: $codigo"
}

# verificar_error <caso> <mensaje>: la salida de errores es exactamente el
# mensaje y no se muestran resultados.
verificar_error() {
   local aprobada=1
   if [ "$errores" = "$2" ]; then aprobada=0; fi
   informar "programa, $1: mensaje de error" "$aprobada" \
      "$(printf 'obtenido: "%s"\nesperado: "%s"' "$errores" "$2")"
   aprobada=1
   if ! grep -q '^Resultados$' <<< "$salida"; then aprobada=0; fi
   informar "programa, $1: sin resultados" "$aprobada" "$(printf 'salida estandar:\n%s' "$salida")"
}

# -----------------------------------------------------------------------------
# valor_resultado <etiqueta> <unidad>
#   Escribe el número de la única línea de la salida estándar que empieza con
#   la etiqueta y termina con la unidad ("etiqueta   valor unidad", como la
#   escribe mostrar_resultados). No escribe nada si no hay exactamente una.
# -----------------------------------------------------------------------------
valor_resultado() {
   awk -v etiqueta="$1" -v unidad="$2" '
      index($0, etiqueta) == 1 && $NF == unidad { valor = $(NF - 1); n++ }
      END { if (n == 1) print valor }' <<< "$salida"
}

# -----------------------------------------------------------------------------
# verificar_cercano <nombre> <obtenido> <esperado> <tolerancia>
#   Comprueba con awk que |obtenido - esperado| <= tolerancia, como
#   verificar_cercano de aserciones.f90. Un obtenido vacío o que no sea un
#   número decimal falla.
# -----------------------------------------------------------------------------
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

# -----------------------------------------------------------------------------
# referencia_beta <masa de la persona> <masa del equipo>
#   Escribe la beta de referencia, m g / objetivo, y la tolerancia de la beta
#   impresa. Con 1500 m la llegada ocurre a la velocidad límite
#   (beta T / m ≈ 3000), así que beta = m g / v y
#   |beta - m g / objetivo| <= beta_ref tol / (objetivo - tol), la misma cota
#   de prueba_busqueda.f90; se suma el redondeo de la impresión.
# -----------------------------------------------------------------------------
referencia_beta() {
   awk -v persona="$1" -v equipo="$2" -v g="$gravedad" -v vk="$objetivo_kmh" -v f="$factor_kmh" \
       -v tol="$tolerancia_velocidad" -v r="$redondeo_impresion" '
      BEGIN {
         objetivo = vk / f
         beta = (persona + equipo) * g / objetivo
         printf "%.17g %.17g\n", beta, beta * tol / (objetivo - tol) + r
      }'
}

# -----------------------------------------------------------------------------
# referencia_kmh
#   Escribe la velocidad objetivo en km/h y la tolerancia de la velocidad
#   impresa: la de la búsqueda pasada a km/h (1e-6 m/s = 3.6e-6 km/h) más el
#   redondeo de la impresión. Cubre velocidades por encima y por debajo del
#   objetivo.
# -----------------------------------------------------------------------------
referencia_kmh() {
   awk -v vk="$objetivo_kmh" -v f="$factor_kmh" -v tol="$tolerancia_velocidad" -v r="$redondeo_impresion" '
      BEGIN { printf "%.17g %.17g\n", vk, tol * f + r }'
}

# verificar_exito <caso> <masa de la persona> <masa del equipo>: no hay
# errores, y beta y la velocidad en km/h coinciden con las de referencia.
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

# BOM de UTF-8 (EF BB BF) antes del primer dato, como lo antepone Windows
# PowerShell 5.1 con la consola en UTF-8.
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

# Solo dos líneas: la tercera lectura encuentra el fin de archivo.
ejecutar "$persona\n$equipo\n"
verificar_codigo "fin de archivo prematuro"
verificar_error "fin de archivo prematuro" "$error_lectura"

# Código de salida tras las pruebas: distinto de 0 si algo falló.
if [ "$fallos" -gt 0 ]; then
   exit 1
fi
exit 0

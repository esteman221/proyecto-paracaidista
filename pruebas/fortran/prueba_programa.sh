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
#     - caso de estudio y masa del equipo 0: resultados con beta y la
#       velocidad en km/h, sin errores;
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

# Líneas de resultados del caso de estudio. Los valores no se escriben
# completos: basta con los primeros dígitos de beta (573.88, deducido de
# m g / objetivo = 573.885...) y de la velocidad en km/h (7.99999...,
# dentro de la tolerancia de 1e-6 m/s = 3.6e-6 km/h).
linea_beta_caso='^Coeficiente de resistencia beta: +573\.88[0-9]* kg/s$'
linea_kmh='^Velocidad de impacto: +7\.99999[0-9]* km/h$'
# Con masa 80 kg, beta = 80 g / objetivo = 353.16... kg/s.
linea_beta_sin_equipo='^Coeficiente de resistencia beta: +353\.16[0-9]* kg/s$'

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
# informar <nombre> <aprobada: 0 o 1> <detalle>
#   Escribe "OK  <nombre>" o "FALLA <nombre>" seguido del detalle sangrado.
# -----------------------------------------------------------------------------
informar() {
   local nombre="$1" aprobada="$2" detalle="$3"
   if [ "$aprobada" -eq 0 ]; then
      echo "OK  $nombre"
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

# verificar_exito <caso> <patrón de la línea de beta>: no hay errores y la
# salida contiene la línea de beta y la de km/h.
verificar_exito() {
   local aprobada=1
   if [ -z "$errores" ]; then aprobada=0; fi
   informar "programa, $1: salida de errores vacia" "$aprobada" \
      "$(printf 'salida de errores:\n%s' "$errores")"
   aprobada=1
   if grep -Eq "$2" <<< "$salida"; then aprobada=0; fi
   informar "programa, $1: linea de beta" "$aprobada" \
      "$(printf 'patron: %s\nsalida estandar:\n%s' "$2" "$salida")"
   aprobada=1
   if grep -Eq "$linea_kmh" <<< "$salida"; then aprobada=0; fi
   informar "programa, $1: linea de km/h" "$aprobada" \
      "$(printf 'patron: %s\nsalida estandar:\n%s' "$linea_kmh" "$salida")"
}

# --- Ejecuciones exitosas -----------------------------------------------------
ejecutar '80\n50\n1500\n'
verificar_codigo "caso de estudio"
verificar_exito "caso de estudio" "$linea_beta_caso"

ejecutar '80\n0\n1500\n'
verificar_codigo "masa del equipo 0"
verificar_exito "masa del equipo 0" "$linea_beta_sin_equipo"

# BOM de UTF-8 (EF BB BF) antes del primer dato, como lo antepone Windows
# PowerShell 5.1 con la consola en UTF-8.
ejecutar '\xef\xbb\xbf80\n50\n1500\n'
verificar_codigo "entrada con BOM"
verificar_exito "entrada con BOM" "$linea_beta_caso"

ejecutar '80\r\n50\r\n1500\r\n'
verificar_codigo "finales CRLF"
verificar_exito "finales CRLF" "$linea_beta_caso"

ejecutar '80\n50\n1500'
verificar_codigo "sin salto de linea final"
verificar_exito "sin salto de linea final" "$linea_beta_caso"

# --- Errores ------------------------------------------------------------------
ejecutar 'abc\n50\n1500\n'
verificar_codigo "texto abc"
verificar_error "texto abc" "$error_lectura"

ejecutar '-80\n50\n1500\n'
verificar_codigo "masa de la persona negativa"
verificar_error "masa de la persona negativa" "$error_signos"

ejecutar '80\n50\n0.1\n'
verificar_codigo "altura 0.1 m"
verificar_error "altura 0.1 m" "$error_inalcanzable"

# Solo dos líneas: la tercera lectura encuentra el fin de archivo.
ejecutar '80\n50\n'
verificar_codigo "fin de archivo prematuro"
verificar_error "fin de archivo prematuro" "$error_lectura"

# Código de salida tras las pruebas: distinto de 0 si algo falló.
if [ "$fallos" -gt 0 ]; then
   exit 1
fi
exit 0

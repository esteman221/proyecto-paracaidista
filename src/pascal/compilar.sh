#!/usr/bin/env bash
# =============================================================================
# Archivo : compilar.sh
# Proyecto: Simulación de caída amortiguada (implementación en Free Pascal)
#
# Propósito:
#   Compilar la implementación en Free Pascal y generar el ejecutable
#   build/pascal/paracaidista (paracaidista.exe en Windows).
#
# Uso (desde cualquier directorio; funciona en Git Bash, MSYS2 y Linux):
#   bash src/pascal/compilar.sh
#   FPC=/ruta/a/fpc bash src/pascal/compilar.sh
#   FPCFLAGS="-Px86_64 -vewn -Sew -Cr -Co -Ci -Ct -O2" bash src/pascal/compilar.sh
#
# Variables de entorno:
#   FPC      : compilador de Free Pascal (por defecto fpc).
#   FPCFLAGS : banderas de compilación (por defecto
#              -Px86_64 -vewn -Sew -Cr -Co -Ci -Ct en arquitectura x86_64:
#              64 bits IEEE 754 SSE2, errores/advertencias/notas, advertencias
#              como errores y comprobaciones de rango, desbordamiento, E/S y
#              pila en tiempo de ejecución).
#
# Dependencias entre unidades:
#   constantes -> tipos -> modelo -> simulacion -> busqueda
#   validacion (solo usa Math)
#   constantes, tipos -> entrada_salida
#   constantes, tipos, validacion, entrada_salida, busqueda -> main
#
# Salida:
#   build/pascal/ en la raíz del repositorio: unidades compiladas (.ppu, .o)
#   y el ejecutable paracaidista(.exe). build/ no se versiona (.gitignore).
#
# Nota: este archivo debe conservar finales de línea LF; con CRLF, bash no
# puede interpretarlo.
# =============================================================================
set -euo pipefail

unset CDPATH

directorio_script="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" > /dev/null && pwd)"
raiz="$(cd -- "$directorio_script/../.." > /dev/null && pwd)"

FPC="${FPC:-fpc}"

case "$(uname -s)" in
   MINGW* | MSYS* | CYGWIN*) sufijo=".exe"; destino_arch="-Px86_64 " ;;
   *) sufijo=""; destino_arch="" ;;
esac

FPCFLAGS="${FPCFLAGS:-${destino_arch}-vewn -Sew -Cr -Co -Ci -Ct}"

read -r -a banderas <<< "$FPCFLAGS"

if ! command -v "$FPC" > /dev/null 2>&1; then
   echo "Error: no se encontro el compilador '$FPC'. Instalelo o indique otro con FPC." >&2
   exit 1
fi

cd "$raiz"
fuentes="src/pascal"
salida="build/pascal"
ejecutable="$salida/paracaidista$sufijo"

ejecutar() {
   echo "$*"
   if ! "$@"; then
      echo "Error: fallo la compilacion." >&2
      exit 1
   fi
}

mkdir -p "$salida"

ejecutar "$FPC" "${banderas[@]}" -B -Fu"$fuentes" -FU"$salida" -o"$ejecutable" "$fuentes/main.pas"

echo "Ejecutable generado: $ejecutable"

#!/usr/bin/env bash
# =============================================================================
# Archivo : compilar.sh
# Proyecto: Simulacion de caida amortiguada (implementacion en C11)
#
# Proposito:
#   Compilar la implementacion en C y generar el ejecutable
#   build/c/paracaidista (paracaidista.exe en Windows).
#
# Uso (desde cualquier directorio; funciona en Git Bash, MSYS2 y Linux):
#   bash src/c/compilar.sh
#   CC=clang bash src/c/compilar.sh
#   CFLAGS="-std=c11 -Wall -Wextra -Wpedantic -O2" bash src/c/compilar.sh
#
# Variables de entorno:
#   CC     : compilador de C (por defecto gcc).
#   CFLAGS : banderas de compilacion (por defecto
#            -std=c11 -Wall -Wextra -Wpedantic -Wshadow -Wconversion
#            -Wfloat-equal -Wstrict-prototypes -Wmissing-prototypes,
#            mas -static en Windows al enlazar).
#
# Salida:
#   build/c/ en la raiz del repositorio: objetos (.o) y el ejecutable.
#   build/ no se versiona (.gitignore).
#
# Nota: este archivo debe conservar finales de linea LF; con CRLF, bash no
# puede interpretarlo.
# =============================================================================
set -euo pipefail

unset CDPATH

directorio_script="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" > /dev/null && pwd)"
raiz="$(cd -- "$directorio_script/../.." > /dev/null && pwd)"

CC="${CC:-gcc}"
case "$(uname -s)" in
   MINGW* | MSYS* | CYGWIN*) sufijo=".exe"; enlace=" -static" ;;
   *) sufijo=""; enlace="" ;;
esac

CFLAGS="${CFLAGS:--std=c11 -Wall -Wextra -Wpedantic -Wshadow -Wconversion -Wfloat-equal -Wstrict-prototypes -Wmissing-prototypes}"

read -r -a banderas <<< "$CFLAGS"
read -r -a banderas_enlace <<< "$enlace"

if ! command -v "$CC" > /dev/null 2>&1; then
   echo "Error: no se encontro el compilador '$CC'. Instalelo o indique otro con CC." >&2
   exit 1
fi

cd "$raiz"
fuentes="src/c"
salida="build/c"
ejecutable="$salida/paracaidista$sufijo"

ejecutar() {
   echo "$*"
   if ! "$@"; then
      echo "Error: fallo la compilacion." >&2
      exit 1
   fi
}

modulos=(tipos modelo simulacion busqueda validacion entrada_salida main)

mkdir -p "$salida"

objetos=()
for modulo in "${modulos[@]}"; do
   ejecutar "$CC" "${banderas[@]}" -c "$fuentes/$modulo.c" -o "$salida/$modulo.o"
   objetos+=("$salida/$modulo.o")
done

ejecutar "$CC" "${banderas[@]}" "${banderas_enlace[@]}" "${objetos[@]}" -lm -o "$ejecutable"

echo "Ejecutable generado: $ejecutable"

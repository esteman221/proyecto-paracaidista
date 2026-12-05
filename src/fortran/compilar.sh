#!/usr/bin/env bash
# =============================================================================
# Archivo : compilar.sh
# Proyecto: Simulación de caída amortiguada (implementación en Fortran 2008)
#
# Propósito:
#   Compilar la implementación en Fortran y generar el ejecutable
#   build/fortran/paracaidista (paracaidista.exe en Windows).
#
# Uso (desde cualquier directorio; funciona en Git Bash, MSYS2 y Linux):
#   bash src/fortran/compilar.sh
#   FC=gfortran-14 bash src/fortran/compilar.sh
#   FFLAGS="-std=f2008 -Wall -Wextra -pedantic -fcheck=all -O2" bash src/fortran/compilar.sh
#
# Variables de entorno:
#   FC     : compilador de Fortran (por defecto gfortran).
#   FFLAGS : banderas de compilación y enlace (por defecto
#            -std=f2008 -Wall -Wextra -pedantic -fcheck=all, más -static
#            en Windows).
#            - Si FFLAGS no está definida o está vacía (FFLAGS=""), se usan
#              las banderas por defecto; para compilar sin ninguna bandera
#              no basta con vaciarla.
#            - FFLAGS se separa en banderas por los espacios. No se
#              interpretan comillas, así que una bandera no puede contener
#              espacios (por ejemplo, una ruta con espacios en -I).
#
# Orden de compilación:
#   constantes -> tipos -> modelo -> simulacion -> busqueda -> validacion
#   -> entrada_salida -> main
#   En Fortran, "use modulo" lee el archivo .mod que el compilador genera al
#   compilar ese módulo; por eso cada archivo debe compilarse después de los
#   módulos que usa, y los .mod deben existir antes:
#     - tipos, modelo y validacion usan constantes;
#     - simulacion usa constantes, tipos y modelo;
#     - busqueda usa constantes, tipos y simulacion;
#     - entrada_salida usa constantes y tipos;
#     - main (el programa) usa directamente constantes, tipos, validacion,
#       entrada_salida y busqueda; modelo y simulacion los usa solo de forma
#       indirecta, a través de busqueda.
#   Con otro orden la compilación falla porque falta un .mod.
#
# Salida:
#   build/fortran/ en la raíz del repositorio: objetos (.o), módulos (.mod,
#   ubicados con -J, opción de gfortran) y el ejecutable. build/ no se
#   versiona (.gitignore).
#
# Nota: este archivo debe conservar finales de línea LF; con CRLF, bash no
# puede interpretarlo.
# =============================================================================
set -euo pipefail

# Si CDPATH está definida, cd puede resolver una ruta relativa con ella e
# imprimir el directorio de destino; ese texto se mezclaría con el de pwd
# en las sustituciones de abajo y rompería las rutas. Se anula para todo el
# script. El "--" evita que una ruta que empiece con "-" se tome como opción.
unset CDPATH

# Las rutas se calculan desde la ubicación del script y no desde el
# directorio actual, para que funcione sin importar desde dónde se llame.
directorio_script="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" > /dev/null && pwd)"
raiz="$(cd -- "$directorio_script/../.." > /dev/null && pwd)"

FC="${FC:-gfortran}"
# En Windows (Git Bash/MSYS2/Cygwin) los ejecutables llevan sufijo .exe y
# se enlazan con -static: así no dependen de las DLL de gfortran
# (libgfortran, libgcc_s_seh), que pueden faltar o venir de otra versión
# si en el PATH hay otro MinGW antes que el del compilador usado.
case "$(uname -s)" in
   MINGW* | MSYS* | CYGWIN*) sufijo=".exe"; enlace=" -static" ;;
   *) sufijo=""; enlace="" ;;
esac

FFLAGS="${FFLAGS:--std=f2008 -Wall -Wextra -pedantic -fcheck=all$enlace}"

# Las banderas se separan en palabras una sola vez, en un arreglo, para
# pasarlas al compilador sin depender de expansiones sin comillas.
read -r -a banderas <<< "$FFLAGS"

if ! command -v "$FC" > /dev/null 2>&1; then
   echo "Error: no se encontro el compilador '$FC'. Instalelo o indique otro con FC." >&2
   exit 1
fi

# Se trabaja desde la raíz para que los comandos mostrados usen rutas
# relativas cortas (la ruta del repositorio puede contener espacios).
cd "$raiz"
fuentes="src/fortran"
salida="build/fortran"
ejecutable="$salida/paracaidista$sufijo"

# Muestra un comando y lo ejecuta; si falla, termina el script con error.
ejecutar() {
   echo "$*"
   if ! "$@"; then
      echo "Error: fallo la compilacion." >&2
      exit 1
   fi
}

# Orden de dependencia explicado en el encabezado.
modulos=(constantes tipos modelo simulacion busqueda validacion entrada_salida main)

mkdir -p "$salida"

objetos=()
for modulo in "${modulos[@]}"; do
   ejecutar "$FC" "${banderas[@]}" -J "$salida" -c "$fuentes/$modulo.f90" -o "$salida/$modulo.o"
   objetos+=("$salida/$modulo.o")
done

ejecutar "$FC" "${banderas[@]}" "${objetos[@]}" -o "$ejecutable"

echo "Ejecutable generado: $ejecutable"

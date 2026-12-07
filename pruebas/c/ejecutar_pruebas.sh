#!/usr/bin/env bash
# =============================================================================
# Archivo : ejecutar_pruebas.sh
# Proyecto: Simulacion de caida amortiguada (pruebas de la implementacion en
#           C11)
#
# Proposito:
#   Compilar y ejecutar todas las pruebas de C con un solo comando y resumir
#   el resultado. Termina con codigo 0 solo si todo pasa.
#
# Uso (desde cualquier directorio; funciona en Git Bash, MSYS2 y Linux):
#   bash pruebas/c/ejecutar_pruebas.sh
#   CC=clang bash pruebas/c/ejecutar_pruebas.sh
#
# Variables de entorno:
#   CC : compilador de C (por defecto gcc).
#   Las banderas son fijas, las mismas que usa src/c/compilar.sh por defecto:
#   -std=c11 -Wall -Wextra -Wpedantic -Wshadow -Wconversion -Wfloat-equal
#   -Wstrict-prototypes -Wmissing-prototypes (mas -static en Windows al enlazar).
#
# Salida:
#   build/pruebas-c/ en la raiz del repositorio (no se versiona) y el texto
#   de las pruebas en la salida estandar. El paso 3 sobrescribe build/c/.
#
# Nota: este archivo debe conservar finales de linea LF; con CRLF, bash no
# puede interpretarlo (ver pruebas/c/.gitattributes).
# =============================================================================
set -euo pipefail

unset CDPATH

directorio_script="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" > /dev/null && pwd)"
raiz="$(cd -- "$directorio_script/../.." > /dev/null && pwd)"

CC="${CC:-gcc}"
banderas=(-std=c11 -Wall -Wextra -Wpedantic -Wshadow -Wconversion -Wfloat-equal -Wstrict-prototypes -Wmissing-prototypes)
banderas_enlace=()

case "$(uname -s)" in
   MINGW* | MSYS* | CYGWIN*) sufijo=".exe"; banderas_enlace+=(-static) ;;
   *) sufijo="" ;;
esac

if ! command -v "$CC" > /dev/null 2>&1; then
   echo "Error: no se encontro el compilador '$CC'. Instalelo o indique otro con CC." >&2
   exit 1
fi

limite_segundos=300
limitador=()
if timeout 5 true > /dev/null 2>&1; then
   limitador=(timeout "$limite_segundos")
fi

cd "$raiz"
fuentes="src/c"
pruebas="pruebas/c"
salida="build/pruebas-c"

rm -rf -- "$salida"
mkdir -p "$salida"

modulos_produccion=(tipos modelo simulacion busqueda validacion entrada_salida)
modulos_prueba=(aserciones solucion_analitica)

nombres=()
aprobadas=()
fallidas=()
notas=()
problemas=0

compilar() {
   local registro estado=0
   echo "$*"
   registro="$("$@" 2>&1)" || estado=$?
   if [ -n "$registro" ]; then
      printf '%s\n' "$registro"
   fi
   if [ "$estado" -ne 0 ]; then
      echo "FALLA compilacion (codigo $estado): $*"
      return 1
   fi
   if [ -n "$registro" ]; then
      echo "FALLA compilacion con advertencias: $*"
      return 1
   fi
   return 0
}

registrar() {
   local nombre="$1" archivo="$2" estado="$3" nota="${4:-}"
   local ok falla
   ok="$(grep -c '^OK  ' "$archivo" || true)"
   falla="$(grep -c '^FALLA ' "$archivo" || true)"
   if [ "$estado" -ne 0 ]; then
      if [ -z "$nota" ]; then
         nota="codigo de salida $estado"
      fi
      if [ "$falla" -eq 0 ]; then
         falla=1
      fi
   fi
   nombres+=("$nombre")
   aprobadas+=("$ok")
   fallidas+=("$falla")
   notas+=("$nota")
}

ejecutar_prueba() {
   local nombre="$1"
   shift
   local archivo="$salida/$nombre.txt" estado=0 nota=""
   echo
   echo "== $nombre =="
   ${limitador[@]+"${limitador[@]}"} "$@" 2>&1 | tr -d '\r' > "$archivo" || estado=$?
   cat "$archivo"
   if [ "${#limitador[@]}" -gt 0 ] && [ "$estado" -eq 124 ]; then
      nota="tiempo limite de $limite_segundos s agotado"
      echo "FALLA $nombre: $nota"
   fi
   registrar "$nombre" "$archivo" "$estado" "$nota"
}

# --- 1. Modulos ---------------------------------------------------------------
echo "== Compilacion de los modulos en $salida =="
objetos=()
modulos_compilados=true
for modulo in "${modulos_produccion[@]}"; do
   if ! compilar "$CC" "${banderas[@]}" -I "$fuentes" -c "$fuentes/$modulo.c" -o "$salida/$modulo.o"; then
      problemas=$((problemas + 1))
   fi
   objetos+=("$salida/$modulo.o")
done
for modulo in "${modulos_prueba[@]}"; do
   if ! compilar "$CC" "${banderas[@]}" -I "$fuentes" -I "$pruebas" -c "$pruebas/$modulo.c" -o "$salida/$modulo.o"; then
      problemas=$((problemas + 1))
   fi
   objetos+=("$salida/$modulo.o")
done
for objeto in "${objetos[@]}"; do
   if [ ! -f "$objeto" ]; then
      modulos_compilados=false
   fi
done

# --- 2. Programas de prueba ---------------------------------------------------
shopt -s nullglob
programas=("$pruebas"/prueba_*.c)
shopt -u nullglob

if [ "$modulos_compilados" != true ]; then
   echo
   echo "No se ejecutan las pruebas: fallo la compilacion de los modulos."
elif [ "${#programas[@]}" -eq 0 ]; then
   echo
   echo "Todavia no hay programas de prueba ($pruebas/prueba_*.c)."
else
   for fuente in "${programas[@]}"; do
      nombre="$(basename -- "$fuente" .c)"
      ejecutable="$salida/$nombre$sufijo"
      echo
      echo "== Compilacion de $nombre =="
      compilado=true
      compilar "$CC" "${banderas[@]}" -I "$fuentes" -I "$pruebas" -c "$fuente" -o "$salida/$nombre.o" || compilado=false
      if [ -f "$salida/$nombre.o" ]; then
         compilar "$CC" "${banderas[@]}" "${banderas_enlace[@]}" "${objetos[@]}" "$salida/$nombre.o" -lm -o "$ejecutable" || compilado=false
      fi
      if [ "$compilado" != true ]; then
         problemas=$((problemas + 1))
      fi
      if [ -f "$ejecutable" ]; then
         ejecutar_prueba "$nombre" "$ejecutable"
      else
         registrar "$nombre" /dev/null 1 "no compilo"
      fi
   done
fi

# --- 3. Programa principal ----------------------------------------------------
echo
echo "== Compilacion del programa principal =="
registro_principal="$salida/compilar.txt"
errores_principal="$salida/compilar-errores.txt"
estado_principal=0
ejecutable_principal="build/c/paracaidista$sufijo"
rm -f -- "$ejecutable_principal"
CC="$CC" CFLAGS="${banderas[*]}" bash "$fuentes/compilar.sh" \
   > "$registro_principal" 2> "$errores_principal" || estado_principal=$?
cat "$registro_principal"
if [ "$estado_principal" -ne 0 ] || [ -s "$errores_principal" ]; then
   cat "$errores_principal"
   echo "FALLA compilacion del programa principal"
   problemas=$((problemas + 1))
fi

if [ ! -f "$pruebas/prueba_programa.sh" ]; then
   echo
   echo "Todavia no hay prueba del programa principal ($pruebas/prueba_programa.sh)."
elif [ "$estado_principal" -ne 0 ] || [ ! -f "$ejecutable_principal" ]; then
   echo
   echo "== prueba_programa =="
   echo "FALLA prueba_programa: el programa principal no compilo; no se ejecuta"
   registrar prueba_programa /dev/null 1 "el programa principal no compilo"
else
   ejecutar_prueba prueba_programa bash "$pruebas/prueba_programa.sh" "$ejecutable_principal"
fi

# --- 4. Resumen ---------------------------------------------------------------
total_aprobadas=0
total_fallidas=0
echo
echo "== Resumen =="
for i in "${!nombres[@]}"; do
   linea="$(printf '  %-20s %4d aprobadas, %4d fallidas' "${nombres[$i]}" "${aprobadas[$i]}" "${fallidas[$i]}")"
   if [ -n "${notas[$i]}" ]; then
      linea="$linea (${notas[$i]})"
   fi
   echo "$linea"
   total_aprobadas=$((total_aprobadas + aprobadas[i]))
   total_fallidas=$((total_fallidas + fallidas[i]))
done
printf '  %-20s %4d aprobadas, %4d fallidas\n' "Total" "$total_aprobadas" "$total_fallidas"
echo "  Problemas de compilacion: $problemas"

if [ "$total_fallidas" -eq 0 ] && [ "$problemas" -eq 0 ]; then
   echo "Resultado: todas las pruebas pasaron."
   exit 0
else
   echo "Resultado: hay pruebas fallidas o problemas de compilacion."
   exit 1
fi

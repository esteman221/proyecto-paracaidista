#!/usr/bin/env bash
# =============================================================================
# Archivo : ejecutar_pruebas.sh
# Proyecto: Simulación de caída amortiguada (pruebas de la implementación en
#           Free Pascal)
#
# Propósito:
#   Compilar y ejecutar todas las pruebas de Pascal con un solo comando y
#   resumir el resultado. Termina con código 0 solo si todo pasa.
#
# Uso (desde cualquier directorio; funciona en Git Bash, MSYS2 y Linux):
#   bash pruebas/pascal/ejecutar_pruebas.sh
#   FPC=/ruta/a/fpc bash pruebas/pascal/ejecutar_pruebas.sh
#
# Variables de entorno:
#   FPC : compilador de Free Pascal (por defecto fpc).
#   Las banderas son fijas, las mismas que usa compilar.sh por defecto:
#   -Px86_64 (en Windows) -vewn -Sew -Cr -Co -Ci -Ct.
#
# Nota: este archivo debe conservar finales de línea LF (ver
# pruebas/pascal/.gitattributes).
# =============================================================================
set -euo pipefail

unset CDPATH

directorio_script="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" > /dev/null && pwd)"
raiz="$(cd -- "$directorio_script/../.." > /dev/null && pwd)"

FPC="${FPC:-fpc}"
banderas=(-vewn -Sew -Cr -Co -Ci -Ct)

case "$(uname -s)" in
   MINGW* | MSYS* | CYGWIN*) sufijo=".exe"; banderas=(-Px86_64 "${banderas[@]}") ;;
   *) sufijo="" ;;
esac

if ! command -v "$FPC" > /dev/null 2>&1; then
   echo "Error: no se encontro el compilador '$FPC'. Instalelo o indique otro con FPC." >&2
   exit 1
fi

limite_segundos=300
limitador=()
if timeout 5 true > /dev/null 2>&1; then
   limitador=(timeout "$limite_segundos")
fi

cd "$raiz"
fuentes="src/pascal"
pruebas="pruebas/pascal"
salida="build/pruebas-pascal"

rm -rf -- "$salida"
mkdir -p "$salida"

unidades_produccion=(constantes tipos modelo simulacion busqueda validacion entrada_salida)
unidades_prueba=(aserciones solucion_analitica)

nombres=()
aprobadas=()
fallidas=()
notas=()
problemas=0

compilar() {
   local registro estado=0
   echo "$*"
   registro="$("$@" 2>&1)" || estado=$?
   if [ "$estado" -ne 0 ]; then
      printf '%s\n' "$registro"
      echo "FALLA compilacion (codigo $estado): $*"
      return 1
   fi
   if printf '%s\n' "$registro" | grep -qE '(Warning:|Note:|Error:|Fatal:)'; then
      printf '%s\n' "$registro"
      echo "FALLA compilacion con advertencias o notas: $*"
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

# --- 1. Unidades --------------------------------------------------------------
echo "== Compilacion de las unidades en $salida =="
unidades_ok=true
for unidad in "${unidades_produccion[@]}"; do
   if ! compilar "$FPC" "${banderas[@]}" -Fu"$fuentes" -FU"$salida" "$fuentes/$unidad.pas"; then
      problemas=$((problemas + 1))
      unidades_ok=false
   fi
done
for unidad in "${unidades_prueba[@]}"; do
   if ! compilar "$FPC" "${banderas[@]}" -Fu"$fuentes" -Fu"$pruebas" -FU"$salida" "$pruebas/$unidad.pas"; then
      problemas=$((problemas + 1))
      unidades_ok=false
   fi
done

# --- 2. Programas de prueba ---------------------------------------------------
shopt -s nullglob
programas=("$pruebas"/prueba_*.pas)
shopt -u nullglob

if [ "$unidades_ok" != true ]; then
   echo
   echo "No se ejecutan las pruebas: fallo la compilacion de las unidades."
elif [ "${#programas[@]}" -eq 0 ]; then
   echo
   echo "Todavia no hay programas de prueba ($pruebas/prueba_*.pas)."
else
   for fuente in "${programas[@]}"; do
      nombre="$(basename -- "$fuente" .pas)"
      ejecutable="$salida/$nombre$sufijo"
      echo
      echo "== Compilacion de $nombre =="
      compilado=true
      compilar "$FPC" "${banderas[@]}" -Fu"$fuentes" -Fu"$pruebas" -FU"$salida" -o"$ejecutable" "$fuente" || compilado=false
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
ejecutable_principal="build/pascal/paracaidista$sufijo"
rm -f -- "$ejecutable_principal"
FPC="$FPC" FPCFLAGS="${banderas[*]}" bash "$fuentes/compilar.sh" \
   > "$registro_principal" 2> "$errores_principal" || estado_principal=$?
cat "$registro_principal"
if [ "$estado_principal" -ne 0 ] || [ -s "$errores_principal" ] \
   || grep -qE '(Warning:|Note:|Error:|Fatal:)' "$registro_principal"; then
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

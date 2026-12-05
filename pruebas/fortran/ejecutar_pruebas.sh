#!/usr/bin/env bash
# =============================================================================
# Archivo : ejecutar_pruebas.sh
# Proyecto: Simulación de caída amortiguada (pruebas de la implementación en
#           Fortran 2008)
#
# Propósito:
#   Compilar y ejecutar todas las pruebas de Fortran con un solo comando y
#   resumir el resultado. Termina con código 0 solo si todo pasa.
#
# Uso (desde cualquier directorio; funciona en Git Bash, MSYS2 y Linux):
#   bash pruebas/fortran/ejecutar_pruebas.sh
#   FC=gfortran-14 bash pruebas/fortran/ejecutar_pruebas.sh
#
# Variables de entorno:
#   FC : compilador de Fortran (por defecto gfortran).
#   Las banderas son fijas, las mismas que usa compilar.sh por defecto:
#   -std=f2008 -Wall -Wextra -pedantic -fcheck=all (más -static en Windows). Las pruebas deben
#   compilar sin advertencias con ellas, así que no se aceptan otras.
#
# Aritmética supuesta:
#   Las cotas y algunos casos de error suponen aritmética IEEE de doble
#   precisión, sin precisión extendida en los resultados intermedios y con
#   infinitos, NaN y subnormales, como el SSE2 que gfortran usa por defecto
#   en x86-64. Con -mfpmath=387 (registros de 80 bits) 2 g H no desborda
#   con H = huge y la bisección con tolerancia 1e-300 cambia de camino; con
#   -ffast-math dejan de detectarse Inf y NaN. Por eso no se ofrecen
#   banderas adicionales.
#
# Pasos:
#   1. Compila en build/pruebas/ los módulos de src/fortran/ (todos menos
#      main.f90) y los módulos de apoyo de las pruebas (aserciones y
#      solucion_analitica). Si el compilador escribe algo, aunque sea una
#      advertencia, cuenta como falla.
#   2. Compila, enlaza y ejecuta cada pruebas/fortran/prueba_*.f90. Cada
#      programa escribe una línea "OK  ..." o "FALLA ..." por verificación y
#      termina con código distinto de 0 si alguna falla.
#   3. Compila el programa principal con src/fortran/compilar.sh, con las
#      mismas banderas, y ejecuta prueba_programa.sh sobre el ejecutable.
#      Antes borra el ejecutable anterior, para no probar uno viejo si la
#      compilación falla; si falla, prueba_programa no se ejecuta y cuenta
#      como una falla.
#   4. Muestra un resumen con las pruebas aprobadas y fallidas por programa.
#   Si todavía no hay programas de prueba, los pasos 2 y 3 lo informan y el
#   resultado depende solo de la compilación.
#   Si existe timeout (GNU coreutils), cada programa de prueba tiene un
#   tiempo límite de 300 s; un programa que no termina, por ejemplo por un
#   bucle de búsqueda que no converge, cuenta como una falla.
#
# Salida:
#   build/pruebas/ en la raíz del repositorio (no se versiona) y el texto
#   de las pruebas en la salida estándar. El paso 3 sobrescribe
#   build/fortran/, la carpeta de compilar.sh.
#
# Nota: este archivo debe conservar finales de línea LF; con CRLF, bash no
# puede interpretarlo (ver pruebas/fortran/.gitattributes).
# =============================================================================
set -euo pipefail

# Igual que en compilar.sh: con CDPATH definida, cd puede imprimir el
# directorio de destino y romper las rutas calculadas abajo.
unset CDPATH

# Las rutas se calculan desde la ubicación del script, no desde el
# directorio actual.
directorio_script="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" > /dev/null && pwd)"
raiz="$(cd -- "$directorio_script/../.." > /dev/null && pwd)"

FC="${FC:-gfortran}"
banderas=(-std=f2008 -Wall -Wextra -pedantic -fcheck=all)

# En Windows (Git Bash/MSYS2/Cygwin) los ejecutables llevan sufijo .exe y
# se enlazan con -static, como en compilar.sh, para no depender de las DLL
# de gfortran que haya en el PATH.
case "$(uname -s)" in
   MINGW* | MSYS* | CYGWIN*) sufijo=".exe"; banderas+=(-static) ;;
   *) sufijo="" ;;
esac

if ! command -v "$FC" > /dev/null 2>&1; then
   echo "Error: no se encontro el compilador '$FC'. Instalelo o indique otro con FC." >&2
   exit 1
fi

# Tiempo límite de cada programa de prueba, en s. Todos terminan en pocos
# segundos; el límite solo evita que un programa que no termina detenga la
# ejecución para siempre.
limite_segundos=300
# Se usa timeout solo si es el de GNU coreutils (Git Bash, MSYS2, Linux):
# se comprueba que acepte "timeout N orden", porque en Windows puede
# encontrarse antes otro timeout.exe con otra sintaxis.
limitador=()
if timeout 5 true > /dev/null 2>&1; then
   limitador=(timeout "$limite_segundos")
fi

# Se trabaja desde la raíz para mostrar rutas relativas cortas.
cd "$raiz"
fuentes="src/fortran"
pruebas="pruebas/fortran"
salida="build/pruebas"

# Se parte de una carpeta vacía para que no queden programas ni .mod de una
# ejecución anterior.
rm -rf -- "$salida"
mkdir -p "$salida"

# Módulos de producción en orden de dependencia, el mismo de compilar.sh
# (ver su encabezado), sin main. Luego los módulos de apoyo de las pruebas:
# aserciones y solucion_analitica usan constantes, y solucion_analitica
# también tipos.
modulos_produccion=(constantes tipos modelo simulacion busqueda validacion entrada_salida)
modulos_prueba=(aserciones solucion_analitica)

# Resultados por programa, para el resumen final.
nombres=()
aprobadas=()
fallidas=()
notas=()
# Problemas fuera de los programas de prueba (advertencias o errores de
# compilación); cualquiera hace fallar la ejecución.
problemas=0

# -----------------------------------------------------------------------------
# compilar <comando...>
#   Muestra el comando, lo ejecuta y captura lo que escribe el compilador.
#   Devuelve 0 solo si el compilador terminó bien y no escribió nada; si
#   escribió algo (una advertencia), lo muestra y devuelve 1.
# -----------------------------------------------------------------------------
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

# -----------------------------------------------------------------------------
# registrar <nombre> <archivo de salida> <código de salida> [nota]
#   Cuenta las líneas "OK  " y "FALLA " de la salida de un programa de prueba
#   y guarda el resultado. Si el programa terminó con error sin escribir
#   ninguna línea "FALLA " (por ejemplo, un error en tiempo de ejecución de
#   -fcheck=all, o un programa que no compiló), se cuenta una falla para que
#   no pase desapercibido. La nota, si se da, reemplaza a la del código.
# -----------------------------------------------------------------------------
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

# -----------------------------------------------------------------------------
# ejecutar_prueba <nombre> <comando...>
#   Ejecuta un programa de prueba con el tiempo límite, si hay timeout,
#   muestra su salida sin retornos de carro (gfortran en Windows termina las
#   líneas con CRLF) y la registra. timeout termina con el código 124 cuando
#   agota el tiempo.
# -----------------------------------------------------------------------------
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

# --- 1. Módulos ---------------------------------------------------------------
echo "== Compilacion de los modulos en $salida =="
objetos=()
modulos_compilados=true
for modulo in "${modulos_produccion[@]}"; do
   if ! compilar "$FC" "${banderas[@]}" -J "$salida" -c "$fuentes/$modulo.f90" -o "$salida/$modulo.o"; then
      problemas=$((problemas + 1))
   fi
   objetos+=("$salida/$modulo.o")
done
for modulo in "${modulos_prueba[@]}"; do
   if ! compilar "$FC" "${banderas[@]}" -J "$salida" -c "$pruebas/$modulo.f90" -o "$salida/$modulo.o"; then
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
# nullglob: si no hay ningún prueba_*.f90, el arreglo queda vacío en lugar de
# contener el patrón sin expandir.
shopt -s nullglob
programas=("$pruebas"/prueba_*.f90)
shopt -u nullglob

if [ "$modulos_compilados" != true ]; then
   echo
   echo "No se ejecutan las pruebas: fallo la compilacion de los modulos."
elif [ "${#programas[@]}" -eq 0 ]; then
   echo
   echo "Todavia no hay programas de prueba ($pruebas/prueba_*.f90)."
else
   for fuente in "${programas[@]}"; do
      nombre="$(basename -- "$fuente" .f90)"
      ejecutable="$salida/$nombre$sufijo"
      echo
      echo "== Compilacion de $nombre =="
      # Con una advertencia el objeto y el ejecutable se generan igual: se
      # enlaza y se ejecuta para ver los resultados, pero la advertencia ya
      # cuenta como problema.
      compilado=true
      compilar "$FC" "${banderas[@]}" -J "$salida" -c "$fuente" -o "$salida/$nombre.o" || compilado=false
      if [ -f "$salida/$nombre.o" ]; then
         compilar "$FC" "${banderas[@]}" "${objetos[@]}" "$salida/$nombre.o" -o "$ejecutable" || compilado=false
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
# compilar.sh muestra sus comandos en la salida estándar y el compilador
# escribe sus mensajes en la salida de errores; se capturan por separado
# para tratar como problema cualquier mensaje del compilador. Se pasan FC y
# las mismas banderas para no depender de un FFLAGS del entorno.
echo
echo "== Compilacion del programa principal =="
registro_principal="$salida/compilar.txt"
errores_principal="$salida/compilar-errores.txt"
estado_principal=0
ejecutable_principal="build/fortran/paracaidista$sufijo"
# Si quedara el ejecutable de una compilación anterior y esta fallara, se
# probaría un programa viejo.
rm -f -- "$ejecutable_principal"
FC="$FC" FFLAGS="${banderas[*]}" bash "$fuentes/compilar.sh" \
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

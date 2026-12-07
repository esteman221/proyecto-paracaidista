{ =============================================================================
  Archivo : estadisticas.pas
  Proyecto: Simulacion de caida amortiguada (demo de la pregunta de
            investigacion en Free Pascal)

  Proposito:
    Resumir los tiempos medidos por el demo de latencia: media, minimo,
    maximo, mediana y desviacion estandar muestral de un arreglo de tiempos
    en milisegundos.

  Convenciones:
    - Funciones puras: no leen ni escriben datos ni modifican el arreglo
      recibido (seccion 11 del diseno: sin variables globales modificables).
    - Con un arreglo vacio todas devuelven 0.0; desviacion_estandar devuelve
      0.0 si hay menos de dos valores.
  ============================================================================= }
unit estadisticas;

{$mode objfpc}{$H+}{$J-}

interface

type
  arreglo_reales = array of Double;

{ Promedio aritmetico de los valores (0.0 si el arreglo esta vacio). }
function media(const valores: arreglo_reales): Double;

{ Menor valor del arreglo (0.0 si esta vacio). }
function minimo(const valores: arreglo_reales): Double;

{ Mayor valor del arreglo (0.0 si esta vacio). }
function maximo(const valores: arreglo_reales): Double;

{ Valor central de los datos ordenados (0.0 si esta vacio). }
function mediana(const valores: arreglo_reales): Double;

{ Desviacion estandar muestral con correccion de Bessel (n - 1). }
function desviacion_estandar(const valores: arreglo_reales): Double;

implementation

{ -----------------------------------------------------------------------------
  media

  Proposito:
    Calcular el promedio aritmetico de los valores (suma / n).
  Entradas:
    valores : arreglo de mediciones (en ms).
  Salida:
    Media de los valores en ms; 0.0 si el arreglo esta vacio.
  Precondiciones:
    Ninguna.
  ----------------------------------------------------------------------------- }
function media(const valores: arreglo_reales): Double;
var
  suma: Double;
  n, i: LongInt;
begin
  n := Length(valores);
  media := 0.0;
  if n > 0 then
  begin
    suma := 0.0;
    for i := 0 to n - 1 do
      suma := suma + valores[i];
    media := suma / Double(n);
  end;
end;

{ -----------------------------------------------------------------------------
  minimo

  Proposito:
    Obtener el menor valor del arreglo de mediciones.
  Entradas:
    valores : arreglo de mediciones (en ms).
  Salida:
    Valor minimo en ms; 0.0 si el arreglo esta vacio.
  Precondiciones:
    Ninguna.
  ----------------------------------------------------------------------------- }
function minimo(const valores: arreglo_reales): Double;
var
  menor: Double;
  n, i: LongInt;
begin
  n := Length(valores);
  menor := 0.0;
  if n > 0 then
  begin
    menor := valores[0];
    for i := 1 to n - 1 do
    begin
      if valores[i] < menor then
        menor := valores[i];
    end;
  end;
  minimo := menor;
end;

{ -----------------------------------------------------------------------------
  maximo

  Proposito:
    Obtener el mayor valor del arreglo de mediciones.
  Entradas:
    valores : arreglo de mediciones (en ms).
  Salida:
    Valor maximo en ms; 0.0 si el arreglo esta vacio.
  Precondiciones:
    Ninguna.
  ----------------------------------------------------------------------------- }
function maximo(const valores: arreglo_reales): Double;
var
  mayor: Double;
  n, i: LongInt;
begin
  n := Length(valores);
  mayor := 0.0;
  if n > 0 then
  begin
    mayor := valores[0];
    for i := 1 to n - 1 do
    begin
      if valores[i] > mayor then
        mayor := valores[i];
    end;
  end;
  maximo := mayor;
end;

{ -----------------------------------------------------------------------------
  mediana

  Proposito:
    Calcular el valor central ordenando una copia por insercion, sin alterar
    el arreglo original y sin salidas anticipadas de bucle.
  ----------------------------------------------------------------------------- }
function mediana(const valores: arreglo_reales): Double;
var
  copia: arreglo_reales;
  clave: Double;
  n, i, j: LongInt;
  desplazando: Boolean;
begin
  n := Length(valores);
  mediana := 0.0;

  if n > 0 then
  begin
    copia := Copy(valores, 0, n);

    for i := 1 to n - 1 do
    begin
      clave := copia[i];
      j := i - 1;
      desplazando := True;

      while desplazando do
      begin
        if j < 0 then
          desplazando := False
        else if copia[j] <= clave then
          desplazando := False
        else
        begin
          copia[j + 1] := copia[j];
          Dec(j);
        end;
      end;

      copia[j + 1] := clave;
    end;

    if (n mod 2) = 1 then
      mediana := copia[n div 2]
    else
      mediana := (copia[(n div 2) - 1] + copia[n div 2]) / 2.0;
  end;
end;

{ -----------------------------------------------------------------------------
  desviacion_estandar

  Proposito:
    Desviacion estandar muestral en dos pasadas: sqrt(sum((x_i - media)^2) / (n - 1)).
  ----------------------------------------------------------------------------- }
function desviacion_estandar(const valores: arreglo_reales): Double;
var
  promedio, dif, suma_cuadrados: Double;
  n, i: LongInt;
begin
  n := Length(valores);
  desviacion_estandar := 0.0;

  if n > 1 then
  begin
    promedio := media(valores);
    suma_cuadrados := 0.0;
    for i := 0 to n - 1 do
    begin
      dif := valores[i] - promedio;
      suma_cuadrados := suma_cuadrados + dif * dif;
    end;
    desviacion_estandar := Sqrt(suma_cuadrados / Double(n - 1));
  end;
end;

end.

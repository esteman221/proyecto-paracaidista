{ =============================================================================
  Archivo : solucion_analitica.pas
  Proyecto: Simulacion de caida amortiguada (pruebas de la implementacion en
            Free Pascal)

  Proposito:
    Dar a las pruebas la solucion exacta del modelo y las cotas de error con
    que se comparan los resultados numericos:
      - velocidad y distancia en un instante, y tiempo de llegada al suelo;
      - el paso temporal que elige el diseno;
      - una estimacion del error global de RK4 con paso fijo y las cotas del
        tiempo, la distancia y la velocidad de un impacto simulado.
    Solo lo usan las pruebas; el programa principal no depende de esta unidad.

  Relacion con el diseno:
    - docs/modelo-matematico.md seccion 9: soluciones analiticas para beta > 0
      y para beta = 0 (caida libre).
    - docs/modelo-matematico.md seccion 6: el impacto ocurre cuando x(T) = H.
    - docs/disenno-algoritmo.md seccion 8 y seccion 9.3.
    - Seccion 11: funciones puras, sin variables globales modificables.
  ============================================================================= }
unit solucion_analitica;

{$mode objfpc}{$H+}

interface

uses
  tipos;

{ Separacion (ULP) entre reales IEEE 754 Double alrededor de x. }
function espaciado_double(const x: Double): Double;

{ Velocidad exacta del modelo v(t), en m/s. }
function velocidad_analitica(const t, masa, beta: Double): Double;

{ Distancia exacta recorrida x(t), en m. }
function distancia_analitica(const t, masa, beta: Double): Double;

{ Tiempo exacto de impacto T tal que x(T) = altura, en s (NaN si Newton no
  converge en max_iteraciones_newton iteraciones). }
function tiempo_impacto_analitico(const masa, beta, altura: Double): Double;

{ Paso temporal que el diseno elige para una simulacion (seccion 9.3), en s. }
function paso_disenno(
  const masa, beta: Double;
  const configuracion: configuracion_numerica
): Double;

{ Estimacion del error global de la velocidad de RK4 tras integrar hasta t. }
function error_rk4_velocidad(const t, masa, beta, h: Double): Double;

{ Estimacion del error global de la distancia de RK4 tras integrar hasta t. }
function error_rk4_distancia(const t, masa, beta, h: Double): Double;

{ Cota del error de redondeo acumulado en la velocidad. }
function redondeo_velocidad(
  const pasos: Int64;
  const masa, beta, h, velocidad: Double
): Double;

{ Cotas de peor caso para |t - T|, |x - H| y |v - v(T)| en un impacto. }
procedure cotas_impacto(
  const masa, beta, altura, h: Double;
  const pasos: Int64;
  const tolerancia_tiempo: Double;
  out cota_tiempo, cota_distancia, cota_velocidad: Double
);

implementation

uses
  Math,
  constantes;

const
  umbral_serie = 0.5;
  terminos_serie = 20;
  tolerancia_relativa_newton = 1.0e-13;
  max_iteraciones_newton = 100;

{ -----------------------------------------------------------------------------
  espaciado_double

  Proposito:
    Equivalente a la funcion intrinseca spacing(x) de Fortran para IEEE 754
    Double (64 bits): separacion entre dos numeros representables consecutivos
    cerca de |x|.
  ----------------------------------------------------------------------------- }
function espaciado_double(const x: Double): Double;
var
  ax: Double;
  mantisa: Double;
  exponente: LongInt;
begin
  ax := Abs(x);
  if IsNan(ax) or IsInfinite(ax) then
    espaciado_double := NaN
  else if ax = 0.0 then
    espaciado_double := Ldexp(1.0, -1074)
  else
  begin
    { Frexp devuelve ax = mantisa * 2^exponente con 0.5 <= mantisa < 1.0,
      de modo que el exponente binario de |x| es (exponente - 1) y el ULP es
      2^(exponente - 1 - 52) = 2^(exponente - 53). }
    Frexp(ax, mantisa, exponente);
    if (exponente - 53) < -1074 then
      espaciado_double := Ldexp(1.0, -1074)
    else
      espaciado_double := Ldexp(1.0, exponente - 53);
  end;
end;

{ -----------------------------------------------------------------------------
  fraccion_serie (auxiliar privada)

  Proposito:
    Calcular sin cancelacion numerica:
      orden = 1: (1 - e^(-z)) / z       = suma (-z)^n / (n + 1)!
      orden = 2: (z - 1 + e^(-z)) / z^2 = suma (-z)^n / (n + 2)!
  ----------------------------------------------------------------------------- }
function fraccion_serie(const z: Double; const orden: LongInt): Double;
var
  termino, suma: Double;
  n, k: LongInt;
begin
  termino := 1.0;
  for k := 2 to orden do
    termino := termino / Double(k);

  suma := termino;
  for n := 1 to terminos_serie - 1 do
  begin
    termino := termino * (-z) / Double(n + orden);
    suma := suma + termino;
  end;

  fraccion_serie := suma;
end;

{ -----------------------------------------------------------------------------
  velocidad_analitica (modelo-matematico.md seccion 9)
  ----------------------------------------------------------------------------- }
function velocidad_analitica(const t, masa, beta: Double): Double;
var
  z: Double;
begin
  if beta > 0.0 then
  begin
    z := beta * t / masa;
    if z < umbral_serie then
      velocidad_analitica := gravedad * t * fraccion_serie(z, 1)
    else
      velocidad_analitica := (masa * gravedad / beta) * (1.0 - Exp(-z));
  end
  else
    velocidad_analitica := gravedad * t;
end;

{ -----------------------------------------------------------------------------
  distancia_analitica (modelo-matematico.md seccion 9)
  ----------------------------------------------------------------------------- }
function distancia_analitica(const t, masa, beta: Double): Double;
var
  z: Double;
begin
  if beta > 0.0 then
  begin
    z := beta * t / masa;
    if z < umbral_serie then
      distancia_analitica := gravedad * t * t * fraccion_serie(z, 2)
    else
      distancia_analitica := (masa * gravedad / beta) * t
                             - (masa * masa * gravedad / (beta * beta)) * (1.0 - Exp(-z));
  end
  else
    distancia_analitica := gravedad * t * t / 2.0;
end;

{ -----------------------------------------------------------------------------
  tiempo_impacto_analitico (modelo-matematico.md seccion 6)
  ----------------------------------------------------------------------------- }
function tiempo_impacto_analitico(const masa, beta, altura: Double): Double;
var
  t, correccion: Double;
  iteraciones: LongInt;
  convergido: Boolean;
begin
  if beta > 0.0 then
  begin
    t := altura * beta / (masa * gravedad) + masa / beta;
    convergido := False;
    iteraciones := 0;

    while (not convergido) and (iteraciones < max_iteraciones_newton) do
    begin
      correccion := (distancia_analitica(t, masa, beta) - altura)
                    / velocidad_analitica(t, masa, beta);
      t := t - correccion;
      convergido := Abs(correccion) <= (tolerancia_relativa_newton * t);
      Inc(iteraciones);
    end;

    if not convergido then
      t := NaN;
  end
  else
    t := Sqrt(2.0 * altura / gravedad);

  tiempo_impacto_analitico := t;
end;

{ -----------------------------------------------------------------------------
  paso_disenno (disenno-algoritmo.md seccion 9.3)
  ----------------------------------------------------------------------------- }
function paso_disenno(
  const masa, beta: Double;
  const configuracion: configuracion_numerica
): Double;
var
  h, h_limite: Double;
begin
  h := configuracion.paso_maximo;
  if beta > 0.0 then
  begin
    h_limite := configuracion.factor_paso * masa / beta;
    if h_limite < h then
      h := h_limite;
  end;
  paso_disenno := h;
end;

{ -----------------------------------------------------------------------------
  error_rk4_velocidad
  ----------------------------------------------------------------------------- }
function error_rk4_velocidad(const t, masa, beta, h: Double): Double;
var
  lambda, q, q2: Double;
begin
  if beta > 0.0 then
  begin
    lambda := beta / masa;
    q := lambda * h;
    q2 := q * q;
    error_rk4_velocidad := gravedad * t * Exp(-lambda * t) * (q2 * q2) / 120.0;
  end
  else
    error_rk4_velocidad := 0.0;
end;

{ -----------------------------------------------------------------------------
  error_rk4_distancia
  ----------------------------------------------------------------------------- }
function error_rk4_distancia(const t, masa, beta, h: Double): Double;
begin
  if beta > 0.0 then
    error_rk4_distancia := error_rk4_velocidad(t, masa, beta, h) * masa / beta
  else
    error_rk4_distancia := 0.0;
end;

{ -----------------------------------------------------------------------------
  redondeo_velocidad
  ----------------------------------------------------------------------------- }
function redondeo_velocidad(
  const pasos: Int64;
  const masa, beta, h, velocidad: Double
): Double;
var
  unidades, limite_amortiguado, q: Double;
begin
  unidades := Double(pasos);
  if beta > 0.0 then
  begin
    q := beta * h / masa;
    limite_amortiguado := 1.0 / (q * (1.0 - q / 2.0 + (q * q) / 6.0 - (q * q * q) / 24.0));
    if limite_amortiguado < unidades then
      unidades := limite_amortiguado;
  end;
  redondeo_velocidad := unidades * espaciado_double(velocidad);
end;

{ -----------------------------------------------------------------------------
  cotas_impacto
  ----------------------------------------------------------------------------- }
procedure cotas_impacto(
  const masa, beta, altura, h: Double;
  const pasos: Int64;
  const tolerancia_tiempo: Double;
  out cota_tiempo, cota_distancia, cota_velocidad: Double
);
var
  tiempo, velocidad, aceleracion: Double;
  redondeo_altura, n: Double;
begin
  tiempo := tiempo_impacto_analitico(masa, beta, altura);
  velocidad := velocidad_analitica(tiempo, masa, beta);
  aceleracion := gravedad * Exp(-beta * tiempo / masa);
  redondeo_altura := 4.0 * espaciado_double(altura);
  n := Double(pasos);

  cota_distancia := velocidad * tolerancia_tiempo / 2.0 + redondeo_altura;

  cota_tiempo := tolerancia_tiempo / 2.0
                 + (redondeo_altura + 2.0 * error_rk4_distancia(tiempo, masa, beta, h)) / velocidad
                 + n * (espaciado_double(tiempo) + espaciado_double(altura) / velocidad) / 2.0;

  cota_velocidad := aceleracion * cota_tiempo
                    + 2.0 * error_rk4_velocidad(tiempo, masa, beta, h)
                    + redondeo_velocidad(pasos, masa, beta, h, velocidad);
end;

end.

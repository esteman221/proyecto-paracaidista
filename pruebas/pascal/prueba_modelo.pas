{ =============================================================================
  Archivo : prueba_modelo.pas
  Proyecto: Simulacion de caida amortiguada (pruebas de la implementacion en
            Free Pascal)

  Proposito:
    Probar el modelo fisico y el paso de Runge-Kutta (src/pascal/modelo.pas):
      - calcular_derivadas con valores cuyo resultado se conoce exactamente;
      - paso_rk4 con h = 0, que no debe cambiar el estado;
      - paso_rk4 integrado con paso fijo desde el reposo hasta t ~ 10 s,
        frente a la solucion analitica, con m = 130 kg y
        beta = 0, 1, 10, 100, 600 y 2000 kg/s;
      - el orden 4 del metodo al dividir h entre 2.
  ============================================================================= }
program prueba_modelo;

{$mode objfpc}{$H+}

uses
  Math,
  SysUtils,
  constantes,
  tipos,
  modelo,
  solucion_analitica,
  aserciones;

const
  masa: Double = 130.0;
  betas: array[1..6] of Double = (0.0, 1.0, 10.0, 100.0, 600.0, 2000.0);
  betas_orden: array[1..2] of Double = (100.0, 600.0);
  tiempo_final: Double = 10.0;

procedure probar_calcular_derivadas(var fallos: LongInt);
var
  derivada_distancia, derivada_velocidad, velocidad_limite: Double;
begin
  { Reposo: dv/dt = g sin redondeo. }
  calcular_derivadas(0.0, masa, 600.0, derivada_distancia, derivada_velocidad);
  verificar_cercano('calcular_derivadas, reposo: dx/dt = 0',
                    derivada_distancia, 0.0, 0.0, fallos);
  verificar_cercano('calcular_derivadas, reposo: dv/dt = g',
                    derivada_velocidad, gravedad, 0.0, fallos);

  { Sin resistencia (beta = 0): dv/dt = g para cualquier velocidad. }
  calcular_derivadas(50.0, masa, 0.0, derivada_distancia, derivada_velocidad);
  verificar_cercano('calcular_derivadas, beta = 0: dx/dt = v',
                    derivada_distancia, 50.0, 0.0, fallos);
  verificar_cercano('calcular_derivadas, beta = 0: dv/dt = g',
                    derivada_velocidad, gravedad, 0.0, fallos);

  { m = 4, beta = 2, v = 3: resultado exacto. }
  calcular_derivadas(3.0, 4.0, 2.0, derivada_distancia, derivada_velocidad);
  verificar_cercano('calcular_derivadas, m = 4, beta = 2, v = 3: dx/dt',
                    derivada_distancia, 3.0, 0.0, fallos);
  verificar_cercano('calcular_derivadas, m = 4, beta = 2, v = 3: dv/dt',
                    derivada_velocidad, gravedad - 1.5, 0.0, fallos);

  { En la velocidad limite m * g / beta la aceleracion es nula. }
  velocidad_limite := masa * gravedad / 10.0;
  calcular_derivadas(velocidad_limite, masa, 10.0, derivada_distancia, derivada_velocidad);
  verificar_cercano('calcular_derivadas, velocidad limite: dv/dt = 0',
                    derivada_velocidad, 0.0, 4.0 * espaciado_double(1.0) * gravedad, fallos);
end;

procedure probar_paso_nulo(var fallos: LongInt);
var
  x_nuevo, v_nuevo: Double;
begin
  paso_rk4(12.5, 3.25, masa, 10.0, 0.0, x_nuevo, v_nuevo);
  verificar_cercano('paso_rk4 con h = 0: conserva x', x_nuevo, 12.5, 0.0, fallos);
  verificar_cercano('paso_rk4 con h = 0: conserva v', v_nuevo, 3.25, 0.0, fallos);
end;

procedure integrar_desde_reposo(
  const beta, h: Double;
  const pasos: LongInt;
  out x, v, error_maximo_v, error_maximo_x, estimacion_maxima_v, estimacion_maxima_x: Double
);
var
  t, x_nuevo, v_nuevo: Double;
  err_v, err_x, est_v, est_x: Double;
  paso: LongInt;
begin
  x := 0.0;
  v := 0.0;
  error_maximo_v := 0.0;
  error_maximo_x := 0.0;
  estimacion_maxima_v := 0.0;
  estimacion_maxima_x := 0.0;

  for paso := 1 to pasos do
  begin
    paso_rk4(x, v, masa, beta, h, x_nuevo, v_nuevo);
    x := x_nuevo;
    v := v_nuevo;
    t := Double(paso) * h;

    err_v := Abs(v - velocidad_analitica(t, masa, beta));
    err_x := Abs(x - distancia_analitica(t, masa, beta));
    est_v := error_rk4_velocidad(t, masa, beta, h);
    est_x := error_rk4_distancia(t, masa, beta, h);

    if err_v > error_maximo_v then error_maximo_v := err_v;
    if err_x > error_maximo_x then error_maximo_x := err_x;
    if est_v > estimacion_maxima_v then estimacion_maxima_v := est_v;
    if est_x > estimacion_maxima_x then estimacion_maxima_x := est_x;
  end;
end;

procedure probar_rk4_contra_analitica(const beta, h: Double; var fallos: LongInt);
var
  x, v, error_maximo_v, error_maximo_x: Double;
  estimacion_maxima_v, estimacion_maxima_x: Double;
  t, v_exacta, x_exacta, redondeo_v, redondeo_x: Double;
  pasos: LongInt;
  etiqueta, tiempo_texto: String;
  fs: TFormatSettings;
begin
  fs := DefaultFormatSettings;
  fs.DecimalSeparator := '.';

  pasos := Round(tiempo_final / h);
  integrar_desde_reposo(beta, h, pasos, x, v, error_maximo_v, error_maximo_x,
                        estimacion_maxima_v, estimacion_maxima_x);

  t := Double(pasos) * h;
  v_exacta := velocidad_analitica(t, masa, beta);
  x_exacta := distancia_analitica(t, masa, beta);

  redondeo_v := redondeo_velocidad(Int64(pasos), masa, beta, h, v_exacta);
  redondeo_x := Double(pasos) * espaciado_double(x_exacta);

  etiqueta := 'rk4, beta = ' + IntToStr(Round(beta));
  tiempo_texto := FloatToStrF(t, ffFixed, 10, 3, fs);

  verificar_cercano(etiqueta + ': v(' + tiempo_texto + ' s)', v, v_exacta,
                    2.0 * error_rk4_velocidad(t, masa, beta, h) + redondeo_v, fallos);
  verificar_cercano(etiqueta + ': x(' + tiempo_texto + ' s)', x, x_exacta,
                    2.0 * error_rk4_distancia(t, masa, beta, h) + redondeo_x, fallos);
  verificar_cercano(etiqueta + ': error maximo de v en [0, ' + tiempo_texto + '] s',
                    error_maximo_v, 0.0, 2.0 * estimacion_maxima_v + redondeo_v, fallos);
  verificar_cercano(etiqueta + ': error maximo de x en [0, ' + tiempo_texto + '] s',
                    error_maximo_x, 0.0, 2.0 * estimacion_maxima_x + redondeo_x, fallos);
end;

procedure probar_orden_rk4(const beta, h: Double; var fallos: LongInt);
var
  x, v, error_x, estimacion_v, estimacion_x: Double;
  error_paso, error_medio_paso, orden: Double;
  pasos: LongInt;
  etiqueta: String;
begin
  pasos := Round(tiempo_final / h);
  integrar_desde_reposo(beta, h, pasos, x, v, error_paso, error_x,
                        estimacion_v, estimacion_x);
  integrar_desde_reposo(beta, h / 2.0, 2 * pasos, x, v, error_medio_paso, error_x,
                        estimacion_v, estimacion_x);

  orden := Ln(error_paso / error_medio_paso) / Ln(2.0);
  etiqueta := 'rk4, beta = ' + IntToStr(Round(beta));
  verificar_cercano(etiqueta + ': orden observado con h y h/2', orden, 4.0, 0.1, fallos);
end;

var
  configuracion: configuracion_numerica;
  fallos, i: LongInt;

begin
  SetExceptionMask([
    exInvalidOp, exDenormalized, exZeroDivide,
    exOverflow, exUnderflow, exPrecision
  ]);

  fallos := 0;
  configuracion := configuracion_por_defecto;

  probar_calcular_derivadas(fallos);
  probar_paso_nulo(fallos);

  for i := 1 to 6 do
    probar_rk4_contra_analitica(betas[i], paso_disenno(masa, betas[i], configuracion), fallos);

  for i := 1 to 2 do
    probar_orden_rk4(betas_orden[i], paso_disenno(masa, betas_orden[i], configuracion), fallos);

  if fallos > 0 then
    Halt(1);
end.

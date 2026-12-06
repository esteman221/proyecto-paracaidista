{ =============================================================================
  Archivo : prueba_simulacion.pas
  Proyecto: Simulacion de caida amortiguada (pruebas de la implementacion en
            Free Pascal)

  Proposito:
    Probar la simulacion de una caida y la localizacion del impacto
    (src/pascal/simulacion.pas):
      - simular_caida con m = 130 kg y H = 1500 m para beta = 0, 1, 10, 100 y
        600 kg/s, con H = 1 mm (impacto dentro del primer paso) y con
        H = 1.5 cm y beta = 2000 kg/s (paso limitado por 0.2 m / beta);
      - contador pasos_rk4 con H = 1 mm;
      - refinar_impacto desde un estado exacto anterior al suelo;
      - caminos de error: refinamiento incompleto, intervalo irreducible,
        limite de pasos, paso temporal invalido, resultado numerico no finito
        y aviso de no convergencia del oraculo.
  ============================================================================= }
program prueba_simulacion;

{$mode objfpc}{$H+}

uses
  Math,
  SysUtils,
  tipos,
  modelo,
  simulacion,
  solucion_analitica,
  aserciones;

const
  masa: Double = 130.0;
  altura: Double = 1500.0;
  betas: array[1..5] of Double = (0.0, 1.0, 10.0, 100.0, 600.0);
  altura_primer_paso: Double = 1.0e-3;
  beta_transitoria: Double = 2000.0;
  altura_transitoria: Double = 0.015;
  beta_refinamiento: Double = 10.0;
  altura_refinamiento: Double = 100.0;
  fraccion_previa: Double = 0.3;

procedure probar_simular_caida(
  const etiqueta: String;
  const altura_caida, beta: Double;
  const configuracion: configuracion_numerica;
  var fallos: LongInt
);
var
  resultado: resultado_caida;
  tiempo, cota_tiempo, cota_distancia, cota_velocidad: Double;
begin
  resultado := simular_caida(masa, altura_caida, beta, configuracion);
  tiempo := tiempo_impacto_analitico(masa, beta, altura_caida);
  cotas_impacto(masa, beta, altura_caida, paso_disenno(masa, beta, configuracion),
                resultado.pasos_rk4, configuracion.tolerancia_tiempo,
                cota_tiempo, cota_distancia, cota_velocidad);

  verificar_cercano(etiqueta + ': oraculo x(T) = H',
                    distancia_analitica(tiempo, masa, beta), altura_caida,
                    4.0 * espaciado_double(altura_caida), fallos);

  verificar_verdadero(etiqueta + ': exito', resultado.exito, fallos);
  verificar_texto(etiqueta + ': motivo', resultado.motivo, 'Impacto localizado', fallos);
  verificar_cercano(etiqueta + ': x = H', resultado.x, altura_caida, cota_distancia, fallos);
  verificar_cercano(etiqueta + ': t frente a la analitica', resultado.t, tiempo,
                    cota_tiempo, fallos);
  verificar_cercano(etiqueta + ': v frente a la analitica', resultado.v,
                    velocidad_analitica(tiempo, masa, beta), cota_velocidad, fallos);
end;

procedure probar_pasos_primer_paso(
  const configuracion: configuracion_numerica;
  var fallos: LongInt
);
const
  pasos_bucle = 1;
  evaluacion_final = 1;
var
  resultado: resultado_caida;
  h, x_paso, v_paso: Double;
  iteraciones_biseccion, pasos_esperados: LongInt;
begin
  h := paso_disenno(masa, 0.0, configuracion);

  paso_rk4(0.0, 0.0, masa, 0.0, h, x_paso, v_paso);
  verificar_verdadero('simular_caida, H = 1 mm, beta = 0: precondicion un paso h alcanza H',
                      x_paso >= altura_primer_paso, fallos);

  iteraciones_biseccion := Ceil(Ln(h / configuracion.tolerancia_tiempo) / Ln(2.0));
  pasos_esperados := pasos_bucle + iteraciones_biseccion + evaluacion_final;

  resultado := simular_caida(masa, altura_primer_paso, 0.0, configuracion);

  verificar_entero('simular_caida, H = 1 mm, beta = 0: pasos de paso_rk4',
                   resultado.pasos_rk4, pasos_esperados, fallos);
end;

procedure estado_previo_al_impacto(
  const h: Double;
  out x, v, dt_exacto, tiempo: Double
);
var
  tiempo_previo: Double;
begin
  tiempo := tiempo_impacto_analitico(masa, beta_refinamiento, altura_refinamiento);
  tiempo_previo := tiempo - fraccion_previa * h;
  dt_exacto := tiempo - tiempo_previo;
  x := distancia_analitica(tiempo_previo, masa, beta_refinamiento);
  v := velocidad_analitica(tiempo_previo, masa, beta_refinamiento);
end;

procedure probar_refinar_impacto(
  const configuracion: configuracion_numerica;
  var fallos: LongInt
);
var
  impacto: resultado_impacto;
  h, x, v, dt_exacto, tiempo, x_paso, v_paso: Double;
  cota_tiempo, cota_distancia, cota_velocidad: Double;
  evaluaciones_esperadas: LongInt;
begin
  h := paso_disenno(masa, beta_refinamiento, configuracion);
  estado_previo_al_impacto(h, x, v, dt_exacto, tiempo);

  paso_rk4(x, v, masa, beta_refinamiento, h, x_paso, v_paso);
  verificar_verdadero('refinar_impacto: precondicion x < H <= x tras un paso h',
                      (x < altura_refinamiento) and (x_paso >= altura_refinamiento), fallos);

  impacto := refinar_impacto(x, v, masa, beta_refinamiento, altura_refinamiento, h,
                             configuracion.tolerancia_tiempo, configuracion.max_refinamientos);

  evaluaciones_esperadas := Ceil(Ln(h / configuracion.tolerancia_tiempo) / Ln(2.0)) + 1;
  cotas_impacto(masa, beta_refinamiento, altura_refinamiento, h,
                Int64(impacto.evaluaciones_rk4), configuracion.tolerancia_tiempo,
                cota_tiempo, cota_distancia, cota_velocidad);

  verificar_verdadero('refinar_impacto: exito', impacto.exito, fallos);
  verificar_texto('refinar_impacto: motivo', impacto.motivo, 'Impacto localizado', fallos);
  verificar_verdadero('refinar_impacto: 0 <= dt <= h',
                      (impacto.dt >= 0.0) and (impacto.dt <= h), fallos);
  verificar_cercano('refinar_impacto: distancia = H', impacto.distancia,
                    altura_refinamiento, cota_distancia, fallos);
  verificar_cercano('refinar_impacto: dt frente a la analitica', impacto.dt, dt_exacto,
                    cota_tiempo, fallos);
  verificar_cercano('refinar_impacto: v frente a la analitica', impacto.velocidad,
                    velocidad_analitica(tiempo, masa, beta_refinamiento), cota_velocidad, fallos);
  verificar_entero('refinar_impacto: evaluaciones de paso_rk4',
                   impacto.evaluaciones_rk4, evaluaciones_esperadas, fallos);
end;

procedure probar_refinamiento_incompleto(
  const configuracion: configuracion_numerica;
  var fallos: LongInt
);
var
  impacto: resultado_impacto;
  h, x, v, dt_exacto, tiempo: Double;
begin
  h := paso_disenno(masa, beta_refinamiento, configuracion);
  estado_previo_al_impacto(h, x, v, dt_exacto, tiempo);

  impacto := refinar_impacto(x, v, masa, beta_refinamiento, altura_refinamiento, h,
                             configuracion.tolerancia_tiempo, 5);

  verificar_verdadero('refinar_impacto, 5 refinamientos: sin exito', not impacto.exito, fallos);
  verificar_texto('refinar_impacto, 5 refinamientos: motivo', impacto.motivo,
                  'Refinamiento incompleto', fallos);
  verificar_entero('refinar_impacto, 5 refinamientos: evaluaciones',
                   impacto.evaluaciones_rk4, 5, fallos);
end;

procedure probar_intervalo_irreducible(
  const configuracion: configuracion_numerica;
  var fallos: LongInt
);
var
  impacto: resultado_impacto;
  h, x, v, dt_exacto, tiempo: Double;
begin
  h := paso_disenno(masa, beta_refinamiento, configuracion);
  estado_previo_al_impacto(h, x, v, dt_exacto, tiempo);

  impacto := refinar_impacto(x, v, masa, beta_refinamiento, altura_refinamiento, h,
                             1.0e-300, configuracion.max_refinamientos);

  verificar_verdadero('refinar_impacto, tolerancia 1e-300 s: sin exito', not impacto.exito, fallos);
  verificar_texto('refinar_impacto, tolerancia 1e-300 s: motivo', impacto.motivo,
                  'No se puede reducir mas el intervalo', fallos);
end;

procedure probar_limite_pasos(
  const configuracion: configuracion_numerica;
  var fallos: LongInt
);
var
  limitada: configuracion_numerica;
  resultado: resultado_caida;
begin
  limitada := configuracion;
  limitada.max_pasos := 10;
  resultado := simular_caida(masa, altura, 0.0, limitada);

  verificar_verdadero('simular_caida, max_pasos = 10: sin exito', not resultado.exito, fallos);
  verificar_texto('simular_caida, max_pasos = 10: motivo', resultado.motivo,
                  'Limite de pasos alcanzado', fallos);
  verificar_entero('simular_caida, max_pasos = 10: pasos de paso_rk4',
                   resultado.pasos_rk4, 10, fallos);
end;

procedure probar_paso_invalido(
  const configuracion: configuracion_numerica;
  var fallos: LongInt
);
var
  sin_paso: configuracion_numerica;
  resultado: resultado_caida;
begin
  sin_paso := configuracion;
  sin_paso.paso_maximo := 0.0;
  resultado := simular_caida(masa, altura, beta_refinamiento, sin_paso);

  verificar_verdadero('simular_caida, paso_maximo = 0: sin exito', not resultado.exito, fallos);
  verificar_texto('simular_caida, paso_maximo = 0: motivo', resultado.motivo,
                  'Paso temporal invalido', fallos);
  verificar_entero('simular_caida, paso_maximo = 0: pasos de paso_rk4',
                   resultado.pasos_rk4, 0, fallos);
end;

procedure probar_resultado_no_finito(
  const configuracion: configuracion_numerica;
  var fallos: LongInt
);
const
  masa_minima: Double = 1.0e-10;
  beta_enorme: Double = 1.0e300;
  altura_no_finita: Double = 1.0;
  tolerancia_amplia: Double = 1.0;
var
  resultado: resultado_caida;
  impacto: resultado_impacto;
  h: Double;
begin
  resultado := simular_caida(masa_minima, altura, beta_enorme, configuracion);
  verificar_verdadero('simular_caida, beta / m desborda: sin exito', not resultado.exito, fallos);
  verificar_texto('simular_caida, beta / m desborda: motivo', resultado.motivo,
                  'Resultado numerico no finito', fallos);
  verificar_entero('simular_caida, beta / m desborda: pasos de paso_rk4',
                   resultado.pasos_rk4, 1, fallos);

  h := configuracion.paso_maximo;
  impacto := refinar_impacto(0.0, 0.0, masa_minima, beta_enorme, altura_no_finita, h,
                             configuracion.tolerancia_tiempo, configuracion.max_refinamientos);
  verificar_verdadero('refinar_impacto, beta / m desborda: sin exito', not impacto.exito, fallos);
  verificar_texto('refinar_impacto, beta / m desborda: motivo', impacto.motivo,
                  'Resultado numerico no finito', fallos);
  verificar_entero('refinar_impacto, beta / m desborda: evaluaciones',
                   impacto.evaluaciones_rk4, 1, fallos);

  impacto := refinar_impacto(0.0, 0.0, masa_minima, beta_enorme, altura_no_finita, h,
                             tolerancia_amplia, configuracion.max_refinamientos);
  verificar_verdadero('refinar_impacto, sin biseccion, no finito: sin exito',
                      not impacto.exito, fallos);
  verificar_texto('refinar_impacto, sin biseccion, no finito: motivo', impacto.motivo,
                  'Resultado numerico no finito', fallos);
  verificar_entero('refinar_impacto, sin biseccion, no finito: evaluaciones',
                   impacto.evaluaciones_rk4, 1, fallos);
end;

procedure probar_oraculo_sin_convergencia(var fallos: LongInt);
begin
  verificar_verdadero('oraculo, beta = 1e-25: sin convergencia devuelve NaN',
                      IsNan(tiempo_impacto_analitico(1.0e4, 1.0e-25, 1.0e-6)), fallos);
end;

var
  configuracion: configuracion_numerica;
  etiqueta: String;
  fallos, i: LongInt;

begin
  SetExceptionMask([
    exInvalidOp, exDenormalized, exZeroDivide,
    exOverflow, exUnderflow, exPrecision
  ]);

  fallos := 0;
  configuracion := configuracion_por_defecto;

  for i := 1 to 5 do
  begin
    etiqueta := 'simular_caida, beta = ' + IntToStr(Round(betas[i]));
    probar_simular_caida(etiqueta, altura, betas[i], configuracion, fallos);
  end;

  probar_simular_caida('simular_caida, H = 1 mm, beta = 0', altura_primer_paso, 0.0,
                       configuracion, fallos);
  probar_pasos_primer_paso(configuracion, fallos);
  probar_simular_caida('simular_caida, H = 1.5 cm, beta = 2000', altura_transitoria,
                       beta_transitoria, configuracion, fallos);

  probar_refinar_impacto(configuracion, fallos);
  probar_refinamiento_incompleto(configuracion, fallos);
  probar_intervalo_irreducible(configuracion, fallos);
  probar_limite_pasos(configuracion, fallos);
  probar_paso_invalido(configuracion, fallos);
  probar_resultado_no_finito(configuracion, fallos);
  probar_oraculo_sin_convergencia(fallos);

  if fallos > 0 then
    Halt(1);
end.

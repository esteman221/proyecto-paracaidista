{ =============================================================================
  Archivo : prueba_busqueda.pas
  Proyecto: Simulacion de caida amortiguada (pruebas de la implementacion en
            Free Pascal)

  Proposito:
    Probar la busqueda automatica de beta (src/pascal/busqueda.pas):
      - caso de estudio (130 kg, 1500 m) y masa del equipo 0 (80 kg);
      - objetivo inalcanzable (0.1 m), alcanzado sin resistencia y bordes de
        viabilidad a 1.1 y 0.9 tolerancias;
      - todos los demas motivos de fallo y contadores pasos_rk4.
  ============================================================================= }
program prueba_busqueda;

{$mode objfpc}{$H+}

uses
  Math,
  constantes,
  tipos,
  simulacion,
  busqueda,
  solucion_analitica,
  aserciones;

const
  masa_caso: Double = 130.0;
  masa_sin_equipo: Double = 80.0;
  altura: Double = 1500.0;
  altura_inalcanzable: Double = 0.1;

procedure probar_busqueda_exitosa(
  const etiqueta: String;
  const masa: Double;
  const configuracion: configuracion_numerica;
  var fallos: LongInt
);
var
  resultado: resultado_busqueda;
  tolerancia, beta_referencia, cota_beta, tiempo: Double;
  cota_tiempo, cota_distancia, cota_velocidad: Double;
begin
  resultado := buscar_beta(masa, altura, velocidad_objetivo, configuracion);

  tolerancia := configuracion.tolerancia_velocidad;
  beta_referencia := masa * gravedad / velocidad_objetivo;
  cota_beta := beta_referencia * tolerancia / (velocidad_objetivo - tolerancia);

  tiempo := tiempo_impacto_analitico(masa, resultado.beta, altura);
  cotas_impacto(masa, resultado.beta, altura, paso_disenno(masa, resultado.beta, configuracion),
                resultado.caida.pasos_rk4, configuracion.tolerancia_tiempo,
                cota_tiempo, cota_distancia, cota_velocidad);

  verificar_verdadero(etiqueta + ': exito', resultado.exito, fallos);
  verificar_texto(etiqueta + ': motivo', resultado.motivo, 'Resistencia encontrada', fallos);
  verificar_verdadero(etiqueta + ': simulacion final exitosa', resultado.caida.exito, fallos);
  verificar_cercano(etiqueta + ': v = objetivo', resultado.caida.v, velocidad_objetivo,
                    tolerancia, fallos);
  verificar_cercano(etiqueta + ': x = H', resultado.caida.x, altura, cota_distancia, fallos);
  verificar_cercano(etiqueta + ': beta = m g / objetivo', resultado.beta, beta_referencia,
                    cota_beta, fallos);
  verificar_cercano(etiqueta + ': t frente a la analitica', resultado.caida.t, tiempo,
                    cota_tiempo, fallos);
  verificar_cercano(etiqueta + ': v frente a la analitica', resultado.caida.v,
                    velocidad_analitica(tiempo, masa, resultado.beta), cota_velocidad, fallos);
end;

procedure probar_inalcanzable(
  const configuracion: configuracion_numerica;
  var fallos: LongInt
);
var
  resultado: resultado_busqueda;
begin
  resultado := buscar_beta(masa_caso, altura_inalcanzable, velocidad_objetivo, configuracion);

  verificar_verdadero('buscar_beta, altura 0.1 m: sin exito', not resultado.exito, fallos);
  verificar_texto('buscar_beta, altura 0.1 m: motivo', resultado.motivo,
                  'Velocidad objetivo inalcanzable', fallos);
  verificar_entero('buscar_beta, altura 0.1 m: simulaciones', resultado.simulaciones, 0, fallos);
end;

procedure probar_sin_resistencia(
  const configuracion: configuracion_numerica;
  var fallos: LongInt
);
var
  resultado: resultado_busqueda;
  altura_limite: Double;
begin
  altura_limite := (velocidad_objetivo * velocidad_objetivo) / (2.0 * gravedad);
  resultado := buscar_beta(masa_caso, altura_limite, velocidad_objetivo, configuracion);

  verificar_verdadero('buscar_beta, H = v^2/(2 g): exito', resultado.exito, fallos);
  verificar_texto('buscar_beta, H = v^2/(2 g): motivo', resultado.motivo,
                  'Objetivo alcanzado sin resistencia', fallos);
  verificar_cercano('buscar_beta, H = v^2/(2 g): beta = 0', resultado.beta, 0.0, 0.0, fallos);
  verificar_cercano('buscar_beta, H = v^2/(2 g): v = objetivo', resultado.caida.v,
                    velocidad_objetivo, configuracion.tolerancia_velocidad, fallos);
  verificar_entero('buscar_beta, H = v^2/(2 g): simulaciones', resultado.simulaciones, 1, fallos);
  verificar_entero('buscar_beta, H = v^2/(2 g): pasos_rk4 = los de la simulacion',
                   resultado.pasos_rk4, resultado.caida.pasos_rk4, fallos);
end;

procedure probar_borde_viabilidad(
  const configuracion: configuracion_numerica;
  var fallos: LongInt
);
var
  resultado: resultado_busqueda;
  tolerancia, velocidad_libre: Double;
begin
  tolerancia := configuracion.tolerancia_velocidad;

  velocidad_libre := velocidad_objetivo - 1.1 * tolerancia;
  resultado := buscar_beta(masa_caso, (velocidad_libre * velocidad_libre) / (2.0 * gravedad),
                           velocidad_objetivo, configuracion);
  verificar_verdadero('buscar_beta, raiz(2 g H) = objetivo - 1.1 tol: sin exito',
                      not resultado.exito, fallos);
  verificar_texto('buscar_beta, raiz(2 g H) = objetivo - 1.1 tol: motivo', resultado.motivo,
                  'Velocidad objetivo inalcanzable', fallos);

  velocidad_libre := velocidad_objetivo - 0.9 * tolerancia;
  resultado := buscar_beta(masa_caso, (velocidad_libre * velocidad_libre) / (2.0 * gravedad),
                           velocidad_objetivo, configuracion);
  verificar_verdadero('buscar_beta, raiz(2 g H) = objetivo - 0.9 tol: exito',
                      resultado.exito, fallos);
  verificar_texto('buscar_beta, raiz(2 g H) = objetivo - 0.9 tol: motivo', resultado.motivo,
                  'Objetivo alcanzado sin resistencia', fallos);
  verificar_cercano('buscar_beta, raiz(2 g H) = objetivo - 0.9 tol: v = objetivo',
                    resultado.caida.v, velocidad_objetivo, tolerancia, fallos);
end;

procedure probar_viabilidad_no_finita(
  const configuracion: configuracion_numerica;
  var fallos: LongInt
);
var
  resultado: resultado_busqueda;
begin
  resultado := buscar_beta(masa_caso, MaxDouble, velocidad_objetivo, configuracion);

  verificar_verdadero('buscar_beta, altura huge: sin exito', not resultado.exito, fallos);
  verificar_texto('buscar_beta, altura huge: motivo', resultado.motivo,
                  'Fallo numerico al comprobar viabilidad', fallos);
  verificar_entero('buscar_beta, altura huge: simulaciones', resultado.simulaciones, 0, fallos);
end;

procedure probar_revisar_precision(
  const configuracion: configuracion_numerica;
  var fallos: LongInt
);
var
  impacto_grueso: configuracion_numerica;
  resultado: resultado_busqueda;
begin
  impacto_grueso := configuracion;
  impacto_grueso.tolerancia_tiempo := 1.0e-2;
  resultado := buscar_beta(masa_caso,
                           (velocidad_objetivo * velocidad_objetivo) / (2.0 * gravedad),
                           velocidad_objetivo, impacto_grueso);

  verificar_verdadero('buscar_beta, tolerancia_tiempo = 1e-2: sin exito',
                      not resultado.exito, fallos);
  verificar_texto('buscar_beta, tolerancia_tiempo = 1e-2: motivo', resultado.motivo,
                  'Revisar precision de la simulacion', fallos);
  verificar_entero('buscar_beta, tolerancia_tiempo = 1e-2: simulaciones',
                   resultado.simulaciones, 1, fallos);
end;

procedure probar_viabilidad_sin_pasos(
  const configuracion: configuracion_numerica;
  var fallos: LongInt
);
var
  sin_pasos: configuracion_numerica;
  resultado: resultado_busqueda;
begin
  sin_pasos := configuracion;
  sin_pasos.max_pasos := 0;
  resultado := buscar_beta(masa_caso,
                           (velocidad_objetivo * velocidad_objetivo) / (2.0 * gravedad),
                           velocidad_objetivo, sin_pasos);

  verificar_verdadero('buscar_beta, H = v^2/(2 g), max_pasos = 0: sin exito',
                      not resultado.exito, fallos);
  verificar_texto('buscar_beta, H = v^2/(2 g), max_pasos = 0: motivo', resultado.motivo,
                  'Limite de pasos alcanzado', fallos);
  verificar_entero('buscar_beta, H = v^2/(2 g), max_pasos = 0: simulaciones',
                   resultado.simulaciones, 1, fallos);
end;

procedure probar_limite_superior_invalido(
  const configuracion: configuracion_numerica;
  var fallos: LongInt
);
const
  masa_enorme: Double = 1.0e308;
var
  resultado: resultado_busqueda;
begin
  resultado := buscar_beta(masa_enorme, altura, velocidad_objetivo, configuracion);

  verificar_verdadero('buscar_beta, masa 1e308: sin exito', not resultado.exito, fallos);
  verificar_texto('buscar_beta, masa 1e308: motivo', resultado.motivo,
                  'Limite superior invalido', fallos);
  verificar_entero('buscar_beta, masa 1e308: simulaciones', resultado.simulaciones, 1, fallos);
end;

procedure probar_sin_encierro(
  const configuracion: configuracion_numerica;
  var fallos: LongInt
);
var
  sin_expansiones: configuracion_numerica;
  resultado: resultado_busqueda;
begin
  sin_expansiones := configuracion;
  sin_expansiones.max_expansiones := 0;
  resultado := buscar_beta(masa_caso, altura, velocidad_objetivo, sin_expansiones);

  verificar_verdadero('buscar_beta, max_expansiones = 0: sin exito', not resultado.exito, fallos);
  verificar_texto('buscar_beta, max_expansiones = 0: motivo', resultado.motivo,
                  'No se pudo encerrar la solucion', fallos);
  verificar_entero('buscar_beta, max_expansiones = 0: simulaciones',
                   resultado.simulaciones, 1, fallos);
end;

procedure probar_limite_iteraciones(
  const configuracion: configuracion_numerica;
  var fallos: LongInt
);
const
  simulaciones_encierro = 4;
var
  una_iteracion: configuracion_numerica;
  resultado: resultado_busqueda;
  caida: resultado_caida;
  betas_simulados: array[1..simulaciones_encierro + 1] of Double;
  pasos_esperados: Int64;
  k: LongInt;
begin
  una_iteracion := configuracion;
  una_iteracion.max_busqueda := 1;
  resultado := buscar_beta(masa_caso, altura, velocidad_objetivo, una_iteracion);

  betas_simulados[1] := masa_caso / tiempo_referencia;
  for k := 2 to simulaciones_encierro do
    betas_simulados[k] := 2.0 * betas_simulados[k - 1];
  betas_simulados[simulaciones_encierro + 1] := betas_simulados[simulaciones_encierro] / 2.0;

  pasos_esperados := 0;
  for k := 1 to simulaciones_encierro + 1 do
  begin
    caida := simular_caida(masa_caso, altura, betas_simulados[k], una_iteracion);
    pasos_esperados := pasos_esperados + caida.pasos_rk4;
  end;

  verificar_verdadero('buscar_beta, max_busqueda = 1: sin exito', not resultado.exito, fallos);
  verificar_texto('buscar_beta, max_busqueda = 1: motivo', resultado.motivo,
                  'Limite de iteraciones de busqueda alcanzado', fallos);
  verificar_entero('buscar_beta, max_busqueda = 1: simulaciones', resultado.simulaciones, 5, fallos);
  verificar_cercano('buscar_beta, max_busqueda = 1: beta = punto medio de [0, 1040]',
                    resultado.beta, 4.0 * masa_caso / tiempo_referencia, 0.0, fallos);
  verificar_entero('buscar_beta, max_busqueda = 1: pasos_rk4 = suma de las simulaciones',
                   resultado.pasos_rk4, pasos_esperados, fallos);
end;

procedure probar_fallo_simulacion(
  const configuracion: configuracion_numerica;
  var fallos: LongInt
);
var
  pocos_pasos: configuracion_numerica;
  resultado: resultado_busqueda;
begin
  pocos_pasos := configuracion;
  pocos_pasos.max_pasos := 10;
  resultado := buscar_beta(masa_caso, altura, velocidad_objetivo, pocos_pasos);

  verificar_verdadero('buscar_beta, max_pasos = 10: sin exito', not resultado.exito, fallos);
  verificar_texto('buscar_beta, max_pasos = 10: motivo', resultado.motivo,
                  'Limite de pasos alcanzado', fallos);
  verificar_entero('buscar_beta, max_pasos = 10: simulaciones', resultado.simulaciones, 1, fallos);
end;

var
  configuracion: configuracion_numerica;
  fallos: LongInt;

begin
  SetExceptionMask([
    exInvalidOp, exDenormalized, exZeroDivide,
    exOverflow, exUnderflow, exPrecision
  ]);

  fallos := 0;
  configuracion := configuracion_por_defecto;

  probar_busqueda_exitosa('buscar_beta, caso de estudio', masa_caso, configuracion, fallos);
  probar_busqueda_exitosa('buscar_beta, masa del equipo 0', masa_sin_equipo, configuracion, fallos);
  probar_inalcanzable(configuracion, fallos);
  probar_sin_resistencia(configuracion, fallos);
  probar_borde_viabilidad(configuracion, fallos);
  probar_viabilidad_no_finita(configuracion, fallos);
  probar_revisar_precision(configuracion, fallos);
  probar_viabilidad_sin_pasos(configuracion, fallos);
  probar_limite_superior_invalido(configuracion, fallos);
  probar_sin_encierro(configuracion, fallos);
  probar_limite_iteraciones(configuracion, fallos);
  probar_fallo_simulacion(configuracion, fallos);

  if fallos > 0 then
    Halt(1);
end.

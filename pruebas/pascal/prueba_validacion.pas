{ =============================================================================
  Archivo : prueba_validacion.pas
  Proyecto: Simulacion de caida amortiguada (pruebas de la implementacion en
            Free Pascal)

  Proposito:
    Probar la validacion de las entradas sin pasar por la consola:
      - validar_datos (src/pascal/validacion.pas): rechazo de signos,
        valores no finitos y suma que desborda; aceptacion de equipo 0 y caso
        de estudio;
      - convertir_texto_a_real (src/pascal/entrada_salida.pas): textos
        aceptados (incluyendo tabuladores, exponentes e/d e Inf) y rechazados.
  ============================================================================= }
program prueba_validacion;

{$mode objfpc}{$H+}

uses
  Math,
  validacion,
  entrada_salida,
  aserciones;

const
  motivo_signos = 'Persona y altura deben ser positivas; equipo no negativo';
  motivo_finitos = 'Los valores deben ser finitos';
  motivo_suma = 'La suma de masas no es finita';
  motivo_validos = 'Datos validos';

  persona: Double = 80.0;
  equipo: Double = 50.0;
  altura: Double = 1500.0;
  masa_enorme: Double = 1.0e308;

procedure probar_rechazo(
  const caso: String;
  const masa_persona, masa_equipo, altura_salto: Double;
  const motivo_esperado: String;
  var fallos: LongInt
);
var
  valido: Boolean;
  motivo: String;
  masa_total: Double;
begin
  validar_datos(masa_persona, masa_equipo, altura_salto, valido, motivo, masa_total);
  verificar_verdadero('validar_datos, ' + caso + ': rechazado', not valido, fallos);
  verificar_texto('validar_datos, ' + caso + ': motivo', motivo, motivo_esperado, fallos);
end;

procedure probar_aceptacion(
  const caso: String;
  const masa_persona, masa_equipo, altura_salto, masa_esperada: Double;
  var fallos: LongInt
);
var
  valido: Boolean;
  motivo: String;
  masa_total: Double;
begin
  validar_datos(masa_persona, masa_equipo, altura_salto, valido, motivo, masa_total);
  verificar_verdadero('validar_datos, ' + caso + ': valido', valido, fallos);
  verificar_texto('validar_datos, ' + caso + ': motivo', motivo, motivo_validos, fallos);
  verificar_cercano('validar_datos, ' + caso + ': masa total', masa_total,
                    masa_esperada, 0.0, fallos);
end;

procedure probar_conversion_aceptada(
  const caso, texto: String;
  const esperado: Double;
  var fallos: LongInt
);
var
  valor: Double;
  correcto: Boolean;
begin
  convertir_texto_a_real(texto, valor, correcto);
  verificar_verdadero('convertir_texto_a_real, ' + caso + ': aceptado', correcto, fallos);
  verificar_cercano('convertir_texto_a_real, ' + caso + ': valor', valor, esperado, 0.0, fallos);
end;

procedure probar_conversion_infinito(var fallos: LongInt);
var
  valor: Double;
  correcto: Boolean;
begin
  convertir_texto_a_real('Inf', valor, correcto);
  verificar_verdadero('convertir_texto_a_real, "Inf": aceptado', correcto, fallos);
  verificar_verdadero('convertir_texto_a_real, "Inf": valor infinito positivo',
                      IsInfinite(valor) and (valor > 0.0), fallos);
end;

procedure probar_conversion_rechazada(
  const caso, texto: String;
  var fallos: LongInt
);
var
  valor: Double;
  correcto: Boolean;
begin
  convertir_texto_a_real(texto, valor, correcto);
  verificar_verdadero('convertir_texto_a_real, ' + caso + ': rechazado', not correcto, fallos);
  verificar_cercano('convertir_texto_a_real, ' + caso + ': valor 0', valor, 0.0, 0.0, fallos);
end;

var
  fallos: LongInt;

begin
  SetExceptionMask([
    exInvalidOp, exDenormalized, exZeroDivide,
    exOverflow, exUnderflow, exPrecision
  ]);

  fallos := 0;

  { Signos (seccion 2). }
  probar_rechazo('masa de la persona 0', 0.0, equipo, altura, motivo_signos, fallos);
  probar_rechazo('masa de la persona -1', -1.0, equipo, altura, motivo_signos, fallos);
  probar_rechazo('altura 0', persona, equipo, 0.0, motivo_signos, fallos);
  probar_rechazo('altura -1', persona, equipo, -1.0, motivo_signos, fallos);
  probar_rechazo('masa del equipo -1', persona, -1.0, altura, motivo_signos, fallos);

  { Finitud (seccion 2). }
  probar_rechazo('masa de la persona Inf', Infinity, equipo, altura, motivo_finitos, fallos);
  probar_rechazo('masa del equipo -Inf', persona, NegInfinity, altura, motivo_finitos, fallos);
  probar_rechazo('altura Inf', persona, equipo, Infinity, motivo_finitos, fallos);
  probar_rechazo('masa de la persona NaN', NaN, equipo, altura, motivo_finitos, fallos);
  probar_rechazo('masa del equipo NaN', persona, NaN, altura, motivo_finitos, fallos);
  probar_rechazo('altura NaN', persona, equipo, NaN, motivo_finitos, fallos);
  probar_rechazo('masas 1e308 + 1e308', masa_enorme, masa_enorme, altura, motivo_suma, fallos);

  { Datos validos. }
  probar_aceptacion('masa del equipo 0', persona, 0.0, altura, persona, fallos);
  probar_aceptacion('caso de estudio', persona, equipo, altura, persona + equipo, fallos);

  { Conversion de texto: textos que son un unico numero. }
  probar_conversion_aceptada('"80"', '80', 80.0, fallos);
  probar_conversion_aceptada('"  80  "', '  80  ', 80.0, fallos);
  probar_conversion_aceptada('80 entre tabuladores', #9 + '80' + #9, 80.0, fallos);
  probar_conversion_aceptada('"1.5e3"', '1.5e3', 1500.0, fallos);
  probar_conversion_aceptada('"1d3"', '1d3', 1000.0, fallos);
  probar_conversion_aceptada('".5"', '.5', 0.5, fallos);
  probar_conversion_aceptada('"+80"', '+80', 80.0, fallos);
  probar_conversion_aceptada('"1e-5"', '1e-5', 1.0e-5, fallos);
  probar_conversion_infinito(fallos);

  { Conversion de texto: textos que no son un unico numero. }
  probar_conversion_rechazada('"abc"', 'abc', fallos);
  probar_conversion_rechazada('""', '', fallos);
  probar_conversion_rechazada('"80 abc"', '80 abc', fallos);
  probar_conversion_rechazada('"80,5"', '80,5', fallos);
  probar_conversion_rechazada('"3*5"', '3*5', fallos);
  probar_conversion_rechazada('"80+5"', '80+5', fallos);
  probar_conversion_rechazada('"1e"', '1e', fallos);
  probar_conversion_rechazada('"--5"', '--5', fallos);

  if fallos > 0 then
    Halt(1);
end.

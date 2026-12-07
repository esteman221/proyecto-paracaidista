{ =============================================================================
  Archivo : demo_latencia.pas
  Proyecto: Simulacion de caida amortiguada (demo de la pregunta de
            investigacion en Free Pascal)

  Proposito:
    Responder, con la implementacion en Pascal, la pregunta de investigacion
    (investigacion/README.md): encontrar con el algoritmo el beta con el que
    una persona de 80 kg con 50 kg de equipo, desde 1500 m, llega al suelo a
    unos 8 km/h, y medir la latencia de esa busqueda en milisegundos.

    Reutiliza las unidades de src/pascal/ sin copiarlas: buscar_beta,
    validar_datos, convertir_texto_a_real, mostrar_error, constantes y tipos.
    Solo se mide la llamada a buscar_beta tras 1 llamada de calentamiento.

  Uso:
    demo_latencia [masa_persona [masa_equipo [altura [repeticiones]]]]
    Valores por defecto: 80 kg, 50 kg, 1500 m y 30 repeticiones.

  Salida:
    Lineas "clave = valor" y al final un bloque CSV "repeticion,ms".
    Codigo de salida: 0 si la medicion se completo y todas las repeticiones
    dieron el mismo resultado; 1 en cualquier otro caso.
  ============================================================================= }
program demo_latencia;

{$mode objfpc}{$H+}{$J-}

uses
  {$IFDEF WINDOWS}
  Windows,
  {$ELSE}
  Linux, BaseUnix,
  {$ENDIF}
  Math,
  SysUtils,
  constantes,
  tipos,
  validacion,
  entrada_salida,
  busqueda,
  estadisticas;

const
  nombres_argumentos: array[1..4] of String = (
    'masa_persona', 'masa_equipo', 'altura', 'repeticiones'
  );
  valores_defecto: array[1..4] of String = (
    '80', '50', '1500', '30'
  );
  argumento_repeticiones = 4;
  maximo_repeticiones = 1000000;
  largo_argumento = 256;

{ -----------------------------------------------------------------------------
  obtener_tasa_reloj / leer_reloj
    Reloj monotonico de alta resolucion en cuentas de 64 bits:
    - Windows: QueryPerformanceFrequency / QueryPerformanceCounter.
    - Linux  : clock_gettime(CLOCK_MONOTONIC) en nanosegundos.
  ----------------------------------------------------------------------------- }
function obtener_tasa_reloj: Int64;
{$IFDEF WINDOWS}
var
  freq: Int64;
begin
  freq := 0;
  if QueryPerformanceFrequency(freq) then
    obtener_tasa_reloj := freq
  else
    obtener_tasa_reloj := 0;
end;
{$ELSE}
begin
  obtener_tasa_reloj := 1000000000;
end;
{$ENDIF}

function leer_reloj: Int64;
{$IFDEF WINDOWS}
var
  cuenta: Int64;
begin
  cuenta := 0;
  QueryPerformanceCounter(cuenta);
  leer_reloj := cuenta;
end;
{$ELSE}
var
  ts: TTimeSpec;
begin
  clock_gettime(CLOCK_MONOTONIC, @ts);
  leer_reloj := Int64(ts.tv_sec) * 1000000000 + Int64(ts.tv_nsec);
end;
{$ENDIF}

{ -----------------------------------------------------------------------------
  es_entero_en_rango

  Proposito:
    Decidir si un Double representa exactamente un entero en [inferior, superior].
  Entradas:
    valor : numero real convertido; inferior, superior : limites enteros.
  Salida:
    Verdadero solo si valor es finito, esta en el rango y no tiene parte fraccionaria.
  ----------------------------------------------------------------------------- }
function es_entero_en_rango(const valor: Double; const inferior, superior: LongInt): Boolean;
var
  aceptado: Boolean;
begin
  aceptado := (not IsNan(valor)) and (not IsInfinite(valor));
  if aceptado then
    aceptado := (valor >= Double(inferior)) and (valor <= Double(superior));
  if aceptado then
    aceptado := not (Abs(valor - Int(valor)) > 0.0);
  es_entero_en_rango := aceptado;
end;

{ -----------------------------------------------------------------------------
  leer_argumentos

  Proposito:
    Leer y convertir los argumentos opcionales de la linea de comandos
    (masa_persona, masa_equipo, altura, repeticiones), usando valores por
    defecto para los ausentes.
  Salidas:
    masa_persona, masa_equipo (kg), altura (m), repeticiones (entero),
    correctos (Boolean) y mensaje de error si correctos es falso.
  ----------------------------------------------------------------------------- }
procedure leer_argumentos(
  out masa_persona, masa_equipo, altura: Double;
  out repeticiones: LongInt;
  out correctos: Boolean;
  out mensaje: String
);
var
  valores: array[1..4] of Double;
  texto: String;
  cantidad, posicion: LongInt;
  convertido: Boolean;
begin
  for posicion := 1 to 4 do
    valores[posicion] := 0.0;
  repeticiones := 0;
  correctos := True;
  mensaje := '';

  cantidad := ParamCount;

  if cantidad > 4 then
  begin
    correctos := False;
    mensaje := 'Se recibieron ' + IntToStr(cantidad)
               + ' argumentos; se aceptan como maximo 4';
  end;

  posicion := 1;
  while correctos and (posicion <= 4) do
  begin
    if posicion <= cantidad then
      texto := ParamStr(posicion)
    else
      texto := valores_defecto[posicion];

    if Length(texto) > largo_argumento then
    begin
      correctos := False;
      mensaje := 'El argumento ' + nombres_argumentos[posicion]
                 + ' es demasiado largo (a lo sumo '
                 + IntToStr(largo_argumento) + ' caracteres)';
    end
    else
    begin
      convertir_texto_a_real(texto, valores[posicion], convertido);
      if not convertido then
      begin
        correctos := False;
        mensaje := 'El argumento ' + nombres_argumentos[posicion]
                   + ' no es un numero: "' + Trim(texto) + '"';
      end;
    end;

    Inc(posicion);
  end;

  if correctos then
  begin
    if es_entero_en_rango(valores[argumento_repeticiones], 1, maximo_repeticiones) then
      repeticiones := Round(valores[argumento_repeticiones])
    else
    begin
      correctos := False;
      mensaje := 'repeticiones debe ser un entero entre 1 y ' + IntToStr(maximo_repeticiones);
    end;
  end;

  masa_persona := valores[1];
  masa_equipo := valores[2];
  altura := valores[3];
end;

{ -----------------------------------------------------------------------------
  reales_identicos
    Compara dos valores Double bit a bit mediante su representacion de 64 bits.
  ----------------------------------------------------------------------------- }
function reales_identicos(const a, b: Double): Boolean;
var
  bits_a, bits_b: QWord;
begin
  bits_a := 0;
  bits_b := 0;
  Move(a, bits_a, SizeOf(Double));
  Move(b, bits_b, SizeOf(Double));
  reales_identicos := bits_a = bits_b;
end;

{ -----------------------------------------------------------------------------
  resultados_identicos
    Comprueba si dos registros resultado_busqueda coinciden en todos sus campos.
  ----------------------------------------------------------------------------- }
function resultados_identicos(const a, b: resultado_busqueda): Boolean;
begin
  resultados_identicos := (a.exito = b.exito)
                          and (a.motivo = b.motivo)
                          and reales_identicos(a.beta, b.beta)
                          and reales_identicos(a.caida.t, b.caida.t)
                          and reales_identicos(a.caida.x, b.caida.x)
                          and reales_identicos(a.caida.v, b.caida.v)
                          and (a.caida.pasos_rk4 = b.caida.pasos_rk4)
                          and (a.simulaciones = b.simulaciones)
                          and (a.pasos_rk4 = b.pasos_rk4);
end;

{ -----------------------------------------------------------------------------
  medir_latencia

  Proposito:
    Ejecutar buscar_beta N veces midiendo cada llamada por separado en ms y
    contar cuantas repeticiones difieren de la referencia de calentamiento.
  Entradas:
    masa (kg), altura (m), objetivo (m/s), configuracion, referencia y tasa
    del reloj (cuentas/s).
  Salidas:
    tiempos_ms (arreglo de tiempos en ms) y distintas (contador de diferencias).
  ----------------------------------------------------------------------------- }
procedure medir_latencia(
  const masa, altura, objetivo: Double;
  const configuracion: configuracion_numerica;
  const referencia: resultado_busqueda;
  const tasa: Int64;
  var tiempos_ms: arreglo_reales;
  out distintas: LongInt
);
var
  resultado: resultado_busqueda;
  inicio, fin: Int64;
  i, n: LongInt;
begin
  distintas := 0;
  n := Length(tiempos_ms);

  for i := 0 to n - 1 do
  begin
    inicio := leer_reloj;
    resultado := buscar_beta(masa, altura, objetivo, configuracion);
    fin := leer_reloj;

    tiempos_ms[i] := Double(fin - inicio) * 1000.0 / Double(tasa);

    if not resultados_identicos(resultado, referencia) then
      Inc(distintas);
  end;
end;

{ -----------------------------------------------------------------------------
  formatear_real / escribir_texto / escribir_real / escribir_entero
    Auxiliares de formato ASCII ("clave = valor") independientes de la
    configuracion regional del sistema.
  ----------------------------------------------------------------------------- }
function formatear_real(const valor: Double; const decimales: LongInt): String;
var
  fs: TFormatSettings;
  es_finito_val, formato_fijo: Boolean;
begin
  fs := DefaultFormatSettings;
  fs.DecimalSeparator := '.';

  es_finito_val := (not IsNan(valor)) and (not IsInfinite(valor));
  formato_fijo := es_finito_val
                  and (((Abs(valor) >= 1.0e-3) and (Abs(valor) < 1.0e12))
                       or (Abs(valor) <= 0.0));

  if formato_fijo then
    formatear_real := FloatToStrF(valor, ffFixed, 20, decimales, fs)
  else if es_finito_val then
    formatear_real := FloatToStrF(valor, ffExponent, decimales + 1, 3, fs)
  else if IsNan(valor) then
    formatear_real := 'NaN'
  else if valor > 0.0 then
    formatear_real := 'Inf'
  else
    formatear_real := '-Inf';
end;

procedure escribir_texto(const clave, valor: String);
var
  alineada: String;
begin
  if Length(clave) < 26 then
    alineada := clave + StringOfChar(' ', 26 - Length(clave))
  else
    alineada := clave;
  WriteLn(Output, alineada, ' = ', valor);
end;

procedure escribir_real(const clave: String; const valor: Double; const decimales: LongInt);
begin
  escribir_texto(clave, formatear_real(valor, decimales));
end;

procedure escribir_entero(const clave: String; const valor: Int64);
begin
  escribir_texto(clave, IntToStr(valor));
end;

{ -----------------------------------------------------------------------------
  mostrar_caso / mostrar_resultado / mostrar_medicion / mostrar_uso
    Presentan en salida estandar el encabezado, resultado de calentamiento,
    estadisticas y bloque CSV; mostrar_uso escribe la ayuda en StdErr.
  ----------------------------------------------------------------------------- }
procedure mostrar_caso(
  const masa_persona, masa_equipo, masa_total, altura, objetivo: Double;
  const configuracion: configuracion_numerica
);
begin
  WriteLn(Output, '# Demo de latencia de buscar_beta (Free Pascal)');
  escribir_texto('compilador', 'Free Pascal ' + {$I %FPCVERSION%}
                 + ' (' + {$I %FPCTARGETCPU%} + '-' + {$I %FPCTARGETOS%} + ')');
  WriteLn(Output, '');
  WriteLn(Output, '# Datos del caso');
  escribir_real('masa_persona_kg', masa_persona, 6);
  escribir_real('masa_equipo_kg', masa_equipo, 6);
  escribir_real('masa_total_kg', masa_total, 6);
  escribir_real('altura_m', altura, 6);
  escribir_real('objetivo_m_s', objetivo, 12);
  escribir_real('objetivo_km_h', objetivo * factor_kmh, 6);
  escribir_real('tolerancia_velocidad_m_s', configuracion.tolerancia_velocidad, 6);
  escribir_real('tolerancia_tiempo_s', configuracion.tolerancia_tiempo, 6);
end;

procedure mostrar_resultado(
  const resultado: resultado_busqueda;
  const objetivo: Double
);
var
  exito_texto: String;
begin
  if resultado.exito then
    exito_texto := 'si'
  else
    exito_texto := 'no';

  WriteLn(Output, '');
  WriteLn(Output, '# Resultado de la busqueda (llamada de calentamiento)');
  escribir_texto('exito', exito_texto);
  escribir_texto('motivo', resultado.motivo);
  escribir_real('beta_kg_s', resultado.beta, 9);
  escribir_real('tiempo_s', resultado.caida.t, 9);
  escribir_real('distancia_m', resultado.caida.x, 9);
  escribir_real('velocidad_m_s', resultado.caida.v, 12);
  escribir_real('velocidad_km_h', resultado.caida.v * factor_kmh, 9);
  escribir_real('diferencia_velocidad_m_s', resultado.caida.v - objetivo, 6);
  escribir_entero('simulaciones', resultado.simulaciones);
  escribir_entero('pasos_rk4', resultado.pasos_rk4);
end;

procedure mostrar_medicion(
  const tiempos_ms: arreglo_reales;
  const tasa: Int64;
  const distintas: LongInt
);
var
  identicas_texto: String;
  i, n: LongInt;
begin
  if distintas = 0 then
    identicas_texto := 'si'
  else
    identicas_texto := 'no';

  n := Length(tiempos_ms);

  WriteLn(Output, '');
  WriteLn(Output, '# Medicion (solo la llamada a buscar_beta; 1 llamada de calentamiento sin medir)');
  escribir_entero('repeticiones', n);
  escribir_entero('tasa_reloj_cuentas_s', tasa);
  escribir_real('resolucion_reloj_ms', 1000.0 / Double(tasa), 6);
  escribir_texto('repeticiones_identicas', identicas_texto);
  escribir_entero('repeticiones_distintas', distintas);

  WriteLn(Output, '');
  WriteLn(Output, '# Latencia de buscar_beta, en ms');
  escribir_real('latencia_promedio_ms', media(tiempos_ms), 6);
  escribir_real('latencia_minima_ms', minimo(tiempos_ms), 6);
  escribir_real('latencia_mediana_ms', mediana(tiempos_ms), 6);
  escribir_real('latencia_maxima_ms', maximo(tiempos_ms), 6);
  escribir_real('latencia_desviacion_ms', desviacion_estandar(tiempos_ms), 6);

  WriteLn(Output, '');
  WriteLn(Output, '# Tiempos por repeticion (CSV)');
  WriteLn(Output, 'repeticion,ms');
  for i := 0 to n - 1 do
    WriteLn(Output, IntToStr(i + 1), ',', formatear_real(tiempos_ms[i], 6));
end;

procedure mostrar_uso;
begin
  WriteLn(StdErr, 'Uso: demo_latencia [masa_persona [masa_equipo [altura [repeticiones]]]]');
  WriteLn(StdErr, '  masa_persona : masa del paracaidista en kg, mayor que 0 (por defecto ',
          valores_defecto[1], ')');
  WriteLn(StdErr, '  masa_equipo  : masa del equipo en kg, 0 o mayor (por defecto ',
          valores_defecto[2], ')');
  WriteLn(StdErr, '  altura       : altura del salto en m, mayor que 0 (por defecto ',
          valores_defecto[3], ')');
  WriteLn(StdErr, '  repeticiones : busquedas medidas, entero de 1 a ', maximo_repeticiones,
          ' (por defecto ', valores_defecto[argumento_repeticiones], ')');
  WriteLn(StdErr, 'Los numeros usan punto decimal. Ejemplo: demo_latencia 80 50 1500 30');
end;

var
  configuracion: configuracion_numerica;
  objetivo: Double;
  masa_persona, masa_equipo, altura, masa_total: Double;
  repeticiones, distintas: LongInt;
  argumentos_correctos, valido, programa_correcto: Boolean;
  mensaje, motivo: String;
  tasa: Int64;
  referencia: resultado_busqueda;
  tiempos_ms: arreglo_reales;

begin
  SetExceptionMask([
    exInvalidOp, exDenormalized, exZeroDivide,
    exOverflow, exUnderflow, exPrecision
  ]);

  configuracion := configuracion_por_defecto;
  objetivo := velocidad_objetivo;
  programa_correcto := False;

  leer_argumentos(masa_persona, masa_equipo, altura, repeticiones,
                  argumentos_correctos, mensaje);

  if argumentos_correctos then
  begin
    validar_datos(masa_persona, masa_equipo, altura, valido, motivo, masa_total);

    if valido then
    begin
      tasa := obtener_tasa_reloj;

      if tasa > 0 then
      begin
        { Calentamiento sin medir. }
        referencia := buscar_beta(masa_total, altura, objetivo, configuracion);

        mostrar_caso(masa_persona, masa_equipo, masa_total, altura, objetivo, configuracion);
        mostrar_resultado(referencia, objetivo);

        if referencia.exito then
        begin
          SetLength(tiempos_ms, repeticiones);
          medir_latencia(masa_total, altura, objetivo, configuracion,
                         referencia, tasa, tiempos_ms, distintas);
          mostrar_medicion(tiempos_ms, tasa, distintas);

          programa_correcto := distintas = 0;

          if not programa_correcto then
            mostrar_error('Las repeticiones no dieron todas el mismo resultado');
        end
        else
          mostrar_error('La busqueda de beta fallo (' + referencia.motivo
                        + '); no se mide la latencia');
      end
      else
        mostrar_error('El sistema no ofrece un reloj de alta resolucion');
    end
    else
    begin
      mostrar_error(motivo);
      mostrar_uso;
    end;
  end
  else
  begin
    mostrar_error(mensaje);
    mostrar_uso;
  end;

  if not programa_correcto then
  begin
    Flush(Output);
    Flush(StdErr);
    ExitCode := 1;
  end;
end.

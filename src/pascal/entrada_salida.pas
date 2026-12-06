{ =============================================================================
  Archivo : entrada_salida.pas
  Proyecto: Simulacion de caida amortiguada (implementacion en Free Pascal)

  Proposito:
    Reunir toda la comunicacion con la consola: solicitar y leer los datos
    del usuario, convertir el texto leido en numeros reales y presentar los
    resultados o la causa de un error.

  Relacion con el diseno (docs/disenno-algoritmo.md):
    - Seccion 2 "Entradas del usuario": masa de la persona, masa del equipo y
      altura, que deben ser numericas.
    - Seccion 3 "Resultados" y seccion 5: mostrar_resultados recibe beta y el
      resultado de la caida.
    - Seccion 5: leer_datos devuelve las masas, la altura y el indicador de
      lectura valida.
    - Diagrama docs/diagramas/07-entrada-datos.svg, parte leer_datos.
    - Diagrama docs/diagramas/08-mostrar-resultados.svg.
    - Diagrama docs/diagramas/01-main.svg: los bloques "Mostrar error de
      lectura", "Mostrar causa de datos invalidos" y "Mostrar motivo del
      fallo de busqueda" se implementan con mostrar_error.
    - Seccion 11: el nucleo numerico (modelo, simulacion, busqueda) y la
      validacion no dependen de esta unidad; solo el programa principal la
      usa. Asi las funciones matematicas no leen ni imprimen datos.
  ============================================================================= }
unit entrada_salida;

{$mode objfpc}{$H+}

interface

uses
  tipos;

{ Convierte un texto completo a Double siguiendo las reglas estrictas del
  proyecto (punto decimal, exponente e/E/d/D, Inf/Infinity/NaN). Publica para
  las pruebas unitarias y el demo de latencia. }
procedure convertir_texto_a_real(
  const texto: String;
  out valor: Double;
  out correcto: Boolean
);

{ Solicita y lee masa_persona (kg), masa_equipo (kg) y altura (m) por consola. }
procedure leer_datos(
  out masa_persona, masa_equipo, altura: Double;
  out lectura_correcta: Boolean
);

{ Presenta en consola beta, tiempo, distancia y velocidad (m/s y km/h). }
procedure mostrar_resultados(
  const beta: Double;
  const resultado: resultado_caida
);

{ Presenta "Error: <mensaje>" en la salida de errores estandar (StdErr). }
procedure mostrar_error(const mensaje: String);

implementation

uses
  Math,
  SysUtils,
  constantes;

const
  { Largo maximo de una linea capturada. Una linea de este largo o mayor se
    rechaza para no aceptar una entrada recortada. }
  largo_entrada = 256;

{ -----------------------------------------------------------------------------
  recortar_espacios_y_tabs (auxiliar privada)

  Proposito:
    Eliminar espacios (' ') y tabuladores (#9) al principio y al final de un
    texto, sin alterar los caracteres internos.
  ----------------------------------------------------------------------------- }
function recortar_espacios_y_tabs(const texto: String): String;
var
  inicio, fin: LongInt;
begin
  inicio := 1;
  fin := Length(texto);

  while (inicio <= fin) and ((texto[inicio] = ' ') or (texto[inicio] = #9)) do
    Inc(inicio);

  while (fin >= inicio) and ((texto[fin] = ' ') or (texto[fin] = #9)) do
    Dec(fin);

  if inicio <= fin then
    recortar_espacios_y_tabs := Copy(texto, inicio, fin - inicio + 1)
  else
    recortar_espacios_y_tabs := '';
end;

{ -----------------------------------------------------------------------------
  convertir_texto_a_real (diagrama 07: "Intentar convertir cada entrada
  completa a un numero")

  Proposito:
    Convertir un texto en un numero real Double solo si TODO el texto
    representa un unico numero valido. Se usa un analizador sintactico
    estricto independiente de la configuracion regional del sistema:
      - Se ignoran espacios y tabuladores al principio y al final.
      - El separador decimal es exclusivamente el punto ('.').
      - Se admite notacion cientifica con 'e', 'E', 'd' o 'D'.
      - Se admiten "Inf", "Infinity" y "NaN" (con o sin signo, sin distinguir
        mayusculas) y numeros que desbordan a infinito (como "1e999") o se
        redondean a cero (como "1e-999"), para que validar_datos aplique las
        reglas de finitud y signo con los mensajes del diseno.
      - Se rechazan textos vacios, varios valores en una linea, comas
        decimales ("80,5") o caracteres extra ("80 abc", "80-5", "1.5q3").

  Entradas:
    texto : texto capturado de la consola o de argumentos.

  Salidas:
    valor    : numero leido; vale 0.0 cuando la conversion falla.
    correcto : verdadero solo si el texto completo es un numero valido.

  Precondiciones:
    Ninguna; cualquier texto es aceptado como entrada.
  ----------------------------------------------------------------------------- }
procedure convertir_texto_a_real(
  const texto: String;
  out valor: Double;
  out correcto: Boolean
);
var
  limpio, minusculas, normalizado: String;
  pos_actual, largo, codigo: LongInt;
  orden_mantisa, valor_exp, orden_total: Int64;
  negativo, signo_exp_negativo: Boolean;
  tiene_digitos_mantisa, tiene_digito_no_cero: Boolean;
  tiene_punto, tiene_exponente, tiene_digitos_exp: Boolean;
  sintaxis_valida: Boolean;
  ch: Char;
  leido: Double;
begin
  valor := 0.0;
  correcto := False;

  limpio := recortar_espacios_y_tabs(texto);
  largo := Length(limpio);

  if largo > 0 then
  begin
    minusculas := LowerCase(limpio);

    { Caso 1: literales IEEE especiales (Inf, Infinity, NaN, con o sin signo). }
    if (minusculas = 'inf') or (minusculas = '+inf')
       or (minusculas = 'infinity') or (minusculas = '+infinity') then
    begin
      valor := Infinity;
      correcto := True;
    end
    else if (minusculas = '-inf') or (minusculas = '-infinity') then
    begin
      valor := NegInfinity;
      correcto := True;
    end
    else if (minusculas = 'nan') or (minusculas = '+nan') or (minusculas = '-nan') then
    begin
      valor := NaN;
      correcto := True;
    end
    else
    begin
      { Caso 2: numero real en formato decimal o cientifico. }
      pos_actual := 1;
      orden_mantisa := 0;
      valor_exp := 0;
      negativo := False;
      signo_exp_negativo := False;
      tiene_digitos_mantisa := False;
      tiene_digito_no_cero := False;
      tiene_punto := False;
      tiene_exponente := False;
      tiene_digitos_exp := False;
      sintaxis_valida := True;

      { Signo inicial opcional. }
      if (limpio[pos_actual] = '+') or (limpio[pos_actual] = '-') then
      begin
        negativo := (limpio[pos_actual] = '-');
        Inc(pos_actual);
      end;

      { Mantisa: digitos y a lo sumo un punto decimal. Se calcula ademas el
        orden de magnitud de la mantisa (potencia de 10 del primer digito no
        cero) para distinguir con exactitud desbordamiento de subdesbordamiento
        si Val falla sobre una sintaxis valida. }
      while (pos_actual <= largo) and sintaxis_valida and (not tiene_exponente) do
      begin
        ch := limpio[pos_actual];
        if (ch >= '0') and (ch <= '9') then
        begin
          tiene_digitos_mantisa := True;
          if not tiene_punto then
          begin
            if tiene_digito_no_cero then
              Inc(orden_mantisa)
            else if ch <> '0' then
            begin
              tiene_digito_no_cero := True;
              orden_mantisa := 0;
            end;
          end
          else if not tiene_digito_no_cero then
          begin
            Dec(orden_mantisa);
            if ch <> '0' then
              tiene_digito_no_cero := True;
          end;
          Inc(pos_actual);
        end
        else if (ch = '.') and (not tiene_punto) then
        begin
          tiene_punto := True;
          Inc(pos_actual);
        end
        else if (ch = 'e') or (ch = 'E') or (ch = 'd') or (ch = 'D') then
        begin
          tiene_exponente := True;
          Inc(pos_actual);
        end
        else
          sintaxis_valida := False;
      end;

      { Exponente opcional: signo opcional seguido de uno o mas digitos. }
      if sintaxis_valida and tiene_exponente then
      begin
        if (pos_actual <= largo)
           and ((limpio[pos_actual] = '+') or (limpio[pos_actual] = '-')) then
        begin
          signo_exp_negativo := (limpio[pos_actual] = '-');
          Inc(pos_actual);
        end;

        while (pos_actual <= largo) and sintaxis_valida do
        begin
          ch := limpio[pos_actual];
          if (ch >= '0') and (ch <= '9') then
          begin
            tiene_digitos_exp := True;
            if valor_exp < 1000000 then
              valor_exp := valor_exp * 10 + (Ord(ch) - Ord('0'));
            Inc(pos_actual);
          end
          else
            sintaxis_valida := False;
        end;
      end;

      if sintaxis_valida and tiene_digitos_mantisa
         and ((not tiene_exponente) or tiene_digitos_exp) then
      begin
        { Normalizar d/D a e para Val, que solo reconoce e/E. }
        normalizado := limpio;
        for pos_actual := 1 to largo do
        begin
          if (normalizado[pos_actual] = 'd') or (normalizado[pos_actual] = 'D') then
            normalizado[pos_actual] := 'e';
        end;

        Val(normalizado, leido, codigo);

        if codigo = 0 then
        begin
          valor := leido;
          correcto := True;
        end
        else
        begin
          { La sintaxis es valida; Val falla solo por desbordamiento o
            subdesbordamiento de Double. El orden efectivo decide el caso. }
          if signo_exp_negativo then
            orden_total := orden_mantisa - valor_exp
          else
            orden_total := orden_mantisa + valor_exp;

          if (not tiene_digito_no_cero) or (orden_total < 0) then
            valor := 0.0
          else if negativo then
            valor := NegInfinity
          else
            valor := Infinity;
          correcto := True;
        end;
      end;
    end;
  end;
end;

{ -----------------------------------------------------------------------------
  capturar_entrada (auxiliar privada de leer_datos)

  Proposito:
    Mostrar una indicacion y capturar una linea completa de la entrada
    estandar como texto, sin interpretarla.

  Entradas:
    indicacion : texto ASCII que se muestra antes de leer.

  Salidas:
    texto     : linea leida; queda vacia si no se pudo capturar.
    capturada : verdadero solo si se leyo una linea completa de menos de
                largo_entrada caracteres. Falso ante fin de archivo o una
                linea demasiado larga (cuyo resto se descarta).

  Notas:
    - Flush asegura que la indicacion aparezca antes de esperar la respuesta.
    - Se descartan todas las marcas BOM de UTF-8 (EF BB BF) al inicio de la
      linea (PowerShell 5.1 puede anteponerlas al redirigir).
    - Se elimina un retorno de carro (#13) final si proviene de archivos CRLF.
  ----------------------------------------------------------------------------- }
procedure capturar_entrada(
  const indicacion: String;
  out texto: String;
  out capturada: Boolean
);
const
  marca_bom = #$EF#$BB#$BF;
var
  ch: Char;
  buffer: String;
  leidos: LongInt;
  fin_linea, desbordada, hay_bom: Boolean;
begin
  Write(Output, indicacion);
  Flush(Output);

  texto := '';
  capturada := False;
  buffer := '';
  leidos := 0;
  fin_linea := False;
  desbordada := False;

  if not Eof(Input) then
  begin
    while (not Eof(Input)) and (not fin_linea) do
    begin
      Read(Input, ch);
      if ch = #10 then
        fin_linea := True
      else if not desbordada then
      begin
        { Se permite un caracter extra temporal (largo_entrada) para que un CR
          final de CRLF en una linea de 255 caracteres utiles no la rechace. }
        Inc(leidos);
        if leidos <= largo_entrada then
          buffer := buffer + ch
        else
          desbordada := True;
      end;
    end;

    if not desbordada then
    begin
      { Eliminar CR final si la linea venia con CRLF. }
      if (Length(buffer) > 0) and (buffer[Length(buffer)] = #13) then
        SetLength(buffer, Length(buffer) - 1);

      { Rechazar si la linea util tiene largo_entrada caracteres o mas. }
      if Length(buffer) < largo_entrada then
      begin
        { Descartar todos los BOM UTF-8 iniciales consecutivos. }
        hay_bom := (Length(buffer) >= Length(marca_bom))
                   and (Copy(buffer, 1, Length(marca_bom)) = marca_bom);
        while hay_bom do
        begin
          Delete(buffer, 1, Length(marca_bom));
          hay_bom := (Length(buffer) >= Length(marca_bom))
                     and (Copy(buffer, 1, Length(marca_bom)) = marca_bom);
        end;

        texto := buffer;
        capturada := True;
      end;
    end;
  end;
end;

{ -----------------------------------------------------------------------------
  leer_datos (seccion 5, diagrama 07)

  Proposito:
    Solicitar los tres datos del problema, capturarlos y convertirlos a
    numeros. Solo comprueba que sean numeros; si son aceptables para el modelo
    lo decide validar_datos. No hay reintentos.

  Entradas:
    Tres lineas de la entrada estandar: masa de la persona (kg), masa del
    equipo (kg) y altura inicial (m).

  Salidas:
    masa_persona     : masa del paracaidista, en kg.
    masa_equipo      : masa del equipo, en kg.
    altura           : altura inicial del salto, en m.
    lectura_correcta : verdadero solo si las tres entradas se capturaron y se
                       convirtieron correctamente. Si es falso, las tres
                       salidas numericas valen 0.0 y no deben usarse.
  ----------------------------------------------------------------------------- }
procedure leer_datos(
  out masa_persona, masa_equipo, altura: Double;
  out lectura_correcta: Boolean
);
var
  texto_persona, texto_equipo, texto_altura: String;
  capturada_persona, capturada_equipo, capturada_altura: Boolean;
  convertida_persona, convertida_equipo, convertida_altura: Boolean;
  conversiones_correctas: Boolean;
  valor_persona, valor_equipo, valor_altura: Double;
begin
  masa_persona := 0.0;
  masa_equipo := 0.0;
  altura := 0.0;
  lectura_correcta := False;

  { Solicitar y capturar las tres entradas. }
  capturar_entrada('Masa de la persona (kg): ', texto_persona, capturada_persona);
  capturar_entrada('Masa del equipo (kg): ', texto_equipo, capturada_equipo);
  capturar_entrada('Altura inicial (m): ', texto_altura, capturada_altura);

  { Intentar convertir cada entrada completa a un numero. }
  convertir_texto_a_real(texto_persona, valor_persona, convertida_persona);
  convertir_texto_a_real(texto_equipo, valor_equipo, convertida_equipo);
  convertir_texto_a_real(texto_altura, valor_altura, convertida_altura);

  { Registrar si las tres conversiones fueron correctas. }
  conversiones_correctas := capturada_persona and convertida_persona
                            and capturada_equipo and convertida_equipo
                            and capturada_altura and convertida_altura;

  if conversiones_correctas then
  begin
    masa_persona := valor_persona;
    masa_equipo := valor_equipo;
    altura := valor_altura;
    lectura_correcta := True;
  end;
end;

{ -----------------------------------------------------------------------------
  mostrar_valor (auxiliar privada de mostrar_resultados)

  Proposito:
    Escribir una linea "etiqueta  valor  unidad" con los valores alineados en
    una columna fija y seis decimales, usando formato fijo en [1e-3, 1e10) y
    en 0, y notacion cientifica fuera de ese rango o ante valores no finitos.

  Entradas:
    etiqueta : descripcion del dato (ASCII, 34 caracteres o menos).
    valor    : numero a mostrar, en la unidad indicada.
    unidad   : unidad del valor (por ejemplo "kg/s").
  ----------------------------------------------------------------------------- }
procedure mostrar_valor(
  const etiqueta: String;
  const valor: Double;
  const unidad: String
);
const
  minimo_formato_fijo = 1.0e-3;
  maximo_formato_fijo = 1.0e10;
  columna_valor = 34;
  ancho_valor = 18;
var
  es_finito_val, formato_fijo: Boolean;
  relleno, texto_num: String;
  espacios: LongInt;
  fs: TFormatSettings;
begin
  fs := DefaultFormatSettings;
  fs.DecimalSeparator := '.';

  es_finito_val := (not IsNan(valor)) and (not IsInfinite(valor));
  formato_fijo := es_finito_val
                  and (((Abs(valor) >= minimo_formato_fijo)
                        and (Abs(valor) < maximo_formato_fijo))
                       or (Abs(valor) <= 0.0));

  if formato_fijo then
    texto_num := FloatToStrF(valor, ffFixed, 18, 6, fs)
  else if es_finito_val then
    texto_num := FloatToStrF(valor, ffExponent, 7, 3, fs)
  else if IsNan(valor) then
    texto_num := 'NaN'
  else if valor > 0.0 then
    texto_num := 'Inf'
  else
    texto_num := '-Inf';

  espacios := columna_valor - Length(etiqueta);
  if espacios < 1 then
    espacios := 1;
  relleno := StringOfChar(' ', espacios);

  if Length(texto_num) < ancho_valor then
    texto_num := StringOfChar(' ', ancho_valor - Length(texto_num)) + texto_num;

  WriteLn(Output, etiqueta, relleno, texto_num, ' ', unidad);
end;

{ -----------------------------------------------------------------------------
  mostrar_resultados (secciones 3 y 5, diagrama 08)

  Proposito:
    Presentar en la consola la solucion encontrada: beta, el tiempo hasta el
    impacto, la distancia descendida y la velocidad de impacto en m/s y km/h,
    en el orden del diagrama 08.

  Entradas:
    beta      : constante de resistencia encontrada, en kg/s.
    resultado : resultado de la simulacion final (t en s, x en m, v en m/s).

  Precondiciones (diagrama 08):
    La busqueda y la simulacion final fueron exitosas.
  ----------------------------------------------------------------------------- }
procedure mostrar_resultados(
  const beta: Double;
  const resultado: resultado_caida
);
var
  velocidad_kmh: Double;
begin
  velocidad_kmh := resultado.v * factor_kmh;

  WriteLn(Output, '');
  WriteLn(Output, 'Resultados');
  mostrar_valor('Coeficiente de resistencia beta:', beta, 'kg/s');
  mostrar_valor('Tiempo hasta el impacto:', resultado.t, 's');
  mostrar_valor('Distancia descendida:', resultado.x, 'm');
  mostrar_valor('Velocidad de impacto:', resultado.v, 'm/s');
  mostrar_valor('Velocidad de impacto:', velocidad_kmh, 'km/h');
end;

{ -----------------------------------------------------------------------------
  mostrar_error (diagrama 01: bloques "Mostrar ...")

  Proposito:
    Informar la causa por la que no se obtuvo un resultado en la salida de
    errores estandar (StdErr), precedida de una linea en blanco en Output para
    no pegarse a las indicaciones cuando la entrada llega redirigida.

  Entradas:
    mensaje : causa del error, en ASCII sin tildes.
  ----------------------------------------------------------------------------- }
procedure mostrar_error(const mensaje: String);
begin
  WriteLn(Output, '');
  Flush(Output);
  WriteLn(StdErr, 'Error: ', mensaje);
  Flush(StdErr);
end;

end.

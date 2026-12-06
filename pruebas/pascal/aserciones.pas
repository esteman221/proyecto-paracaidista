{ =============================================================================
  Archivo : aserciones.pas
  Proyecto: Simulacion de caida amortiguada (pruebas de la implementacion en
            Free Pascal)

  Proposito:
    Reunir las verificaciones que usan todos los programas de prueba. Cada una
    compara un valor obtenido con el esperado, escribe una linea que empieza
    con "OK  " o con "FALLA " seguida del nombre de la prueba y, si falla,
    suma 1 al contador de fallas que recibe.

  Relacion con el diseno:
    - Infraestructura comun de pruebas/pascal/prueba_*.pas.
    - ejecutar_pruebas.sh cuenta las lineas que empiezan con "OK  " y con
      "FALLA " para el resumen; por eso ese prefijo no debe cambiar.
    - Sin variables globales modificables: el contador de fallas pertenece a
      cada programa y viaja como parametro var.
  ============================================================================= }
unit aserciones;

{$mode objfpc}{$H+}

interface

{ Comprueba que |obtenido - esperado| <= tolerancia (falla si hay NaN). }
procedure verificar_cercano(
  const nombre: String;
  const obtenido, esperado, tolerancia: Double;
  var fallos: LongInt
);

{ Comprueba que una condicion logica es verdadera. }
procedure verificar_verdadero(
  const nombre: String;
  const condicion: Boolean;
  var fallos: LongInt
);

{ Comprueba que dos textos coinciden exactamente sin espacios finales. }
procedure verificar_texto(
  const nombre, obtenido, esperado: String;
  var fallos: LongInt
);

{ Comprueba que un entero coincide exactamente con el esperado. }
procedure verificar_entero(
  const nombre: String;
  const obtenido, esperado: Int64;
  var fallos: LongInt
);

implementation

uses
  Math,
  SysUtils;

const
  { Columna aproximada donde empiezan |dif| y tol en las lineas OK. }
  ancho_nombre = 62;

{ -----------------------------------------------------------------------------
  formatear_cientifico (auxiliar privada)

  Proposito:
    Formatear un Double en notacion cientifica con punto decimal fijo, sin
    depender de la configuracion regional del sistema.
  ----------------------------------------------------------------------------- }
function formatear_cientifico(const valor: Double; const precision: LongInt): String;
var
  fs: TFormatSettings;
begin
  fs := DefaultFormatSettings;
  fs.DecimalSeparator := '.';
  if IsNan(valor) then
    formatear_cientifico := 'NaN'
  else if IsInfinite(valor) then
  begin
    if valor > 0.0 then
      formatear_cientifico := 'Inf'
    else
      formatear_cientifico := '-Inf';
  end
  else
    formatear_cientifico := FloatToStrF(valor, ffExponent, precision, 3, fs);
end;

{ -----------------------------------------------------------------------------
  informar (auxiliar privada)

  Proposito:
    Escribir la linea "OK  <nombre>" o "FALLA <nombre>" y actualizar fallos.
  ----------------------------------------------------------------------------- }
procedure informar(
  const nombre: String;
  const aprobada: Boolean;
  const detalle: String;
  var fallos: LongInt
);
var
  relleno: LongInt;
begin
  relleno := ancho_nombre - Length(TrimRight(nombre));
  if relleno < 1 then
    relleno := 1;

  if aprobada then
  begin
    if Length(TrimRight(detalle)) > 0 then
      WriteLn(Output, 'OK  ', TrimRight(nombre), StringOfChar(' ', relleno), TrimRight(detalle))
    else
      WriteLn(Output, 'OK  ', TrimRight(nombre));
  end
  else
  begin
    WriteLn(Output, 'FALLA ', TrimRight(nombre));
    Inc(fallos);
  end;
end;

{ -----------------------------------------------------------------------------
  verificar_cercano

  Proposito:
    Comprobar que |obtenido - esperado| <= tolerancia. Si cualquiera de los
    valores es NaN, la prueba falla.
  ----------------------------------------------------------------------------- }
procedure verificar_cercano(
  const nombre: String;
  const obtenido, esperado, tolerancia: Double;
  var fallos: LongInt
);
var
  diferencia: Double;
  aprobada: Boolean;
  detalle: String;
begin
  diferencia := Abs(obtenido - esperado);
  aprobada := (not IsNan(obtenido))
              and (not IsNan(esperado))
              and (not IsNan(tolerancia))
              and (not IsNan(diferencia))
              and (diferencia <= tolerancia);

  detalle := '|dif| = ' + formatear_cientifico(diferencia, 4)
             + '  tol = ' + formatear_cientifico(tolerancia, 4);
  informar(nombre, aprobada, detalle, fallos);

  if not aprobada then
  begin
    WriteLn(Output, '      obtenido   : ', formatear_cientifico(obtenido, 17));
    WriteLn(Output, '      esperado   : ', formatear_cientifico(esperado, 17));
    WriteLn(Output, '      |dif|      : ', formatear_cientifico(diferencia, 17));
    WriteLn(Output, '      tolerancia : ', formatear_cientifico(tolerancia, 17));
  end;
end;

{ -----------------------------------------------------------------------------
  verificar_verdadero
  ----------------------------------------------------------------------------- }
procedure verificar_verdadero(
  const nombre: String;
  const condicion: Boolean;
  var fallos: LongInt
);
begin
  informar(nombre, condicion, '', fallos);
  if not condicion then
    WriteLn(Output, '      la condicion es falsa');
end;

{ -----------------------------------------------------------------------------
  verificar_texto
  ----------------------------------------------------------------------------- }
procedure verificar_texto(
  const nombre, obtenido, esperado: String;
  var fallos: LongInt
);
var
  aprobada: Boolean;
begin
  aprobada := TrimRight(obtenido) = TrimRight(esperado);
  informar(nombre, aprobada, '', fallos);

  if not aprobada then
  begin
    WriteLn(Output, '      obtenido : "', TrimRight(obtenido), '"');
    WriteLn(Output, '      esperado : "', TrimRight(esperado), '"');
  end;
end;

{ -----------------------------------------------------------------------------
  verificar_entero
  ----------------------------------------------------------------------------- }
procedure verificar_entero(
  const nombre: String;
  const obtenido, esperado: Int64;
  var fallos: LongInt
);
var
  aprobada: Boolean;
begin
  aprobada := obtenido = esperado;
  informar(nombre, aprobada, '', fallos);

  if not aprobada then
  begin
    WriteLn(Output, '      obtenido : ', obtenido);
    WriteLn(Output, '      esperado : ', esperado);
  end;
end;

end.

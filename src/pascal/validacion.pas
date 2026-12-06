{ =============================================================================
  Archivo : validacion.pas
  Proyecto: Simulacion de caida amortiguada (implementacion en Free Pascal)

  Proposito:
    Comprobar que los datos del usuario cumplen las restricciones del problema
    antes de iniciar la busqueda de beta, y calcular la masa total.

  Relacion con el diseno (docs/disenno-algoritmo.md):
    - Seccion 2 "Entradas del usuario": valores finitos; masa del paracaidista
      y altura positivas; masa del equipo cero o positiva.
    - Seccion 5: validar_datos devuelve el indicador de validez, la causa del
      error y la masa total.
    - Diagrama docs/diagramas/07-entrada-datos.svg, parte validar_datos.
    - Seccion 11: la validacion es logica pura y no lee ni imprime nada. Se
      separa de entrada_salida.pas por responsabilidad unica.
  ============================================================================= }
unit validacion;

{$mode objfpc}{$H+}

interface

{ Verifica finitud, signos y suma finita de masas; devuelve validez, motivo
  y masa_total (en kg). }
procedure validar_datos(
  const masa_persona, masa_equipo, altura: Double;
  out valido: Boolean;
  out motivo: String;
  out masa_total: Double
);

implementation

uses
  Math;

{ -----------------------------------------------------------------------------
  es_finito (auxiliar privada)

  Proposito:
    Comprobar si un numero real Double es finito (ni NaN ni infinito).
  ----------------------------------------------------------------------------- }
function es_finito(const valor: Double): Boolean;
begin
  es_finito := (not IsNan(valor)) and (not IsInfinite(valor));
end;

{ -----------------------------------------------------------------------------
  validar_datos (secciones 2 y 5, diagrama 07)

  Proposito:
    Verificar que los tres datos sean finitos y tengan signos validos, y
    calcular la masa total comprobando que la suma tambien sea finita.

  Entradas:
    masa_persona : masa del paracaidista, en kg.
    masa_equipo  : masa del equipo, en kg.
    altura       : altura inicial del salto, en m.

  Salidas:
    valido     : verdadero solo si los datos cumplen todas las condiciones.
    motivo     : "Datos validos" o la causa por la que se rechazan.
    masa_total : masa_persona + masa_equipo, en kg. Solo debe usarse cuando
                 valido es verdadero.

  Precondiciones:
    Ninguna: cualquier valor real, incluso infinito o NaN, es aceptado como
    entrada (con excepciones IEEE enmascaradas).

  Postcondiciones:
    Si valido, masa_persona > 0, masa_equipo >= 0, altura > 0 y masa_total es
    finita y positiva.
  ----------------------------------------------------------------------------- }
procedure validar_datos(
  const masa_persona, masa_equipo, altura: Double;
  out valido: Boolean;
  out motivo: String;
  out masa_total: Double
);
begin
  { Valores iniciales del diagrama: se parte de "no valido" y solo el camino
    que supera todas las comprobaciones lo cambia. }
  valido := False;
  masa_total := 0.0;
  motivo := 'Datos invalidos';

  { Primero la finitud: con NaN las comparaciones de signo son siempre falsas
    y darian un mensaje enganoso, por eso se separa esta causa. }
  if es_finito(masa_persona) and es_finito(masa_equipo) and es_finito(altura) then
  begin
    if (masa_persona > 0.0) and (masa_equipo >= 0.0) and (altura > 0.0) then
    begin
      masa_total := masa_persona + masa_equipo;

      { Dos masas finitas muy grandes pueden desbordar al sumarse
        (por ejemplo 1e308 + 1e308), y el nucleo exige masa finita. }
      if es_finito(masa_total) then
      begin
        valido := True;
        motivo := 'Datos validos';
      end
      else
        motivo := 'La suma de masas no es finita';
    end
    else
      motivo := 'Persona y altura deben ser positivas; equipo no negativo';
  end
  else
    motivo := 'Los valores deben ser finitos';
end;

end.

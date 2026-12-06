{ =============================================================================
  Archivo : main.pas
  Proyecto: Simulacion de caida amortiguada (implementacion en Free Pascal)

  Proposito:
    Programa principal. Coordina el flujo completo: establece la configuracion
    numerica y la velocidad objetivo, lee y valida los datos, busca la
    constante de resistencia beta y muestra los resultados o la causa del
    error. No calcula ni valida nada por si mismo: cada tarea la hace la
    unidad responsable.

  Relacion con el diseno (docs/disenno-algoritmo.md):
    - Seccion 5: main no recibe entradas y se encarga de la coordinacion.
    - Seccion 6 "Flujo principal".
    - Diagrama docs/diagramas/01-main.svg: tres selecciones anidadas
      (lectura correcta, datos validos, busqueda exitosa) y una unica salida
      comun al final. No hay reintentos ni terminaciones intermedias.
    - Seccion 11: los datos viajan por parametros y resultados; no hay
      variables globales modificables.

  Uso:
    El programa pide, en este orden, la masa de la persona (kg), la masa del
    equipo (kg) y la altura inicial (m), una por linea.
  ============================================================================= }
program paracaidista;

{$mode objfpc}{$H+}

uses
  Math,
  constantes,
  tipos,
  validacion,
  entrada_salida,
  busqueda;

var
  { Parametros numericos del algoritmo (valores por defecto de 9.2 y 10.2). }
  configuracion: configuracion_numerica;
  { Velocidad de llegada deseada, en m/s. }
  objetivo: Double;
  { Datos del usuario: masas en kg y altura en m. }
  masa_persona, masa_equipo, altura: Double;
  { Masa total calculada por validar_datos, en kg. }
  masa_total: Double;
  { Banderas del diseno: lectura correcta y datos validos. }
  lectura_correcta, valido: Boolean;
  { Causa del resultado de la validacion. }
  motivo: String;
  { Resultado de la busqueda de beta. }
  resultado_beta: resultado_busqueda;

begin
  { Enmascarar excepciones IEEE 754 de coma flotante para que desbordamientos,
    infinitos y NaN se propaguen como valores IEEE y sean manejados por las
    comprobaciones de finitud del diseno (validar_datos, simular_caida,
    refinar_impacto y buscar_beta) en lugar de abortar el programa. }
  SetExceptionMask([
    exInvalidOp,
    exDenormalized,
    exZeroDivide,
    exOverflow,
    exUnderflow,
    exPrecision
  ]);

  { Establecer configuracion numerica y velocidad objetivo (8 / 3.6 m/s). }
  configuracion := configuracion_por_defecto;
  objetivo := velocidad_objetivo;

  leer_datos(masa_persona, masa_equipo, altura, lectura_correcta);

  if lectura_correcta then
  begin
    { Valores finitos y signos validos; masa total finita. }
    validar_datos(masa_persona, masa_equipo, altura, valido, motivo, masa_total);

    if valido then
    begin
      resultado_beta := buscar_beta(masa_total, altura, objetivo, configuracion);

      if resultado_beta.exito then
        mostrar_resultados(resultado_beta.beta, resultado_beta.caida)
      else
        { Motivo del fallo de la busqueda. }
        mostrar_error(resultado_beta.motivo);
    end
    else
      { Causa de los datos invalidos. }
      mostrar_error(motivo);
  end
  else
    mostrar_error('Lectura incorrecta; se requieren valores numericos');

  { Finalizar programa: unica salida, comun a todas las ramas. }
end.

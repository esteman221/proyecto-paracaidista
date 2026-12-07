{ =============================================================================
  Archivo : tipos.pas
  Proyecto: Simulacion de caida amortiguada (implementacion en Free Pascal)

  Proposito:
    Definir los tipos de registro con los que se comunican los subprogramas
    del nucleo numerico: la configuracion numerica y los resultados del
    refinamiento del impacto, de una simulacion y de la busqueda de beta,
    junto con funciones constructoras de sus valores por defecto.

  Relacion con el diseno (docs/disenno-algoritmo.md):
    - configuracion_numerica: parametros de la seccion 9.2 (simulacion e
      impacto) y de la seccion 10.2 (busqueda de beta).
    - resultado_impacto : lo que devuelve refinar_impacto (seccion 9.7,
      diagrama 05-refinar-impacto.svg).
    - resultado_caida   : lo que devuelve simular_caida (seccion 9.6,
      diagrama 04-simular-caida.svg).
    - resultado_busqueda: lo que devuelve buscar_beta (seccion 10.6,
      diagrama 06-buscar-beta.svg).
    - Seccion 11: los datos viajan por parametros y resultados. Los tipos son
      registros simples (record), sin clases ni herencia, porque el proyecto
      sigue programacion estructurada y no orientada a objetos.

  Contadores de trabajo:
    Los campos evaluaciones_rk4, pasos_rk4 y simulaciones NO forman parte del
    diseno. Se agregan solo para que el demo de latencia de investigacion/
    pueda informar cuantas simulaciones y llamadas a paso_rk4 se hicieron.
    Se calculan aparte y no intervienen en ninguna decision del algoritmo.
  ============================================================================= }
unit tipos;

{$mode objfpc}{$H+}

interface

type
  { Parametros numericos del algoritmo. Los valores por defecto son los
    propuestos en las secciones 9.2 y 10.2 del diseno; los entrega la funcion
    configuracion_por_defecto. }
  configuracion_numerica = record
    { Paso temporal maximo de RK4, en s (secciones 9.2 y 9.3). }
    paso_maximo: Double;
    { Factor de escala temporal, adimensional (secciones 9.2 y 9.3): con
      beta > 0 el paso se limita a factor_paso * masa / beta. El pseudocodigo
      de la seccion 9.6 escribe 0.2 como literal, pero la tabla de la seccion
      9.2 lo presenta como un parametro numerico mas; se guarda aqui para
      poder ajustarlo sin modificar simular_caida. }
    factor_paso: Double;
    { Ancho maximo aceptado del intervalo del impacto, en s (9.2 y 9.7). }
    tolerancia_tiempo: Double;
    { Maximo de pasos RK4 del bucle principal de una simulacion (9.2).
      Se usa entero de 64 bits por holgura en los contadores. }
    max_pasos: Int64;
    { Maximo de iteraciones de biseccion del impacto (9.2 y 9.7). }
    max_refinamientos: LongInt;
    { Tolerancia de la velocidad de impacto, en m/s (seccion 10.2). }
    tolerancia_velocidad: Double;
    { Maximo de duplicaciones del limite superior de beta (10.2 y 10.4). }
    max_expansiones: LongInt;
    { Maximo de iteraciones de biseccion sobre beta (10.2 y 10.5). }
    max_busqueda: LongInt;
  end;

  { Resultado de refinar_impacto (seccion 9.7): tiempo adicional dt dentro
    del ultimo paso y el estado en el instante de llegada. }
  resultado_impacto = record
    { Verdadero solo si el impacto quedo localizado con la tolerancia. }
    exito: Boolean;
    { Causa del resultado ("Impacto localizado" o la del fallo). }
    motivo: String;
    { Tiempo adicional desde el estado anterior al impacto, en s. }
    dt: Double;
    { Distancia recorrida en el instante de impacto, en m. }
    distancia: Double;
    { Velocidad hacia abajo en el instante de impacto, en m/s. }
    velocidad: Double;
    { Contador (fuera del diseno): llamadas a paso_rk4 hechas durante el
      refinamiento, incluida la evaluacion final. }
    evaluaciones_rk4: LongInt;
  end;

  { Resultado de simular_caida (seccion 9.6). El valor devuelto por
    resultado_caida_vacio representa el SIN_RESULTADO del diseno (10.6):
    sin exito, sin motivo y con el estado en cero. }
  resultado_caida = record
    { Verdadero solo si la caida termino en un impacto valido. }
    exito: Boolean;
    { Causa del resultado ("Impacto localizado" o la del fallo). }
    motivo: String;
    { Tiempo de llegada al suelo, en s. }
    t: Double;
    { Distancia recorrida al llegar al suelo, en m (aproxima la altura). }
    x: Double;
    { Velocidad de llegada, en m/s. }
    v: Double;
    { Contador (fuera del diseno): TOTAL de llamadas a paso_rk4 de la
      simulacion, sumando el bucle principal y el refinamiento. }
    pasos_rk4: Int64;
  end;

  { Resultado de buscar_beta (seccion 10.6). Beta y caida solo representan
    una solucion cuando exito es verdadero. }
  resultado_busqueda = record
    { Verdadero solo si se encontro beta dentro de la tolerancia. }
    exito: Boolean;
    { Causa del resultado ("Resistencia encontrada", etc.). }
    motivo: String;
    { Constante de resistencia encontrada (o el ultimo candidato), en kg/s. }
    beta: Double;
    { Resultado de la ultima simulacion (el "resultado" del diseno). }
    caida: resultado_caida;
    { Contador (fuera del diseno): simulaciones completas ejecutadas. }
    simulaciones: LongInt;
    { Contador (fuera del diseno): suma de pasos_rk4 de todas las
      simulaciones ejecutadas en la busqueda. }
    pasos_rk4: Int64;
  end;

{ Devuelve la configuracion numerica con los valores por defecto de las
  secciones 9.2 y 10.2 del diseno. }
function configuracion_por_defecto: configuracion_numerica;

{ Devuelve un resultado_impacto inicializado sin exito y en cero. }
function resultado_impacto_vacio: resultado_impacto;

{ Devuelve un resultado_caida inicializado sin exito y en cero
  (corresponde a SIN_RESULTADO en la seccion 10.6 del diseno). }
function resultado_caida_vacio: resultado_caida;

{ Devuelve un resultado_busqueda inicializado sin exito y en cero. }
function resultado_busqueda_vacio: resultado_busqueda;

implementation

{ -----------------------------------------------------------------------------
  configuracion_por_defecto (secciones 9.2 y 10.2)

  Proposito:
    Construir el registro configuracion_numerica con todos los parametros
    numericos propuestos en el diseno.
  Entradas:
    Ninguna.
  Salida:
    Registro configuracion_numerica con paso_maximo = 0.02 s,
    factor_paso = 0.2, tolerancia_tiempo = 1e-8 s, max_pasos = 10000000,
    max_refinamientos = 80, tolerancia_velocidad = 1e-6 m/s,
    max_expansiones = 60 y max_busqueda = 80.
  Precondiciones:
    Ninguna.
  ----------------------------------------------------------------------------- }
function configuracion_por_defecto: configuracion_numerica;
var
  cfg: configuracion_numerica;
begin
  cfg.paso_maximo := 0.02;
  cfg.factor_paso := 0.2;
  cfg.tolerancia_tiempo := 1.0e-8;
  cfg.max_pasos := 10000000;
  cfg.max_refinamientos := 80;
  cfg.tolerancia_velocidad := 1.0e-6;
  cfg.max_expansiones := 60;
  cfg.max_busqueda := 80;
  configuracion_por_defecto := cfg;
end;

{ -----------------------------------------------------------------------------
  resultado_impacto_vacio

  Proposito:
    Devolver un registro resultado_impacto con valores iniciales neutros.
  Entradas:
    Ninguna.
  Salida:
    Registro con exito = False, motivo vacio, estado y contador en cero.
  Precondiciones:
    Ninguna.
  ----------------------------------------------------------------------------- }
function resultado_impacto_vacio: resultado_impacto;
var
  res: resultado_impacto;
begin
  res.exito := False;
  res.motivo := '';
  res.dt := 0.0;
  res.distancia := 0.0;
  res.velocidad := 0.0;
  res.evaluaciones_rk4 := 0;
  resultado_impacto_vacio := res;
end;

{ -----------------------------------------------------------------------------
  resultado_caida_vacio

  Proposito:
    Devolver un registro resultado_caida equivalente a SIN_RESULTADO (10.6).
  Entradas:
    Ninguna.
  Salida:
    Registro con exito = False, motivo vacio, estado y contador en cero.
  Precondiciones:
    Ninguna.
  ----------------------------------------------------------------------------- }
function resultado_caida_vacio: resultado_caida;
var
  res: resultado_caida;
begin
  res.exito := False;
  res.motivo := '';
  res.t := 0.0;
  res.x := 0.0;
  res.v := 0.0;
  res.pasos_rk4 := 0;
  resultado_caida_vacio := res;
end;

{ -----------------------------------------------------------------------------
  resultado_busqueda_vacio

  Proposito:
    Devolver un registro resultado_busqueda con valores iniciales neutros.
  Entradas:
    Ninguna.
  Salida:
    Registro con exito = False, motivo vacio, beta en cero, caida vacia y
    contadores en cero.
  Precondiciones:
    Ninguna.
  ----------------------------------------------------------------------------- }
function resultado_busqueda_vacio: resultado_busqueda;
var
  res: resultado_busqueda;
begin
  res.exito := False;
  res.motivo := '';
  res.beta := 0.0;
  res.caida := resultado_caida_vacio;
  res.simulaciones := 0;
  res.pasos_rk4 := 0;
  resultado_busqueda_vacio := res;
end;

end.

{ =============================================================================
  Archivo : simulacion.pas
  Proyecto: Simulacion de caida amortiguada (implementacion en Free Pascal)

  Proposito:
    Simular una caida completa desde el reposo con beta fijo, avanzando con
    pasos RK4 hasta llegar al suelo, y localizar el instante de llegada
    dentro del ultimo paso para que el tiempo, la distancia y la velocidad
    de impacto correspondan al mismo instante.

  Relacion con el diseno (docs/disenno-algoritmo.md):
    - Secciones 9.1 a 9.6: simular_caida
      (diagrama docs/diagramas/04-simular-caida.svg).
    - Secciones 9.5 y 9.7: refinar_impacto
      (diagrama docs/diagramas/05-refinar-impacto.svg).
    - Seccion 10.7: primera de las dos bisecciones del algoritmo; aqui la
      variable buscada es el tiempo adicional dentro del ultimo paso.
    - Seccion 11: subprogramas puros, sin entrada/salida ni variables globales
      modificables; los datos viajan por parametros y resultados.
  ============================================================================= }
unit simulacion;

{$mode objfpc}{$H+}

interface

uses
  tipos;

{ Localiza por biseccion el tiempo adicional dt dentro del ultimo paso h
  en que la distancia recorrida alcanza la altura. }
function refinar_impacto(
  const x, v, masa, beta, altura, h, tolerancia_tiempo: Double;
  const max_refinamientos: LongInt
): resultado_impacto;

{ Simula una caida completa desde el reposo con beta fijo hasta el impacto. }
function simular_caida(
  const masa, altura, beta: Double;
  const configuracion: configuracion_numerica
): resultado_caida;

implementation

uses
  Math,
  modelo;

{ -----------------------------------------------------------------------------
  es_finito (auxiliar privada)

  Proposito:
    Comprobar si un numero real Double es finito (ni NaN ni infinito).
  Entradas:
    valor : numero real a verificar.
  Salida:
    Verdadero solo si valor es finito.
  ----------------------------------------------------------------------------- }
function es_finito(const valor: Double): Boolean;
begin
  es_finito := (not IsNan(valor)) and (not IsInfinite(valor));
end;

{ -----------------------------------------------------------------------------
  refinar_impacto (seccion 9.7, diagrama 05)

  Proposito:
    Encontrar por biseccion el tiempo adicional dt, entre 0 y h, en el que la
    distancia recorrida alcanza la altura. Todas las evaluaciones parten del
    mismo estado (x, v) anterior al impacto: se integra un unico paso RK4 de
    duracion variable, en lugar de acumular pasos pequenos.

  Entradas:
    x                 : distancia recorrida antes del impacto, en m.
    v                 : velocidad antes del impacto, en m/s.
    masa              : masa total, en kg.
    beta              : constante de resistencia, en kg/s.
    altura            : altura del salto, en m.
    h                 : duracion del paso que alcanzo el suelo, en s.
    tolerancia_tiempo : ancho maximo aceptado del intervalo, en s.
    max_refinamientos : maximo de iteraciones de biseccion.

  Salida (resultado_impacto):
    exito            : verdadero si el intervalo quedo dentro de la tolerancia
                       y el estado final es finito.
    motivo           : "Impacto localizado" o la causa del fallo.
    dt               : tiempo adicional desde el estado (x, v), en s.
    distancia        : distancia en el instante de impacto, en m.
    velocidad        : velocidad en el instante de impacto, en m/s.
    evaluaciones_rk4 : llamadas a paso_rk4 (contador fuera del diseno).

  Precondiciones (seccion 9.7):
    x < altura; un paso RK4 de duracion h desde (x, v) alcanza o supera la
    altura; tolerancia_tiempo > 0; max_refinamientos > 0; entradas finitas.

  Postcondiciones:
    Si exito, 0 <= dt <= h y la distancia aproxima la altura. Si no hay exito,
    dt, distancia y velocidad no representan un impacto valido.
  ----------------------------------------------------------------------------- }
function refinar_impacto(
  const x, v, masa, beta, altura, h, tolerancia_tiempo: Double;
  const max_refinamientos: LongInt
): resultado_impacto;
var
  { Extremos del intervalo [a, b] de tiempo adicional, en s: con dt = a
    todavia no se llega al suelo; con dt = b ya se alcanzo la altura. }
  a, b, medio: Double;
  dt, x_impacto, v_impacto: Double;
  x_prueba, v_prueba: Double;
  iteraciones: LongInt;
  fallo, exito: Boolean;
  motivo: String;
  { Contador fuera del diseno (solo informativo, ver tipos.pas). }
  evaluaciones_rk4: LongInt;
  impacto: resultado_impacto;
begin
  a := 0.0;
  b := h;
  iteraciones := 0;
  fallo := False;

  dt := 0.0;
  x_impacto := x;
  v_impacto := v;
  motivo := 'Refinamiento incompleto';
  evaluaciones_rk4 := 0;

  while ((b - a) > tolerancia_tiempo)
        and (iteraciones < max_refinamientos)
        and (not fallo) do
  begin
    medio := a + (b - a) / 2.0;

    { El diseno pregunta "medio = a O medio = b". Se escribe como "medio no
      esta estrictamente entre a y b" para evitar comparaciones de igualdad
      en coma flotante; es equivalente porque a <= medio <= b. }
    if not ((medio > a) and (medio < b)) then
    begin
      fallo := True;
      motivo := 'No se puede reducir mas el intervalo';
    end
    else
    begin
      { Siempre desde el estado original (x, v), con duracion medio. }
      paso_rk4(x, v, masa, beta, medio, x_prueba, v_prueba);
      Inc(evaluaciones_rk4);

      if not (es_finito(x_prueba) and es_finito(v_prueba)) then
      begin
        fallo := True;
        motivo := 'Resultado numerico no finito';
      end
      else
      begin
        if x_prueba < altura then
          a := medio
        else
          b := medio;
      end;
    end;

    Inc(iteraciones);
  end;

  exito := (not fallo) and ((b - a) <= tolerancia_tiempo);

  if exito then
  begin
    dt := a + (b - a) / 2.0;

    paso_rk4(x, v, masa, beta, dt, x_impacto, v_impacto);
    Inc(evaluaciones_rk4);

    if not (es_finito(x_impacto) and es_finito(v_impacto)) then
    begin
      exito := False;
      motivo := 'Resultado numerico no finito';
    end
    else
      motivo := 'Impacto localizado';
  end;

  impacto.exito := exito;
  impacto.motivo := motivo;
  impacto.dt := dt;
  impacto.distancia := x_impacto;
  impacto.velocidad := v_impacto;
  impacto.evaluaciones_rk4 := evaluaciones_rk4;

  refinar_impacto := impacto;
end;

{ -----------------------------------------------------------------------------
  simular_caida (seccion 9.6, diagrama 04)

  Proposito:
    Calcular el tiempo y la velocidad de llegada al suelo para una masa total,
    una altura y un beta fijos, partiendo del reposo (seccion 9.4). Avanza con
    paso_rk4 de duracion fija h; cuando un paso alcanza o supera la altura,
    conserva el estado anterior y delega en refinar_impacto la localizacion
    del instante de llegada (seccion 9.5).

  Entradas:
    masa          : masa total, en kg.
    altura        : altura del salto, en m.
    beta          : constante de resistencia, en kg/s.
    configuracion : parametros numericos (paso_maximo, factor_paso,
                    max_pasos, tolerancia_tiempo y max_refinamientos).

  Salida (resultado_caida):
    exito     : verdadero solo si se localizo un impacto valido.
    motivo    : "Impacto localizado" o la causa del fallo.
    t         : tiempo de llegada, en s.
    x         : distancia recorrida al llegar (aproxima la altura), en m.
    v         : velocidad de llegada, en m/s.
    pasos_rk4 : total de llamadas a paso_rk4, bucle principal mas
                refinamiento (contador fuera del diseno).

  Precondiciones (seccion 9.4):
    Entradas finitas; masa > 0; altura > 0; beta >= 0; configuracion numerica
    valida (valores positivos). Se validan antes de llamar.

  Postcondiciones:
    t, x y v solo representan un impacto cuando exito es verdadero (9.6).
  ----------------------------------------------------------------------------- }
function simular_caida(
  const masa, altura, beta: Double;
  const configuracion: configuracion_numerica
): resultado_caida;
var
  { Estado de la caida: tiempo (s), distancia (m) y velocidad (m/s). }
  t, x, v: Double;
  { Paso temporal fijo de la simulacion, en s, y estado tras un paso. }
  h, h_limite: Double;
  x_nuevo, v_nuevo: Double;
  { Pasos RK4 del bucle principal; se compara con max_pasos (Int64). }
  pasos: Int64;
  terminado, exito: Boolean;
  motivo: String;
  impacto: resultado_impacto;
  { Contador fuera del diseno (solo informativo, ver tipos.pas). }
  evaluaciones_refinamiento: LongInt;
  resultado: resultado_caida;
begin
  t := 0.0;
  x := 0.0;
  v := 0.0;
  pasos := 0;

  terminado := False;
  exito := False;
  motivo := 'Limite de pasos alcanzado';
  evaluaciones_refinamiento := 0;

  h := configuracion.paso_maximo;

  { Con resistencia, el paso se limita a una fraccion del tiempo
    caracteristico masa / beta (seccion 9.3). El diseno escribe la fraccion
    como el literal 0.2; aqui se toma de configuracion.factor_paso (valor por
    defecto 0.2, ver tipos.pas). Con beta = 0 se conserva h. }
  if beta > 0.0 then
  begin
    h_limite := configuracion.factor_paso * masa / beta;
    if (not es_finito(h_limite)) or (h_limite < h) then
      h := h_limite;
  end;

  { Un paso no finito o no positivo impediria avanzar. }
  if (not es_finito(h)) or (h <= 0.0) then
  begin
    terminado := True;
    motivo := 'Paso temporal invalido';
  end;

  while (not terminado) and (pasos < configuracion.max_pasos) do
  begin
    paso_rk4(x, v, masa, beta, h, x_nuevo, v_nuevo);
    Inc(pasos);

    if not (es_finito(x_nuevo) and es_finito(v_nuevo)) then
    begin
      terminado := True;
      motivo := 'Resultado numerico no finito';
    end
    else
    begin
      if x_nuevo >= altura then
      begin
        { El paso llego al suelo: se refina desde el estado anterior (x, v),
          que todavia no se ha reemplazado. }
        impacto := refinar_impacto(
          x, v, masa, beta, altura, h,
          configuracion.tolerancia_tiempo,
          configuracion.max_refinamientos
        );
        evaluaciones_refinamiento := impacto.evaluaciones_rk4;

        terminado := True;
        exito := impacto.exito;
        motivo := impacto.motivo;

        if exito then
        begin
          t := t + impacto.dt;
          x := impacto.distancia;
          v := impacto.velocidad;
        end;
      end
      else
      begin
        { Si sumar h ya no cambia t (h despreciable frente a t), el tiempo
          quedaria detenido y el bucle no terminaria por altura. }
        if (t + h) <= t then
        begin
          terminado := True;
          motivo := 'El tiempo no puede avanzar';
        end
        else
        begin
          x := x_nuevo;
          v := v_nuevo;
          t := t + h;
        end;
      end;
    end;
  end;

  resultado.exito := exito;
  resultado.motivo := motivo;
  resultado.t := t;
  resultado.x := x;
  resultado.v := v;
  resultado.pasos_rk4 := pasos + Int64(evaluaciones_refinamiento);

  simular_caida := resultado;
end;

end.

{ =============================================================================
  Archivo : busqueda.pas
  Proyecto: Simulacion de caida amortiguada (implementacion en Free Pascal)

  Proposito:
    Encontrar automaticamente la constante de resistencia beta que hace que la
    velocidad de llegada al suelo coincida, dentro de una tolerancia, con la
    velocidad objetivo. Beta lo calcula siempre el algoritmo: no es un dato
    del usuario ni un valor fijo en el codigo (modelo-matematico.md secc. 8).

  Relacion con el diseno (docs/disenno-algoritmo.md):
    - Secciones 10.1 a 10.6: buscar_beta
      (diagrama docs/diagramas/06-buscar-beta.svg).
    - Seccion 10.7: segunda de las dos bisecciones del algoritmo; aqui la
      variable buscada es beta y cada evaluacion es una simulacion completa.
    - Seccion 11: funcion pura, sin entrada/salida ni variables globales
      modificables; los datos viajan por parametros y resultados.
  ============================================================================= }
unit busqueda;

{$mode objfpc}{$H+}

interface

uses
  tipos;

{ Encuentra por viabilidad, expansion y biseccion un beta >= 0 que produzca
  una velocidad de impacto dentro de la tolerancia respecto al objetivo. }
function buscar_beta(
  const masa, altura, objetivo: Double;
  const configuracion: configuracion_numerica
): resultado_busqueda;

implementation

uses
  Math,
  constantes,
  simulacion;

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
  buscar_beta (seccion 10.6, diagrama 06)

  Proposito:
    Buscar un beta >= 0 tal que |v_impacto(beta) - objetivo| <= tolerancia.
    Primero comprueba la viabilidad con la caida libre (seccion 10.3); despues
    encierra la solucion duplicando un limite superior (seccion 10.4) y la
    refina por biseccion (seccion 10.5). La velocidad de impacto disminuye al
    aumentar beta: una velocidad excesiva pide mas resistencia.

  Entradas:
    masa          : masa total, en kg.
    altura        : altura del salto, en m.
    objetivo      : velocidad de llegada deseada, en m/s (8 / 3.6).
    configuracion : parametros numericos; aqui se usan tolerancia_velocidad,
                    max_expansiones y max_busqueda, y el resto llega a
                    simular_caida.

  Salida (resultado_busqueda):
    exito        : verdadero solo si se encontro beta con la tolerancia.
    motivo       : "Resistencia encontrada", "Objetivo alcanzado sin
                   resistencia" o la causa del fallo.
    beta         : beta encontrado (o el ultimo candidato), en kg/s.
    caida        : resultado de la ultima simulacion (tiempo, distancia y
                   velocidad de impacto).
    simulaciones : simulaciones ejecutadas (contador fuera del diseno).
    pasos_rk4    : suma de pasos_rk4 de esas simulaciones (contador fuera del
                   diseno).

  Precondiciones (seccion 10.6):
    masa > 0, altura > 0 y objetivo > 0, finitos; configuracion valida.
    Se validan antes de llamar.

  Postcondiciones:
    beta y caida solo deben presentarse como solucion cuando exito es
    verdadero. Con exito, beta >= 0 y |caida.v - objetivo| <= tolerancia.
  ----------------------------------------------------------------------------- }
function buscar_beta(
  const masa, altura, objetivo: Double;
  const configuracion: configuracion_numerica
): resultado_busqueda;
var
  exito, continuar, intervalo_encontrado: Boolean;
  motivo: String;
  { Candidato actual y limites del intervalo que encierra la solucion, kg/s. }
  beta, inferior, superior, medio: Double;
  { Tolerancia (m/s), velocidad de caida libre (m/s) y error de velocidad
    respecto al objetivo (m/s). }
  tolerancia, velocidad_libre, error: Double;
  resultado: resultado_caida;
  duplicaciones, iteraciones: LongInt;
  { Contadores fuera del diseno (solo informativos, ver tipos.pas). }
  simulaciones: LongInt;
  pasos_rk4: Int64;
  res_busqueda: resultado_busqueda;
begin
  exito := False;
  continuar := True;
  beta := 0.0;
  resultado := resultado_caida_vacio; { SIN_RESULTADO del diseno }
  motivo := 'Busqueda incompleta';
  simulaciones := 0;
  pasos_rk4 := 0;

  tolerancia := configuracion.tolerancia_velocidad;

  { -------------------------------------------------------------------------
    Viabilidad (seccion 10.3): con beta >= 0 la mayor velocidad de llegada
    posible es la de caida libre, raiz(2 * g * H).
    ------------------------------------------------------------------------- }
  velocidad_libre := Sqrt(2.0 * gravedad * altura);

  if not es_finito(velocidad_libre) then
  begin
    continuar := False;
    motivo := 'Fallo numerico al comprobar viabilidad';
  end
  else
  begin
    if velocidad_libre < (objetivo - tolerancia) then
    begin
      continuar := False;
      motivo := 'Velocidad objetivo inalcanzable';
    end
    else
    begin
      if Abs(velocidad_libre - objetivo) <= tolerancia then
      begin
        { El objetivo coincide con la caida libre: basta beta = 0 y se
          comprueba con una simulacion. }
        resultado := simular_caida(masa, altura, 0.0, configuracion);
        Inc(simulaciones);
        pasos_rk4 := pasos_rk4 + resultado.pasos_rk4;

        continuar := False;

        if resultado.exito then
        begin
          exito := Abs(resultado.v - objetivo) <= tolerancia;

          if exito then
            motivo := 'Objetivo alcanzado sin resistencia'
          else
            motivo := 'Revisar precision de la simulacion';
        end
        else
          motivo := resultado.motivo;
      end;
    end;
  end;

  if continuar then
  begin
    { -----------------------------------------------------------------------
      Construccion del intervalo (seccion 10.4). Con beta = 0 la velocidad es
      excesiva; el limite superior empieza en masa / (1 s) y se duplica hasta
      obtener una velocidad menor que el objetivo.
      ----------------------------------------------------------------------- }
    inferior := 0.0;
    superior := masa / tiempo_referencia;
    duplicaciones := 0;
    intervalo_encontrado := False;

    while continuar and (not intervalo_encontrado) do
    begin
      if (not es_finito(superior)) or (superior <= 0.0) then
      begin
        continuar := False;
        motivo := 'Limite superior invalido';
      end
      else
      begin
        beta := superior;
        resultado := simular_caida(masa, altura, beta, configuracion);
        Inc(simulaciones);
        pasos_rk4 := pasos_rk4 + resultado.pasos_rk4;

        if not resultado.exito then
        begin
          continuar := False;
          motivo := resultado.motivo;
        end;
      end;

      if continuar then
      begin
        error := resultado.v - objetivo;

        { Clasificacion del error: comprobar primero la tolerancia. }
        if Abs(error) <= tolerancia then
        begin
          exito := True;
          continuar := False;
          motivo := 'Resistencia encontrada';
        end
        else if error < 0.0 then
        begin
          { Velocidad insuficiente: la solucion queda encerrada entre
            inferior y superior. }
          intervalo_encontrado := True;
        end
        else
        begin
          { Velocidad todavia excesiva: hace falta mas resistencia. }
          if duplicaciones < configuracion.max_expansiones then
          begin
            superior := 2.0 * superior;
            Inc(duplicaciones);
          end
          else
          begin
            continuar := False;
            motivo := 'No se pudo encerrar la solucion';
          end;
        end;
      end;
    end;

    { -----------------------------------------------------------------------
      Biseccion (seccion 10.5). Invariante: con beta = inferior la velocidad
      es excesiva y con beta = superior es insuficiente.
      ----------------------------------------------------------------------- }
    iteraciones := 0;

    while continuar
          and intervalo_encontrado
          and (iteraciones < configuracion.max_busqueda) do
    begin
      medio := inferior + (superior - inferior) / 2.0;

      { El diseno pregunta "medio = inferior O medio = superior". Se expresa
        como "medio no esta estrictamente entre los extremos" para evitar
        igualdad directa entre reales; es equivalente porque
        inferior <= medio <= superior. }
      if not ((medio > inferior) and (medio < superior)) then
      begin
        continuar := False;
        motivo := 'No se puede reducir mas el intervalo';
      end
      else
      begin
        beta := medio;
        resultado := simular_caida(masa, altura, beta, configuracion);
        Inc(simulaciones);
        pasos_rk4 := pasos_rk4 + resultado.pasos_rk4;

        if not resultado.exito then
        begin
          continuar := False;
          motivo := resultado.motivo;
        end;
      end;

      if continuar then
      begin
        error := resultado.v - objetivo;

        { Clasificacion del error: comprobar primero la tolerancia. }
        if Abs(error) <= tolerancia then
        begin
          exito := True;
          continuar := False;
          motivo := 'Resistencia encontrada';
        end
        else if error > 0.0 then
          { Velocidad excesiva: la solucion tiene mas resistencia. }
          inferior := medio
        else
          { Velocidad insuficiente: la solucion tiene menos resistencia. }
          superior := medio;
      end;

      Inc(iteraciones);
    end;

    { Si continuar sigue verdadero, el bucle termino por agotar las
      iteraciones sin cumplir la tolerancia. }
    if continuar then
      motivo := 'Limite de iteraciones de busqueda alcanzado';
  end;

  res_busqueda.exito := exito;
  res_busqueda.motivo := motivo;
  res_busqueda.beta := beta;
  res_busqueda.caida := resultado;
  res_busqueda.simulaciones := simulaciones;
  res_busqueda.pasos_rk4 := pasos_rk4;

  buscar_beta := res_busqueda;
end;

end.

{ =============================================================================
  Archivo : modelo.pas
  Proyecto: Simulacion de caida amortiguada (implementacion en Free Pascal)

  Proposito:
    Contener el modelo fisico de la caida y su integracion numerica: la
    evaluacion de las derivadas del sistema dx/dt = v,
    dv/dt = g - (beta / m) * v, y un paso de Runge-Kutta de cuarto orden.

  Relacion con el diseno:
    - docs/modelo-matematico.md seccion 5: ecuaciones diferenciales del modelo.
    - docs/disenno-algoritmo.md seccion 7: calcular_derivadas
      (diagrama docs/diagramas/02-calcular-derivadas.svg).
    - docs/disenno-algoritmo.md seccion 8: paso_rk4
      (diagrama docs/diagramas/03-paso-rk4.svg).
    - Seccion 11: subprogramas puros sin entrada/salida ni variables globales
      modificables; los datos viajan por parametros.
  ============================================================================= }
unit modelo;

{$mode objfpc}{$H+}

interface

{ Evalua las derivadas dx/dt y dv/dt del modelo para una velocidad dada. }
procedure calcular_derivadas(
  const v, masa, beta: Double;
  out derivada_distancia, derivada_velocidad: Double
);

{ Avanza el estado (x, v) un paso temporal h mediante RK4. }
procedure paso_rk4(
  const x, v, masa, beta, h: Double;
  out x_nuevo, v_nuevo: Double
);

implementation

uses
  constantes;

{ -----------------------------------------------------------------------------
  calcular_derivadas (seccion 7, diagrama 02)

  Proposito:
    Evaluar las tasas de cambio del estado de la caida para una velocidad
    dada. Solo evalua; no modifica el estado ni avanza el tiempo.

  Forma:
    El diseno la describe como una FUNCION que devuelve el par
    (derivada_distancia, derivada_velocidad). Pascal no tiene tuplas y una
    funcion devuelve un solo valor, asi que se implementa como procedimiento
    con dos parametros out. No tiene efectos secundarios.

  Entradas:
    v    : velocidad hacia abajo, en m/s.
    masa : masa total (paracaidista + equipo), en kg.
    beta : constante de resistencia del paracaidas, en kg/s.

  Salidas:
    derivada_distancia : dx/dt = v, en m/s.
    derivada_velocidad : dv/dt = g - (beta / masa) * v, en m/s^2.

  Precondiciones:
    masa > 0 y finita; beta >= 0 y finita; v finita.

  Postcondiciones:
    Con entradas que cumplen las precondiciones, ambas salidas son finitas
    salvo desbordamiento en beta / masa; quien llama verifica la finitud de
    los resultados, como hacen simular_caida y refinar_impacto.
  ----------------------------------------------------------------------------- }
procedure calcular_derivadas(
  const v, masa, beta: Double;
  out derivada_distancia, derivada_velocidad: Double
);
begin
  derivada_distancia := v;
  derivada_velocidad := gravedad - (beta / masa) * v;
end;

{ -----------------------------------------------------------------------------
  paso_rk4 (seccion 8, diagrama 03)

  Proposito:
    Avanzar el estado (x, v) un intervalo de duracion h con el metodo de
    Runge-Kutta de cuarto orden. Los valores k son pendientes y no incluyen
    el factor h (convencion de la seccion 8). Como las derivadas no dependen
    de la posicion ni del tiempo, cada evaluacion solo necesita la velocidad
    intermedia (v2, v3, v4).

  Entradas:
    x    : distancia recorrida hacia abajo al inicio del paso, en m.
    v    : velocidad hacia abajo al inicio del paso, en m/s.
    masa : masa total, en kg.
    beta : constante de resistencia, en kg/s.
    h    : duracion del paso temporal, en s.

  Salidas:
    x_nuevo : distancia al final del paso, en m.
    v_nuevo : velocidad al final del paso, en m/s.

  Precondiciones:
    masa > 0; beta >= 0; x, v y h finitos; h >= 0. Las salidas deben ser
    variables distintas de las entradas.

  Postcondiciones:
    x y v no se modifican (const): las cuatro evaluaciones parten del mismo
    estado y el estado nuevo se calcula al final. El tiempo no se actualiza
    aqui; eso corresponde a simular_caida.
  ----------------------------------------------------------------------------- }
procedure paso_rk4(
  const x, v, masa, beta, h: Double;
  out x_nuevo, v_nuevo: Double
);
var
  { Pendientes de distancia (k1x..k4x, en m/s) y de velocidad
    (k1v..k4v, en m/s^2), y velocidades intermedias (v2..v4, en m/s). }
  k1x, k1v: Double;
  k2x, k2v: Double;
  k3x, k3v: Double;
  k4x, k4v: Double;
  v2, v3, v4: Double;
begin
  { Primera evaluacion: al inicio del intervalo. }
  calcular_derivadas(v, masa, beta, k1x, k1v);

  { Segunda evaluacion: a mitad del intervalo con la pendiente k1. }
  v2 := v + (h / 2.0) * k1v;
  calcular_derivadas(v2, masa, beta, k2x, k2v);

  { Tercera evaluacion: a mitad del intervalo con la pendiente k2. }
  v3 := v + (h / 2.0) * k2v;
  calcular_derivadas(v3, masa, beta, k3x, k3v);

  { Cuarta evaluacion: al final del intervalo con la pendiente k3. }
  v4 := v + h * k3v;
  calcular_derivadas(v4, masa, beta, k4x, k4v);

  { Actualizacion con el promedio ponderado de las cuatro pendientes. }
  x_nuevo := x + (h / 6.0) * (k1x + 2.0 * k2x + 2.0 * k3x + k4x);
  v_nuevo := v + (h / 6.0) * (k1v + 2.0 * k2v + 2.0 * k3v + k4v);
end;

end.

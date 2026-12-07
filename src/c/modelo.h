/* ============================================================================
 * Archivo : modelo.h
 * Proyecto: Simulacion de caida amortiguada (implementacion en C11)
 *
 * Proposito:
 *   Declarar el modelo fisico de la caida y su integracion numerica: la
 *   evaluacion de las derivadas del sistema dx/dt = v,
 *   dv/dt = g - (beta / m) * v, y un paso de Runge-Kutta de cuarto orden.
 *
 * Relacion con el diseno:
 *   - docs/modelo-matematico.md (seccion 5): ecuaciones diferenciales.
 *   - docs/disenno-algoritmo.md (seccion 7): calcular_derivadas
 *     (diagrama docs/diagramas/02-calcular-derivadas.svg).
 *   - docs/disenno-algoritmo.md (seccion 8): paso_rk4
 *     (diagrama docs/diagramas/03-paso-rk4.svg).
 *   - Seccion 11: las funciones son puras en sus efectos; no leen ni imprimen
 *     datos y no usan variables globales modificables.
 * ========================================================================== */

#ifndef MODELO_H
#define MODELO_H

/* ----------------------------------------------------------------------------
 * calcular_derivadas (seccion 7, diagrama 02)
 *
 * Proposito:
 *   Evaluar las tasas de cambio del estado de la caida para una velocidad
 *   dada. Solo evalua; no modifica el estado ni avanza el tiempo.
 *
 * Entradas:
 *   v    : velocidad hacia abajo, en m/s.
 *   masa : masa total (paracaidista + equipo), en kg.
 *   beta : constante de resistencia del paracaidas, en kg/s.
 *
 * Salidas:
 *   derivada_distancia : puntero donde se escribe dx/dt = v, en m/s.
 *   derivada_velocidad : puntero donde se escribe dv/dt = g - (beta / masa) * v,
 *                        en m/s^2.
 *
 * Precondiciones:
 *   masa > 0 y finita; beta >= 0 y finita; v finita; punteros no nulos.
 *
 * Unidades:
 *   v [m/s], masa [kg], beta [kg/s], derivada_distancia [m/s],
 *   derivada_velocidad [m/s^2].
 * -------------------------------------------------------------------------- */
void calcular_derivadas(double v, double masa, double beta,
                        double *derivada_distancia, double *derivada_velocidad);

/* ----------------------------------------------------------------------------
 * paso_rk4 (seccion 8, diagrama 03)
 *
 * Proposito:
 *   Avanzar el estado (x, v) un intervalo de duracion h con el metodo de
 *   Runge-Kutta de cuarto orden. Los valores k son pendientes y no incluyen
 *   el factor h (convencion de la seccion 8).
 *
 * Entradas:
 *   x    : distancia recorrida hacia abajo al inicio del paso, en m.
 *   v    : velocidad hacia abajo al inicio del paso, en m/s.
 *   masa : masa total, en kg.
 *   beta : constante de resistencia, en kg/s.
 *   h    : duracion del paso temporal, en s.
 *
 * Salidas:
 *   x_nuevo : puntero a la distancia al final del paso, en m.
 *   v_nuevo : puntero a la velocidad al final del paso, en m/s.
 *
 * Precondiciones:
 *   masa > 0; beta >= 0; x, v y h finitos; h >= 0; x_nuevo y v_nuevo no nulos
 *   y distintos de otras salidas.
 *
 * Unidades:
 *   x [m], v [m/s], masa [kg], beta [kg/s], h [s], x_nuevo [m], v_nuevo [m/s].
 * -------------------------------------------------------------------------- */
void paso_rk4(double x, double v, double masa, double beta, double h,
              double *x_nuevo, double *v_nuevo);

#endif /* MODELO_H */

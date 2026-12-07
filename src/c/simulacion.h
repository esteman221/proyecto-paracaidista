/* ============================================================================
 * Archivo : simulacion.h
 * Proyecto: Simulacion de caida amortiguada (implementacion en C11)
 *
 * Proposito:
 *   Declarar la simulacion de una caida completa desde el reposo con beta
 *   fijo, avanzando con pasos RK4 hasta llegar al suelo, y la localizacion
 *   del instante de llegada dentro del ultimo paso.
 *
 * Relacion con el diseno (docs/disenno-algoritmo.md):
 *   - Secciones 9.1 a 9.6: simular_caida
 *     (diagrama docs/diagramas/04-simular-caida.svg).
 *   - Secciones 9.5 y 9.7: refinar_impacto
 *     (diagrama docs/diagramas/05-refinar-impacto.svg).
 *   - Seccion 11: funciones puras en sus efectos, sin entrada/salida ni
 *     variables globales modificables.
 * ========================================================================== */

#ifndef SIMULACION_H
#define SIMULACION_H

#include "tipos.h"

/* ----------------------------------------------------------------------------
 * refinar_impacto (seccion 9.7, diagrama 05)
 *
 * Proposito:
 *   Encontrar por biseccion el tiempo adicional dt, entre 0 y h, en el que
 *   la distancia recorrida alcanza la altura. Todas las evaluaciones parten
 *   del mismo estado (x, v) anterior al impacto.
 *
 * Entradas:
 *   x                 : distancia recorrida antes del impacto, en m.
 *   v                 : velocidad antes del impacto, en m/s.
 *   masa              : masa total, en kg.
 *   beta              : constante de resistencia, en kg/s.
 *   altura            : altura del salto, en m.
 *   h                 : duracion del paso que alcanzo el suelo, en s.
 *   tolerancia_tiempo : ancho maximo aceptado del intervalo, en s.
 *   max_refinamientos : maximo de iteraciones de biseccion.
 *
 * Salida (resultado_impacto):
 *   exito            : verdadero si el intervalo quedo dentro de tolerancia
 *                      y el estado final es finito.
 *   motivo           : "Impacto localizado" o la causa del fallo.
 *   dt               : tiempo adicional desde el estado (x, v), en s.
 *   distancia        : distancia en el instante de impacto, en m.
 *   velocidad        : velocidad en el instante de impacto, en m/s.
 *   evaluaciones_rk4 : llamadas a paso_rk4 (contador fuera del diseno).
 *
 * Precondiciones (seccion 9.7):
 *   x < altura; un paso RK4 de duracion h desde (x, v) alcanza o supera la
 *   altura; tolerancia_tiempo > 0; max_refinamientos > 0; entradas finitas.
 *
 * Unidades:
 *   x [m], v [m/s], masa [kg], beta [kg/s], altura [m], h [s],
 *   tolerancia_tiempo [s], dt [s], distancia [m], velocidad [m/s].
 * -------------------------------------------------------------------------- */
resultado_impacto refinar_impacto(double x, double v, double masa, double beta,
                                  double altura, double h,
                                  double tolerancia_tiempo,
                                  int max_refinamientos);

/* ----------------------------------------------------------------------------
 * simular_caida (seccion 9.6, diagrama 04)
 *
 * Proposito:
 *   Calcular el tiempo y la velocidad de llegada al suelo para una masa
 *   total, una altura y un beta fijos, partiendo del reposo (seccion 9.4).
 *
 * Entradas:
 *   masa          : masa total, en kg.
 *   altura        : altura del salto, en m.
 *   beta          : constante de resistencia, en kg/s.
 *   configuracion : parametros numericos del algoritmo.
 *
 * Salida (resultado_caida):
 *   exito     : verdadero solo si se localizo un impacto valido.
 *   motivo    : "Impacto localizado" o la causa del fallo.
 *   t         : tiempo de llegada, en s.
 *   x         : distancia recorrida al llegar (aproxima la altura), en m.
 *   v         : velocidad de llegada, en m/s.
 *   pasos_rk4 : total de llamadas a paso_rk4 (contador fuera del diseno).
 *
 * Precondiciones (seccion 9.4):
 *   Entradas finitas; masa > 0; altura > 0; beta >= 0; configuracion valida.
 *
 * Unidades:
 *   masa [kg], altura [m], beta [kg/s], t [s], x [m], v [m/s].
 * -------------------------------------------------------------------------- */
resultado_caida simular_caida(double masa, double altura, double beta,
                              configuracion_numerica configuracion);

#endif /* SIMULACION_H */

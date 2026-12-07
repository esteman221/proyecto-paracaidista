/* ============================================================================
 * Archivo : solucion_analitica.h
 * Proyecto: Simulacion de caida amortiguada (pruebas de la implementacion en
 *           C11)
 *
 * Proposito:
 *   Declarar la solucion exacta del modelo y las cotas de error con que se
 *   comparan los resultados numericos:
 *     - velocidad y distancia en un instante, y tiempo de llegada al suelo;
 *     - el paso temporal que elige el diseno;
 *     - una estimacion del error global de RK4 con paso fijo y las cotas del
 *       tiempo, la distancia y la velocidad de un impacto simulado;
 *     - el espaciado entre reales IEEE (equivalente a spacing en Fortran).
 *   Solo lo usan las pruebas; el programa no depende de este modulo.
 *
 * Relacion con el diseno:
 *   - docs/modelo-matematico.md seccion 9: soluciones analiticas para
 *     beta > 0 y para beta = 0 (caida libre).
 *   - docs/modelo-matematico.md seccion 6: el impacto ocurre cuando x(T) = H.
 *   - docs/disenno-algoritmo.md seccion 8: RK4 con pendientes sin el factor h.
 *   - docs/disenno-algoritmo.md seccion 9.3: seleccion del paso.
 *   - docs/disenno-algoritmo.md seccion 9.7: la distancia final aproxima la
 *     altura y la precision tambien depende del error acumulado por RK4.
 *   - Seccion 11: funciones puras, sin variables globales modificables.
 * ========================================================================== */

#ifndef SOLUCION_ANALITICA_H
#define SOLUCION_ANALITICA_H

#include <stdint.h>

#include "tipos.h"

/* ----------------------------------------------------------------------------
 * espaciado
 *
 * Proposito:
 *   Calcular la distancia entre |x| y el siguiente numero representable en
 *   doble precision hacia el infinito (equivalente a spacing(x) en Fortran).
 *
 * Entradas:
 *   x : numero real finito.
 *
 * Salida:
 *   Distancia al siguiente representable (> 0).
 * -------------------------------------------------------------------------- */
double espaciado(double x);

/* ----------------------------------------------------------------------------
 * velocidad_analitica (modelo-matematico.md seccion 9)
 *
 * Proposito:
 *   Velocidad exacta del modelo partiendo del reposo.
 *
 * Entradas:
 *   t    : tiempo desde el inicio del salto, en s (t >= 0).
 *   masa : masa total, en kg (> 0).
 *   beta : constante de resistencia, en kg/s (>= 0).
 *
 * Salida:
 *   Velocidad hacia abajo, en m/s.
 * -------------------------------------------------------------------------- */
double velocidad_analitica(double t, double masa, double beta);

/* ----------------------------------------------------------------------------
 * distancia_analitica (modelo-matematico.md seccion 9)
 *
 * Proposito:
 *   Distancia exacta recorrida partiendo del reposo.
 *
 * Entradas:
 *   t    : tiempo desde el inicio del salto, en s (t >= 0).
 *   masa : masa total, en kg (> 0).
 *   beta : constante de resistencia, en kg/s (>= 0).
 *
 * Salida:
 *   Distancia recorrida hacia abajo, en m.
 * -------------------------------------------------------------------------- */
double distancia_analitica(double t, double masa, double beta);

/* ----------------------------------------------------------------------------
 * tiempo_impacto_analitico (modelo-matematico.md seccion 6)
 *
 * Proposito:
 *   Resolver x(T) = H para obtener el instante exacto del impacto.
 *
 * Entradas:
 *   masa   : masa total, en kg (> 0).
 *   beta   : constante de resistencia, en kg/s (>= 0).
 *   altura : altura del salto, en m (> 0).
 *
 * Salida:
 *   Tiempo de llegada al suelo, en s, o NaN si Newton no converge.
 * -------------------------------------------------------------------------- */
double tiempo_impacto_analitico(double masa, double beta, double altura);

/* ----------------------------------------------------------------------------
 * paso_disenno (disenno-algoritmo.md seccion 9.3)
 *
 * Proposito:
 *   Paso temporal que el diseno elige para una simulacion:
 *   h = min(paso_maximo, factor_paso * masa / beta) con beta > 0, y
 *   h = paso_maximo con beta = 0.
 *
 * Entradas:
 *   masa          : masa total, en kg (> 0).
 *   beta          : constante de resistencia, en kg/s (>= 0).
 *   configuracion : parametros numericos (paso_maximo y factor_paso).
 *
 * Salida:
 *   Paso temporal, en s.
 * -------------------------------------------------------------------------- */
double paso_disenno(double masa, double beta,
                    configuracion_numerica configuracion);

/* ----------------------------------------------------------------------------
 * error_rk4_velocidad
 *
 * Proposito:
 *   Estimar el error global de la velocidad de RK4 tras integrar desde el
 *   reposo hasta el tiempo t con paso fijo h.
 *
 * Entradas:
 *   t    : tiempo final, en s (multiplo de h).
 *   masa : masa total, en kg (> 0).
 *   beta : constante de resistencia, en kg/s (>= 0).
 *   h    : paso temporal fijo, en s (> 0).
 *
 * Salida:
 *   Estimacion de |v_rk4(t) - v(t)|, en m/s.
 * -------------------------------------------------------------------------- */
double error_rk4_velocidad(double t, double masa, double beta, double h);

/* ----------------------------------------------------------------------------
 * error_rk4_distancia
 *
 * Proposito:
 *   Estimar el error global de la distancia de RK4 en las mismas condiciones
 *   que error_rk4_velocidad.
 *
 * Entradas: como error_rk4_velocidad.
 * Salida: estimacion de |x_rk4(t) - x(t)|, en m.
 * -------------------------------------------------------------------------- */
double error_rk4_distancia(double t, double masa, double beta, double h);

/* ----------------------------------------------------------------------------
 * redondeo_velocidad
 *
 * Proposito:
 *   Acotar el error de redondeo acumulado en la velocidad tras integrar con
 *   paso fijo desde el reposo.
 *
 * Entradas:
 *   pasos     : cantidad de pasos de la integracion.
 *   masa      : masa total, en kg (> 0).
 *   beta      : constante de resistencia, en kg/s (>= 0).
 *   h         : paso temporal, en s (> 0).
 *   velocidad : mayor velocidad de la integracion, en m/s.
 *
 * Salida:
 *   Cota del error de redondeo de v, en m/s.
 * -------------------------------------------------------------------------- */
double redondeo_velocidad(int64_t pasos, double masa, double beta, double h,
                          double velocidad);

/* ----------------------------------------------------------------------------
 * cotas_impacto
 *
 * Proposito:
 *   Acotar cuanto pueden diferir del impacto exacto el tiempo, la distancia
 *   y la velocidad que devuelve simular_caida (o la caida final de
 *   buscar_beta).
 *
 * Entradas:
 *   masa, beta, altura : datos de la simulacion (kg, kg/s, m).
 *   h                  : paso temporal de la simulacion, en s.
 *   pasos              : total de llamadas a paso_rk4 (pasos_rk4).
 *   tolerancia_tiempo  : tolerancia temporal del impacto, en s.
 *
 * Salidas:
 *   cota_tiempo    : puntero a la cota de |t - T|, en s.
 *   cota_distancia : puntero a la cota de |x - H|, en m.
 *   cota_velocidad : puntero a la cota de |v - v(T)|, en m/s.
 *
 * Precondiciones:
 *   cota_tiempo, cota_distancia y cota_velocidad no nulos.
 * -------------------------------------------------------------------------- */
void cotas_impacto(double masa, double beta, double altura, double h,
                   int64_t pasos, double tolerancia_tiempo,
                   double *cota_tiempo, double *cota_distancia,
                   double *cota_velocidad);

#endif /* SOLUCION_ANALITICA_H */

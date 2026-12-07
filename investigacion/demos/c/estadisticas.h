/* ============================================================================
 * Archivo : estadisticas.h
 * Proyecto: Simulacion de caida amortiguada (demo de la pregunta de
 *           investigacion en C11)
 *
 * Proposito:
 *   Declarar funciones puras para resumir los tiempos medidos por el demo de
 *   latencia: media, minimo, maximo, mediana y desviacion estandar muestral.
 * ============================================================================ */
#ifndef ESTADISTICAS_H
#define ESTADISTICAS_H

#include <stddef.h>

/* ----------------------------------------------------------------------------
 * media
 *
 * Proposito:
 *   Calcular el promedio aritmetico de un arreglo de mediciones.
 *
 * Entradas:
 *   valores : arreglo de n mediciones (por ejemplo, tiempos en ms).
 *   n       : cantidad de elementos del arreglo.
 *
 * Salida:
 *   Promedio en las mismas unidades de valores; 0.0 si n == 0 o valores == NULL.
 * ---------------------------------------------------------------------------- */
double media(const double *valores, size_t n);

/* ----------------------------------------------------------------------------
 * minimo
 *
 * Proposito:
 *   Obtener el menor valor de un arreglo de mediciones.
 *
 * Entradas:
 *   valores : arreglo de n mediciones.
 *   n       : cantidad de elementos del arreglo.
 *
 * Salida:
 *   Valor minimo; 0.0 si n == 0 o valores == NULL.
 * ---------------------------------------------------------------------------- */
double minimo(const double *valores, size_t n);

/* ----------------------------------------------------------------------------
 * maximo
 *
 * Proposito:
 *   Obtener el mayor valor de un arreglo de mediciones.
 *
 * Entradas:
 *   valores : arreglo de n mediciones.
 *   n       : cantidad de elementos del arreglo.
 *
 * Salida:
 *   Valor maximo; 0.0 si n == 0 o valores == NULL.
 * ---------------------------------------------------------------------------- */
double maximo(const double *valores, size_t n);

/* ----------------------------------------------------------------------------
 * mediana
 *
 * Proposito:
 *   Calcular la mediana de un arreglo de mediciones sin modificar el arreglo
 *   original (trabaja sobre una copia temporal ordenada por insercion).
 *
 * Entradas:
 *   valores : arreglo de n mediciones.
 *   n       : cantidad de elementos del arreglo.
 *
 * Salida:
 *   Mediana en las mismas unidades; 0.0 si n == 0, valores == NULL o falla la
 *   reserva temporal.
 * ---------------------------------------------------------------------------- */
double mediana(const double *valores, size_t n);

/* ----------------------------------------------------------------------------
 * desviacion_estandar
 *
 * Proposito:
 *   Calcular la desviacion estandar muestral (divisor n - 1).
 *
 * Entradas:
 *   valores : arreglo de n mediciones.
 *   n       : cantidad de elementos del arreglo.
 *
 * Salida:
 *   Desviacion estandar muestral; 0.0 si n < 2 o valores == NULL.
 * ---------------------------------------------------------------------------- */
double desviacion_estandar(const double *valores, size_t n);

#endif

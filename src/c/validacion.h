/* ============================================================================
 * Archivo : validacion.h
 * Proyecto: Simulacion de caida amortiguada (implementacion en C11)
 *
 * Proposito:
 *   Declarar la validacion de los datos del usuario antes de iniciar la
 *   busqueda de beta, y el calculo de la masa total.
 *
 * Relacion con el diseno (docs/disenno-algoritmo.md):
 *   - Seccion 2 "Entradas del usuario": valores finitos; masa del
 *     paracaidista y altura positivas; masa del equipo cero o positiva.
 *   - Seccion 5: validar_datos devuelve el indicador de validez, la causa
 *     del error y la masa total.
 *   - Diagrama docs/diagramas/07-entrada-datos.svg, parte validar_datos.
 *   - Seccion 11: logica pura sin lectura ni impresion.
 * ========================================================================== */

#ifndef VALIDACION_H
#define VALIDACION_H

#include <stdbool.h>

#include "constantes.h"

/* ----------------------------------------------------------------------------
 * validar_datos (secciones 2 y 5, diagrama 07)
 *
 * Proposito:
 *   Verificar que los tres datos sean finitos y tengan signos validos, y
 *   calcular la masa total comprobando que la suma tambien sea finita.
 *
 * Entradas:
 *   masa_persona : masa del paracaidista, en kg.
 *   masa_equipo  : masa del equipo, en kg.
 *   altura       : altura inicial del salto, en m.
 *
 * Salidas:
 *   valido     : puntero a booleano, verdadero solo si cumple todo.
 *   motivo     : arreglo donde se escribe "Datos validos" o la causa.
 *   masa_total : puntero donde se escribe masa_persona + masa_equipo, en kg.
 *                Solo debe usarse cuando *valido es verdadero.
 *
 * Precondiciones:
 *   valido y masa_total no nulos; motivo con capacidad de LARGO_MOTIVO.
 *   Cualquier valor double (incluso infinito o NaN) es aceptado en las
 *   entradas reales para su clasificacion.
 *
 * Unidades:
 *   masa_persona [kg], masa_equipo [kg], altura [m], masa_total [kg].
 * -------------------------------------------------------------------------- */
void validar_datos(double masa_persona, double masa_equipo, double altura,
                   bool *valido, char motivo[LARGO_MOTIVO],
                   double *masa_total);

#endif /* VALIDACION_H */

/* ============================================================================
 * Archivo : entrada_salida.h
 * Proyecto: Simulacion de caida amortiguada (implementacion en C11)
 *
 * Proposito:
 *   Declarar toda la comunicacion con la consola: solicitar y leer los datos
 *   del usuario, convertir el texto leido en numeros reales y presentar los
 *   resultados o la causa de un error.
 *
 * Relacion con el diseno (docs/disenno-algoritmo.md):
 *   - Seccion 2 "Entradas del usuario": masa de la persona, masa del equipo y
 *     altura, que deben ser numericas.
 *   - Secciones 3 y 5: mostrar_resultados recibe beta y el resultado de la
 *     caida; leer_datos devuelve las masas, la altura y lectura_correcta.
 *   - Diagramas docs/diagramas/07-entrada-datos.svg y
 *     08-mostrar-resultados.svg.
 *   - Diagrama docs/diagramas/01-main.svg: bloques de error con mostrar_error.
 *   - Seccion 11: el nucleo numerico y la validacion no dependen de este
 *     modulo.
 * ========================================================================== */

#ifndef ENTRADA_SALIDA_H
#define ENTRADA_SALIDA_H

#include <stdbool.h>

#include "tipos.h"

/* ----------------------------------------------------------------------------
 * convertir_texto_a_real (diagrama 07)
 *
 * Proposito:
 *   Convertir un texto en un numero real solo si todo el texto representa un
 *   unico numero. Tolera espacios/tabuladores en los extremos, punto decimal,
 *   exponentes e/E/d/D e Inf/Infinity/NaN; rechaza hexadecimales (0x),
 *   signos fuera de lugar y texto sobrante.
 *
 * Entradas:
 *   texto : cadena terminada en nulo con la entrada a convertir.
 *
 * Salidas:
 *   valor    : puntero donde se guarda el numero leido (0.0 si falla).
 *   correcto : puntero a booleano, verdadero solo si la conversion es valida.
 *
 * Precondiciones:
 *   valor y correcto no nulos.
 *
 * Unidades:
 *   Las mismas que tenga el dato representado por texto.
 * -------------------------------------------------------------------------- */
void convertir_texto_a_real(const char *texto, double *valor, bool *correcto);

/* ----------------------------------------------------------------------------
 * leer_datos (seccion 5, diagrama 07)
 *
 * Proposito:
 *   Solicitar los tres datos del problema en la entrada estandar, capturarlos
 *   y convertirlos a numeros reales.
 *
 * Entradas:
 *   Tres lineas de stdin: masa de la persona (kg), masa del equipo (kg) y
 *   altura inicial (m).
 *
 * Salidas:
 *   masa_persona     : puntero a la masa del paracaidista, en kg.
 *   masa_equipo      : puntero a la masa del equipo, en kg.
 *   altura           : puntero a la altura inicial, en m.
 *   lectura_correcta : puntero a booleano, verdadero solo si las tres
 *                      entradas se capturaron y convirtieron correctamente.
 *
 * Precondiciones:
 *   Punteros no nulos.
 *
 * Unidades:
 *   masa_persona [kg], masa_equipo [kg], altura [m].
 * -------------------------------------------------------------------------- */
void leer_datos(double *masa_persona, double *masa_equipo, double *altura,
                bool *lectura_correcta);

/* ----------------------------------------------------------------------------
 * mostrar_resultados (secciones 3 y 5, diagrama 08)
 *
 * Proposito:
 *   Presentar en stdout la solucion encontrada: beta, tiempo hasta el
 *   impacto, distancia descendida y velocidad de impacto en m/s y en km/h.
 *
 * Entradas:
 *   beta      : constante de resistencia encontrada, en kg/s.
 *   resultado : resultado de la simulacion final.
 *
 * Salidas:
 *   Texto formateado en stdout.
 *
 * Precondiciones (diagrama 08):
 *   La busqueda y la simulacion final fueron exitosas.
 *
 * Unidades:
 *   beta [kg/s], resultado.t [s], resultado.x [m], resultado.v [m/s].
 * -------------------------------------------------------------------------- */
void mostrar_resultados(double beta, resultado_caida resultado);

/* ----------------------------------------------------------------------------
 * mostrar_error (diagrama 01)
 *
 * Proposito:
 *   Informar la causa por la que no se obtuvo un resultado, escribiendo una
 *   linea en blanco en stdout y "Error: <mensaje>" en stderr.
 *
 * Entradas:
 *   mensaje : causa del error, en ASCII y sin tildes.
 *
 * Salidas:
 *   Linea en blanco en stdout y mensaje en stderr.
 *
 * Precondiciones:
 *   mensaje no nulo.
 * -------------------------------------------------------------------------- */
void mostrar_error(const char *mensaje);

#endif /* ENTRADA_SALIDA_H */

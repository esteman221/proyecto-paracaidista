/* ============================================================================
 * Archivo : aserciones.h
 * Proyecto: Simulacion de caida amortiguada (pruebas de la implementacion en
 *           C11)
 *
 * Proposito:
 *   Declarar las verificaciones que usan todos los programas de prueba. Cada
 *   una compara un valor obtenido con el esperado, escribe una linea que
 *   empieza con "OK  " o con "FALLA " seguida del nombre de la prueba y, si
 *   falla, suma 1 al contador de fallas que recibe.
 *
 * Relacion con el diseno:
 *   - No prueba ninguna funcion del diseno: es la infraestructura comun de
 *     pruebas/c/prueba_*.c.
 *   - ejecutar_pruebas.sh cuenta las lineas que empiezan con "OK  " y con
 *     "FALLA " para el resumen; por eso ese prefijo no debe cambiar.
 *   - Como en el codigo de produccion (docs/disenno-algoritmo.md seccion 11),
 *     no hay variables globales modificables: el contador de fallas pertenece
 *     a cada programa y viaja como puntero.
 * ========================================================================== */

#ifndef ASERCIONES_H
#define ASERCIONES_H

#include <stdbool.h>
#include <stdint.h>

/* ----------------------------------------------------------------------------
 * verificar_cercano
 *
 * Proposito:
 *   Comprobar que |obtenido - esperado| <= tolerancia (tolerancia absoluta,
 *   en las unidades del valor). Con tolerancia 0 exige igualdad exacta sin
 *   comparar reales con "==" (-Wfloat-equal).
 *
 * Entradas:
 *   nombre     : descripcion de la prueba (ASCII).
 *   obtenido   : valor calculado por el codigo probado.
 *   esperado   : valor de referencia.
 *   tolerancia : diferencia absoluta maxima aceptada (>= 0).
 *
 * Entradas y salidas:
 *   fallos : puntero al contador de fallas; aumenta en 1 si falla.
 *
 * Precondiciones:
 *   nombre y fallos no nulos.
 * -------------------------------------------------------------------------- */
void verificar_cercano(const char *nombre, double obtenido, double esperado,
                       double tolerancia, int *fallos);

/* ----------------------------------------------------------------------------
 * verificar_verdadero
 *
 * Proposito:
 *   Comprobar que una condicion logica se cumple.
 *
 * Entradas:
 *   nombre    : descripcion de la prueba (ASCII).
 *   condicion : condicion que debe ser verdadera.
 *
 * Entradas y salidas:
 *   fallos : puntero al contador de fallas; aumenta en 1 si es falsa.
 *
 * Precondiciones:
 *   nombre y fallos no nulos.
 * -------------------------------------------------------------------------- */
void verificar_verdadero(const char *nombre, bool condicion, int *fallos);

/* ----------------------------------------------------------------------------
 * verificar_texto
 *
 * Proposito:
 *   Comprobar que una cadena coincide exactamente con la esperada.
 *
 * Entradas:
 *   nombre   : descripcion de la prueba (ASCII).
 *   obtenido : texto producido por el codigo probado.
 *   esperado : texto exacto que se espera.
 *
 * Entradas y salidas:
 *   fallos : puntero al contador de fallas; aumenta en 1 si difieren.
 *
 * Precondiciones:
 *   nombre, obtenido, esperado y fallos no nulos.
 * -------------------------------------------------------------------------- */
void verificar_texto(const char *nombre, const char *obtenido,
                     const char *esperado, int *fallos);

/* ----------------------------------------------------------------------------
 * verificar_entero
 *
 * Proposito:
 *   Comprobar que un entero (por ejemplo, un contador de evaluaciones o de
 *   simulaciones) es exactamente el esperado.
 *
 * Entradas:
 *   nombre   : descripcion de la prueba (ASCII).
 *   obtenido : valor calculado por el codigo probado.
 *   esperado : valor exacto que se espera.
 *
 * Entradas y salidas:
 *   fallos : puntero al contador de fallas; aumenta en 1 si difieren.
 *
 * Precondiciones:
 *   nombre y fallos no nulos.
 * -------------------------------------------------------------------------- */
void verificar_entero(const char *nombre, int64_t obtenido, int64_t esperado,
                      int *fallos);

#endif /* ASERCIONES_H */

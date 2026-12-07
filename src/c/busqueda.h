/* ============================================================================
 * Archivo : busqueda.h
 * Proyecto: Simulacion de caida amortiguada (implementacion en C11)
 *
 * Proposito:
 *   Declarar la busqueda automatica de la constante de resistencia beta que
 *   hace que la velocidad de llegada al suelo coincida, dentro de una
 *   tolerancia, con la velocidad objetivo.
 *
 * Relacion con el diseno (docs/disenno-algoritmo.md):
 *   - Secciones 10.1 a 10.6: buscar_beta
 *     (diagrama docs/diagramas/06-buscar-beta.svg).
 *   - Seccion 11: funcion pura en sus efectos, sin entrada/salida ni
 *     variables globales modificables.
 * ========================================================================== */

#ifndef BUSQUEDA_H
#define BUSQUEDA_H

#include "tipos.h"

/* ----------------------------------------------------------------------------
 * buscar_beta (seccion 10.6, diagrama 06)
 *
 * Proposito:
 *   Buscar un beta >= 0 tal que |v_impacto(beta) - objetivo| <= tolerancia.
 *   Primero comprueba la viabilidad con la caida libre (seccion 10.3); luego
 *   encierra la solucion duplicando un limite superior (10.4) y la refina
 *   por biseccion (10.5).
 *
 * Entradas:
 *   masa          : masa total, en kg.
 *   altura        : altura del salto, en m.
 *   objetivo      : velocidad de llegada deseada, en m/s.
 *   configuracion : parametros numericos del algoritmo.
 *
 * Salida (resultado_busqueda):
 *   exito        : verdadero solo si se encontro beta dentro de la tolerancia.
 *   motivo       : "Resistencia encontrada", "Objetivo alcanzado sin
 *                  resistencia" o la causa del fallo.
 *   beta         : beta encontrado (o el ultimo candidato), en kg/s.
 *   caida        : resultado de la ultima simulacion.
 *   simulaciones : simulaciones ejecutadas (contador fuera del diseno).
 *   pasos_rk4    : suma de pasos_rk4 de esas simulaciones (fuera del diseno).
 *
 * Precondiciones (seccion 10.6):
 *   masa > 0, altura > 0 y objetivo > 0, finitos; configuracion valida.
 *
 * Unidades:
 *   masa [kg], altura [m], objetivo [m/s], beta [kg/s].
 * -------------------------------------------------------------------------- */
resultado_busqueda buscar_beta(double masa, double altura, double objetivo,
                               configuracion_numerica configuracion);

#endif /* BUSQUEDA_H */

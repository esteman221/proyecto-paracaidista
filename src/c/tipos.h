/* ============================================================================
 * Archivo : tipos.h
 * Proyecto: Simulacion de caida amortiguada (implementacion en C11)
 *
 * Proposito:
 *   Definir los registros (struct) con los que se comunican las funciones del
 *   nucleo numerico: la configuracion numerica y los resultados del
 *   refinamiento del impacto, de una simulacion y de la busqueda de beta.
 *
 * Relacion con el diseno (docs/disenno-algoritmo.md):
 *   - configuracion_numerica: parametros de la seccion 9.2 (simulacion e
 *     impacto) y de la seccion 10.2 (busqueda de beta).
 *   - resultado_impacto : lo que devuelve refinar_impacto (seccion 9.7,
 *     diagrama 05-refinar-impacto.svg).
 *   - resultado_caida   : lo que devuelve simular_caida (seccion 9.6,
 *     diagrama 04-simular-caida.svg).
 *   - resultado_busqueda: lo que devuelve buscar_beta (seccion 10.6,
 *     diagrama 06-buscar-beta.svg).
 *   - Seccion 11: los datos viajan por parametros y resultados. Los tipos son
 *     registros simples, sin orientacion a objetos.
 *
 * Contadores de trabajo:
 *   Los campos evaluaciones_rk4, pasos_rk4 y simulaciones NO forman parte del
 *   diseno. Se agregan solo para informar cuantas simulaciones y llamadas a
 *   paso_rk4 se hicieron. No intervienen en ninguna decision del algoritmo.
 * ========================================================================== */

#ifndef TIPOS_H
#define TIPOS_H

#include <stdbool.h>
#include <stdint.h>

#include "constantes.h"

/* ----------------------------------------------------------------------------
 * Parametros numericos del algoritmo. Los valores por defecto son los
 * propuestos en las secciones 9.2 y 10.2 del diseno.
 * -------------------------------------------------------------------------- */
typedef struct {
    /* Paso temporal maximo de RK4, en s (secciones 9.2 y 9.3). */
    double paso_maximo;
    /* Factor de escala temporal, adimensional (secciones 9.2 y 9.3): con
     * beta > 0 el paso se limita a factor_paso * masa / beta. */
    double factor_paso;
    /* Ancho maximo aceptado del intervalo del impacto, en s (9.2, 9.7). */
    double tolerancia_tiempo;
    /* Maximo de pasos RK4 del bucle principal de una simulacion (9.2). */
    int64_t max_pasos;
    /* Maximo de iteraciones de biseccion del impacto (9.2, 9.7). */
    int max_refinamientos;
    /* Tolerancia de la velocidad de impacto, en m/s (10.2). */
    double tolerancia_velocidad;
    /* Maximo de duplicaciones del limite superior de beta (10.2, 10.4). */
    int max_expansiones;
    /* Maximo de iteraciones de biseccion sobre beta (10.2, 10.5). */
    int max_busqueda;
} configuracion_numerica;

/* ----------------------------------------------------------------------------
 * Resultado de refinar_impacto (seccion 9.7): tiempo adicional dt dentro del
 * ultimo paso y el estado en el instante de llegada.
 * -------------------------------------------------------------------------- */
typedef struct {
    /* Verdadero solo si el impacto quedo localizado con la tolerancia. */
    bool exito;
    /* Causa del resultado ("Impacto localizado" o la del fallo). */
    char motivo[LARGO_MOTIVO];
    /* Tiempo adicional desde el estado anterior al impacto, en s. */
    double dt;
    /* Distancia recorrida en el instante de impacto, en m. */
    double distancia;
    /* Velocidad hacia abajo en el instante de impacto, en m/s. */
    double velocidad;
    /* Contador (fuera del diseno): llamadas a paso_rk4 hechas durante el
     * refinamiento, incluida la evaluacion final. */
    int evaluaciones_rk4;
} resultado_impacto;

/* ----------------------------------------------------------------------------
 * Resultado de simular_caida (seccion 9.6). Un registro inicializado con
 * exito=false, motivo="" y campos en 0.0 representa el SIN_RESULTADO (10.6).
 * -------------------------------------------------------------------------- */
typedef struct {
    /* Verdadero solo si la caida termino en un impacto valido. */
    bool exito;
    /* Causa del resultado ("Impacto localizado" o la del fallo). */
    char motivo[LARGO_MOTIVO];
    /* Tiempo de llegada al suelo, en s. */
    double t;
    /* Distancia recorrida al llegar al suelo, en m (aproxima la altura). */
    double x;
    /* Velocidad de llegada, en m/s. */
    double v;
    /* Contador (fuera del diseno): TOTAL de llamadas a paso_rk4 de la
     * simulacion, sumando el bucle principal y el refinamiento. */
    int64_t pasos_rk4;
} resultado_caida;

/* ----------------------------------------------------------------------------
 * Resultado de buscar_beta (seccion 10.6). Beta y caida solo representan una
 * solucion cuando exito es verdadero.
 * -------------------------------------------------------------------------- */
typedef struct {
    /* Verdadero solo si se encontro beta dentro de la tolerancia. */
    bool exito;
    /* Causa del resultado ("Resistencia encontrada", etc.). */
    char motivo[LARGO_MOTIVO];
    /* Constante de resistencia encontrada (o el ultimo candidato), en kg/s. */
    double beta;
    /* Resultado de la ultima simulacion (el "resultado" del diseno). */
    resultado_caida caida;
    /* Contador (fuera del diseno): simulaciones completas ejecutadas. */
    int simulaciones;
    /* Contador (fuera del diseno): suma de pasos_rk4 de todas las
     * simulaciones ejecutadas en la busqueda. */
    int64_t pasos_rk4;
} resultado_busqueda;

/* ----------------------------------------------------------------------------
 * Proposito:
 *   Construye y devuelve la configuracion numerica con los valores por defecto
 *   establecidos en las secciones 9.2 y 10.2 del diseno.
 *
 * Entradas: ninguna.
 * Salidas:
 *   configuracion_numerica con todos sus campos inicializados por defecto.
 * Precondiciones: ninguna.
 * Unidades:
 *   paso_maximo [s], factor_paso [adim.], tolerancia_tiempo [s],
 *   tolerancia_velocidad [m/s].
 * -------------------------------------------------------------------------- */
configuracion_numerica configuracion_por_defecto(void);

#endif /* TIPOS_H */

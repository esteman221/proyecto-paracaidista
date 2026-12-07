/* ============================================================================
 * Archivo : tipos.c
 * Proyecto: Simulacion de caida amortiguada (implementacion en C11)
 *
 * Proposito:
 *   Implementar las funciones auxiliares asociadas a los tipos del nucleo
 *   numerico, en particular la construccion de la configuracion por defecto.
 *
 * Relacion con el diseno (docs/disenno-algoritmo.md):
 *   - Secciones 9.2 y 10.2: valores por defecto de los parametros numericos.
 * ========================================================================== */

#include "tipos.h"

configuracion_numerica configuracion_por_defecto(void) {
    configuracion_numerica cfg;

    cfg.paso_maximo = 0.02;
    cfg.factor_paso = 0.2;
    cfg.tolerancia_tiempo = 1.0e-8;
    cfg.max_pasos = 10000000LL;
    cfg.max_refinamientos = 80;
    cfg.tolerancia_velocidad = 1.0e-6;
    cfg.max_expansiones = 60;
    cfg.max_busqueda = 80;

    return cfg;
}

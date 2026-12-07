/* ============================================================================
 * Archivo : validacion.c
 * Proyecto: Simulacion de caida amortiguada (implementacion en C11)
 *
 * Proposito:
 *   Implementar la validacion de los datos ingresados por el usuario y el
 *   calculo seguro de la masa total.
 *
 * Relacion con el diseno:
 *   - docs/disenno-algoritmo.md (secciones 2 y 5).
 *   - docs/diagramas/07-entrada-datos.svg, parte validar_datos.
 * ========================================================================== */

#include "validacion.h"

#include <math.h>
#include <stdio.h>

static void copiar_motivo(char destino[LARGO_MOTIVO], const char *origen) {
    snprintf(destino, LARGO_MOTIVO, "%s", origen);
}

void validar_datos(double masa_persona, double masa_equipo, double altura,
                   bool *valido, char motivo[LARGO_MOTIVO],
                   double *masa_total) {
    /* Valores iniciales del diagrama: se parte de "no valido". */
    *valido = false;
    *masa_total = 0.0;
    copiar_motivo(motivo, "Datos invalidos");

    /* Primero la finitud: con NaN las comparaciones de signo son falsas. */
    if (isfinite(masa_persona) && isfinite(masa_equipo) && isfinite(altura)) {
        if (masa_persona > 0.0 && masa_equipo >= 0.0 && altura > 0.0) {
            *masa_total = masa_persona + masa_equipo;

            /* Dos masas finitas muy grandes pueden desbordar al sumarse. */
            if (isfinite(*masa_total)) {
                *valido = true;
                copiar_motivo(motivo, "Datos validos");
            } else {
                copiar_motivo(motivo, "La suma de masas no es finita");
            }
        } else {
            copiar_motivo(
                motivo,
                "Persona y altura deben ser positivas; equipo no negativo");
        }
    } else {
        copiar_motivo(motivo, "Los valores deben ser finitos");
    }
}

/* ============================================================================
 * Archivo : busqueda.c
 * Proyecto: Simulacion de caida amortiguada (implementacion en C11)
 *
 * Proposito:
 *   Implementar la busqueda automatica de la constante de resistencia beta
 *   mediante comprobacion de viabilidad, expansion exponencial del limite
 *   superior y biseccion.
 *
 * Relacion con el diseno:
 *   - docs/disenno-algoritmo.md (secciones 10.1 a 10.6).
 *   - docs/diagramas/06-buscar-beta.svg.
 * ========================================================================== */

#include "busqueda.h"

#include <math.h>
#include <stdio.h>

#include "constantes.h"
#include "simulacion.h"

static void copiar_motivo(char destino[LARGO_MOTIVO], const char *origen) {
    snprintf(destino, LARGO_MOTIVO, "%s", origen);
}

resultado_busqueda buscar_beta(double masa, double altura, double objetivo,
                               configuracion_numerica configuracion) {
    resultado_busqueda busqueda;
    bool exito = false;
    bool continuar = true;
    bool intervalo_encontrado = false;
    char motivo[LARGO_MOTIVO];
    double beta = 0.0;
    double inferior = 0.0;
    double superior = 0.0;
    double medio = 0.0;
    double tolerancia = configuracion.tolerancia_velocidad;
    double velocidad_libre = 0.0;
    double error = 0.0;
    resultado_caida resultado = {false, "", 0.0, 0.0, 0.0, 0};
    int duplicaciones = 0;
    int iteraciones = 0;
    int simulaciones = 0;
    int64_t pasos_rk4 = 0;

    copiar_motivo(motivo, "Busqueda incompleta");

    /* ------------------------------------------------------------------------
     * Viabilidad (seccion 10.3): con beta >= 0 la mayor velocidad de llegada
     * posible es la de caida libre, raiz(2 g H).
     * ---------------------------------------------------------------------- */
    velocidad_libre = sqrt(2.0 * GRAVEDAD * altura);

    if (!isfinite(velocidad_libre)) {
        continuar = false;
        copiar_motivo(motivo, "Fallo numerico al comprobar viabilidad");
    } else {
        if (velocidad_libre < objetivo - tolerancia) {
            continuar = false;
            copiar_motivo(motivo, "Velocidad objetivo inalcanzable");
        } else {
            if (fabs(velocidad_libre - objetivo) <= tolerancia) {
                /* El objetivo coincide con la caida libre: basta beta = 0. */
                resultado = simular_caida(masa, altura, 0.0, configuracion);
                simulaciones += 1;
                pasos_rk4 += resultado.pasos_rk4;

                continuar = false;

                if (resultado.exito) {
                    exito = fabs(resultado.v - objetivo) <= tolerancia;
                    if (exito) {
                        copiar_motivo(motivo,
                                      "Objetivo alcanzado sin resistencia");
                    } else {
                        copiar_motivo(motivo,
                                      "Revisar precision de la simulacion");
                    }
                } else {
                    copiar_motivo(motivo, resultado.motivo);
                }
            }
        }
    }

    if (continuar) {
        /* --------------------------------------------------------------------
         * Construccion del intervalo (seccion 10.4). Con beta = 0 la
         * velocidad es excesiva, asi que el limite inferior 0 queda del lado
         * "velocidad excesiva". El superior empieza en masa / (1 s) y se
         * duplica hasta obtener una velocidad menor que el objetivo.
         * ------------------------------------------------------------------ */
        inferior = 0.0;
        superior = masa / TIEMPO_REFERENCIA;
        duplicaciones = 0;
        intervalo_encontrado = false;

        while (continuar && !intervalo_encontrado) {
            if (!isfinite(superior) || superior <= 0.0) {
                continuar = false;
                copiar_motivo(motivo, "Limite superior invalido");
            } else {
                beta = superior;
                resultado = simular_caida(masa, altura, beta, configuracion);
                simulaciones += 1;
                pasos_rk4 += resultado.pasos_rk4;

                if (!resultado.exito) {
                    continuar = false;
                    copiar_motivo(motivo, resultado.motivo);
                }
            }

            if (continuar) {
                error = resultado.v - objetivo;

                if (fabs(error) <= tolerancia) {
                    exito = true;
                    continuar = false;
                    copiar_motivo(motivo, "Resistencia encontrada");
                } else if (error < 0.0) {
                    /* Velocidad insuficiente: solucion encerrada. */
                    intervalo_encontrado = true;
                } else {
                    /* Velocidad todavia excesiva: hace falta mas resistencia. */
                    if (duplicaciones < configuracion.max_expansiones) {
                        superior = 2.0 * superior;
                        duplicaciones += 1;
                    } else {
                        continuar = false;
                        copiar_motivo(motivo,
                                      "No se pudo encerrar la solucion");
                    }
                }
            }
        }

        /* --------------------------------------------------------------------
         * Biseccion (seccion 10.5). Invariante: con beta = inferior la
         * velocidad es excesiva y con beta = superior es insuficiente.
         * ------------------------------------------------------------------ */
        iteraciones = 0;

        while (continuar &&
               intervalo_encontrado &&
               iteraciones < configuracion.max_busqueda) {
            medio = inferior + (superior - inferior) / 2.0;

            /* Se escribe como "medio no esta estrictamente entre los extremos"
             * para evitar -Wfloat-equal. */
            if (!(medio > inferior && medio < superior)) {
                continuar = false;
                copiar_motivo(motivo, "No se puede reducir mas el intervalo");
            } else {
                beta = medio;
                resultado = simular_caida(masa, altura, beta, configuracion);
                simulaciones += 1;
                pasos_rk4 += resultado.pasos_rk4;

                if (!resultado.exito) {
                    continuar = false;
                    copiar_motivo(motivo, resultado.motivo);
                }
            }

            if (continuar) {
                error = resultado.v - objetivo;

                if (fabs(error) <= tolerancia) {
                    exito = true;
                    continuar = false;
                    copiar_motivo(motivo, "Resistencia encontrada");
                } else if (error > 0.0) {
                    /* Velocidad excesiva: mas resistencia. */
                    inferior = medio;
                } else {
                    /* Velocidad insuficiente: menos resistencia. */
                    superior = medio;
                }
            }

            iteraciones += 1;
        }

        if (continuar) {
            copiar_motivo(motivo,
                          "Limite de iteraciones de busqueda alcanzado");
        }
    }

    busqueda.exito = exito;
    copiar_motivo(busqueda.motivo, motivo);
    busqueda.beta = beta;
    busqueda.caida = resultado;
    busqueda.simulaciones = simulaciones;
    busqueda.pasos_rk4 = pasos_rk4;

    return busqueda;
}

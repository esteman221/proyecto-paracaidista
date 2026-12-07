/* ============================================================================
 * Archivo : simulacion.c
 * Proyecto: Simulacion de caida amortiguada (implementacion en C11)
 *
 * Proposito:
 *   Implementar la simulacion completa de una caida con beta fijo y el
 *   refinamiento por biseccion del instante de impacto.
 *
 * Relacion con el diseno:
 *   - docs/disenno-algoritmo.md (secciones 9.1 a 9.7).
 *   - docs/diagramas/04-simular-caida.svg y 05-refinar-impacto.svg.
 * ========================================================================== */

#include "simulacion.h"

#include <math.h>
#include <stdio.h>

#include "modelo.h"

static void copiar_motivo(char destino[LARGO_MOTIVO], const char *origen) {
    snprintf(destino, LARGO_MOTIVO, "%s", origen);
}

resultado_impacto refinar_impacto(double x, double v, double masa, double beta,
                                  double altura, double h,
                                  double tolerancia_tiempo,
                                  int max_refinamientos) {
    resultado_impacto impacto;
    /* Extremos del intervalo [a, b] de tiempo adicional, en s: con dt = a
     * todavia no se llega al suelo; con dt = b ya se alcanzo la altura. */
    double a = 0.0;
    double b = h;
    double medio = 0.0;
    double dt = 0.0;
    double x_impacto = x;
    double v_impacto = v;
    double x_prueba = 0.0;
    double v_prueba = 0.0;
    int iteraciones = 0;
    bool fallo = false;
    bool exito = false;
    char motivo[LARGO_MOTIVO];
    int evaluaciones_rk4 = 0;

    copiar_motivo(motivo, "Refinamiento incompleto");

    while ((b - a) > tolerancia_tiempo &&
           iteraciones < max_refinamientos &&
           !fallo) {
        medio = a + (b - a) / 2.0;

        /* El diseno pregunta "medio = a O medio = b". Se escribe como
         * "medio no esta estrictamente entre a y b" para evitar -Wfloat-equal.
         * Es equivalente porque a <= medio <= b. */
        if (!(medio > a && medio < b)) {
            fallo = true;
            copiar_motivo(motivo, "No se puede reducir mas el intervalo");
        } else {
            /* Siempre desde el estado original (x, v), con duracion medio. */
            paso_rk4(x, v, masa, beta, medio, &x_prueba, &v_prueba);
            evaluaciones_rk4 += 1;

            if (!(isfinite(x_prueba) && isfinite(v_prueba))) {
                fallo = true;
                copiar_motivo(motivo, "Resultado numerico no finito");
            } else {
                if (x_prueba < altura) {
                    a = medio;
                } else {
                    b = medio;
                }
            }
        }

        iteraciones += 1;
    }

    exito = (!fallo) && ((b - a) <= tolerancia_tiempo);

    if (exito) {
        dt = a + (b - a) / 2.0;

        paso_rk4(x, v, masa, beta, dt, &x_impacto, &v_impacto);
        evaluaciones_rk4 += 1;

        if (!(isfinite(x_impacto) && isfinite(v_impacto))) {
            exito = false;
            copiar_motivo(motivo, "Resultado numerico no finito");
        } else {
            copiar_motivo(motivo, "Impacto localizado");
        }
    }

    impacto.exito = exito;
    copiar_motivo(impacto.motivo, motivo);
    impacto.dt = dt;
    impacto.distancia = x_impacto;
    impacto.velocidad = v_impacto;
    impacto.evaluaciones_rk4 = evaluaciones_rk4;

    return impacto;
}

resultado_caida simular_caida(double masa, double altura, double beta,
                              configuracion_numerica configuracion) {
    resultado_caida resultado;
    /* Estado de la caida: tiempo (s), distancia (m) y velocidad (m/s). */
    double t = 0.0;
    double x = 0.0;
    double v = 0.0;
    double h = configuracion.paso_maximo;
    double x_nuevo = 0.0;
    double v_nuevo = 0.0;
    int64_t pasos = 0;
    bool terminado = false;
    bool exito = false;
    char motivo[LARGO_MOTIVO];
    resultado_impacto impacto;
    int evaluaciones_refinamiento = 0;

    copiar_motivo(motivo, "Limite de pasos alcanzado");

    /* Con resistencia, el paso se limita a una fraccion del tiempo
     * caracteristico masa / beta (seccion 9.3). */
    if (beta > 0.0) {
        h = fmin(h, configuracion.factor_paso * masa / beta);
    }

    /* Un paso no finito o no positivo impediria avanzar. */
    if (!isfinite(h) || h <= 0.0) {
        terminado = true;
        copiar_motivo(motivo, "Paso temporal invalido");
    }

    while (!terminado && pasos < configuracion.max_pasos) {
        paso_rk4(x, v, masa, beta, h, &x_nuevo, &v_nuevo);
        pasos += 1;

        if (!(isfinite(x_nuevo) && isfinite(v_nuevo))) {
            terminado = true;
            copiar_motivo(motivo, "Resultado numerico no finito");
        } else {
            if (x_nuevo >= altura) {
                /* El paso llego al suelo: se refina desde el estado anterior
                 * (x, v), que todavia no se ha reemplazado. */
                impacto = refinar_impacto(x, v, masa, beta, altura, h,
                                          configuracion.tolerancia_tiempo,
                                          configuracion.max_refinamientos);
                evaluaciones_refinamiento = impacto.evaluaciones_rk4;

                terminado = true;
                exito = impacto.exito;
                copiar_motivo(motivo, impacto.motivo);

                if (exito) {
                    t = t + impacto.dt;
                    x = impacto.distancia;
                    v = impacto.velocidad;
                }
            } else {
                /* Si sumar h ya no cambia t, el tiempo quedaria detenido. */
                if (t + h <= t) {
                    terminado = true;
                    copiar_motivo(motivo, "El tiempo no puede avanzar");
                } else {
                    x = x_nuevo;
                    v = v_nuevo;
                    t = t + h;
                }
            }
        }
    }

    resultado.exito = exito;
    copiar_motivo(resultado.motivo, motivo);
    resultado.t = t;
    resultado.x = x;
    resultado.v = v;
    resultado.pasos_rk4 = pasos + (int64_t)evaluaciones_refinamiento;

    return resultado;
}

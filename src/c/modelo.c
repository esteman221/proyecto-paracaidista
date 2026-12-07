/* ============================================================================
 * Archivo : modelo.c
 * Proyecto: Simulacion de caida amortiguada (implementacion en C11)
 *
 * Proposito:
 *   Implementar las derivadas del modelo fisico de la caida y un paso del
 *   integrador Runge-Kutta de cuarto orden (RK4).
 *
 * Relacion con el diseno:
 *   - docs/disenno-algoritmo.md (secciones 7 y 8).
 *   - docs/diagramas/02-calcular-derivadas.svg y 03-paso-rk4.svg.
 * ========================================================================== */

#include "modelo.h"

#include "constantes.h"

void calcular_derivadas(double v, double masa, double beta,
                        double *derivada_distancia, double *derivada_velocidad) {
    *derivada_distancia = v;
    *derivada_velocidad = GRAVEDAD - (beta / masa) * v;
}

void paso_rk4(double x, double v, double masa, double beta, double h,
              double *x_nuevo, double *v_nuevo) {
    /* Pendientes de distancia (k1x..k4x, en m/s) y de velocidad
     * (k1v..k4v, en m/s^2), y velocidades intermedias (v2..v4, en m/s). */
    double k1x = 0.0;
    double k1v = 0.0;
    double k2x = 0.0;
    double k2v = 0.0;
    double k3x = 0.0;
    double k3v = 0.0;
    double k4x = 0.0;
    double k4v = 0.0;
    double v2 = 0.0;
    double v3 = 0.0;
    double v4 = 0.0;

    /* Primera evaluacion: al inicio del intervalo. */
    calcular_derivadas(v, masa, beta, &k1x, &k1v);

    /* Segunda evaluacion: a mitad del intervalo con la pendiente k1. */
    v2 = v + (h / 2.0) * k1v;
    calcular_derivadas(v2, masa, beta, &k2x, &k2v);

    /* Tercera evaluacion: a mitad del intervalo con la pendiente k2. */
    v3 = v + (h / 2.0) * k2v;
    calcular_derivadas(v3, masa, beta, &k3x, &k3v);

    /* Cuarta evaluacion: al final del intervalo con la pendiente k3. */
    v4 = v + h * k3v;
    calcular_derivadas(v4, masa, beta, &k4x, &k4v);

    /* Actualizacion con el promedio ponderado de las cuatro pendientes. */
    *x_nuevo = x + (h / 6.0) * (k1x + 2.0 * k2x + 2.0 * k3x + k4x);
    *v_nuevo = v + (h / 6.0) * (k1v + 2.0 * k2v + 2.0 * k3v + k4v);
}

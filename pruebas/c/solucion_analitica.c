/* ============================================================================
 * Archivo : solucion_analitica.c
 * Proyecto: Simulacion de caida amortiguada (pruebas de la implementacion en
 *           C11)
 *
 * Proposito:
 *   Implementar la solucion exacta del modelo y las cotas de error usadas por
 *   los programas de prueba en C.
 * ========================================================================== */

#include "solucion_analitica.h"

#include <math.h>
#include <stdbool.h>

#include "constantes.h"

/* Por debajo de este valor de z, las fracciones de la solucion se calculan
 * con su serie de Taylor. */
#define UMBRAL_SERIE 0.5
/* Terminos de la serie de Taylor. */
#define TERMINOS_SERIE 20
/* Tolerancia relativa para el metodo de Newton en tiempo_impacto_analitico. */
#define TOLERANCIA_RELATIVA_NEWTON 1.0e-13
/* Limite de iteraciones de Newton. */
#define MAX_ITERACIONES_NEWTON 100

/* ----------------------------------------------------------------------------
 * fraccion_serie (auxiliar privada)
 *
 * Proposito:
 *   Calcular sin cancelacion numerica las fracciones de la solucion exacta:
 *     orden = 1: (1 - e^(-z)) / z       = suma (-z)^n / (n + 1)!
 *     orden = 2: (z - 1 + e^(-z)) / z^2 = suma (-z)^n / (n + 2)!
 *
 * Entradas:
 *   z     : lambda * t, con 0 <= z < UMBRAL_SERIE.
 *   orden : 1 o 2, segun la fraccion.
 *
 * Salida:
 *   Valor de la fraccion.
 * -------------------------------------------------------------------------- */
static double fraccion_serie(double z, int orden) {
    double termino;
    double suma;
    int k;
    int n;

    termino = 1.0;
    for (k = 2; k <= orden; k++) {
        termino = termino / (double)k;
    }

    suma = termino;
    for (n = 1; n <= TERMINOS_SERIE - 1; n++) {
        termino = termino * (-z) / (double)(n + orden);
        suma = suma + termino;
    }

    return suma;
}

double espaciado(double x) {
    double magnitud;

    magnitud = fabs(x);
    return nextafter(magnitud, INFINITY) - magnitud;
}

double velocidad_analitica(double t, double masa, double beta) {
    double v;
    double z;

    if (beta > 0.0) {
        z = beta * t / masa;
        if (z < UMBRAL_SERIE) {
            v = GRAVEDAD * t * fraccion_serie(z, 1);
        } else {
            v = (masa * GRAVEDAD / beta) * (1.0 - exp(-z));
        }
    } else {
        v = GRAVEDAD * t;
    }

    return v;
}

double distancia_analitica(double t, double masa, double beta) {
    double x;
    double z;

    if (beta > 0.0) {
        z = beta * t / masa;
        if (z < UMBRAL_SERIE) {
            x = GRAVEDAD * (t * t) * fraccion_serie(z, 2);
        } else {
            x = (masa * GRAVEDAD / beta) * t
                - ((masa * masa) * GRAVEDAD / (beta * beta)) * (1.0 - exp(-z));
        }
    } else {
        x = GRAVEDAD * (t * t) / 2.0;
    }

    return x;
}

double tiempo_impacto_analitico(double masa, double beta, double altura) {
    double t;
    double correccion;
    int iteraciones;
    bool convergido;

    if (beta > 0.0) {
        t = altura * beta / (masa * GRAVEDAD) + masa / beta;
        convergido = false;
        iteraciones = 0;

        while (!convergido && iteraciones < MAX_ITERACIONES_NEWTON) {
            correccion = (distancia_analitica(t, masa, beta) - altura)
                         / velocidad_analitica(t, masa, beta);
            t = t - correccion;
            convergido = (fabs(correccion) <= TOLERANCIA_RELATIVA_NEWTON * t);
            iteraciones = iteraciones + 1;
        }

        if (!convergido) {
            t = NAN;
        }
    } else {
        t = sqrt(2.0 * altura / GRAVEDAD);
    }

    return t;
}

double paso_disenno(double masa, double beta,
                    configuracion_numerica configuracion) {
    double h;

    h = configuracion.paso_maximo;
    if (beta > 0.0) {
        h = fmin(h, configuracion.factor_paso * masa / beta);
    }

    return h;
}

double error_rk4_velocidad(double t, double masa, double beta, double h) {
    double error;
    double lambda;
    double q;

    if (beta > 0.0) {
        lambda = beta / masa;
        q = lambda * h;
        error = GRAVEDAD * t * exp(-lambda * t) * (q * q * q * q) / 120.0;
    } else {
        error = 0.0;
    }

    return error;
}

double error_rk4_distancia(double t, double masa, double beta, double h) {
    double error;

    if (beta > 0.0) {
        error = error_rk4_velocidad(t, masa, beta, h) * masa / beta;
    } else {
        error = 0.0;
    }

    return error;
}

double redondeo_velocidad(int64_t pasos, double masa, double beta, double h,
                          double velocidad) {
    double unidades;
    double q;

    unidades = (double)pasos;
    if (beta > 0.0) {
        q = beta * h / masa;
        unidades = fmin(
            unidades,
            1.0 / (q * (1.0 - q / 2.0 + (q * q) / 6.0 - (q * q * q) / 24.0)));
    }

    return unidades * espaciado(velocidad);
}

void cotas_impacto(double masa, double beta, double altura, double h,
                   int64_t pasos, double tolerancia_tiempo,
                   double *cota_tiempo, double *cota_distancia,
                   double *cota_velocidad) {
    double tiempo;
    double velocidad;
    double aceleracion;
    double redondeo_altura;
    double n;

    tiempo = tiempo_impacto_analitico(masa, beta, altura);
    velocidad = velocidad_analitica(tiempo, masa, beta);
    aceleracion = GRAVEDAD * exp(-beta * tiempo / masa);
    redondeo_altura = 4.0 * espaciado(altura);
    n = (double)pasos;

    *cota_distancia = velocidad * tolerancia_tiempo / 2.0 + redondeo_altura;

    *cota_tiempo = tolerancia_tiempo / 2.0
                   + (redondeo_altura
                      + 2.0 * error_rk4_distancia(tiempo, masa, beta, h))
                         / velocidad
                   + n * (espaciado(tiempo) + espaciado(altura) / velocidad)
                         / 2.0;

    *cota_velocidad = aceleracion * (*cota_tiempo)
                      + 2.0 * error_rk4_velocidad(tiempo, masa, beta, h)
                      + redondeo_velocidad(pasos, masa, beta, h, velocidad);
}

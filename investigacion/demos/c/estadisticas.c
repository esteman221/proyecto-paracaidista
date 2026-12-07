/* ============================================================================
 * Archivo : estadisticas.c
 * Proyecto: Simulacion de caida amortiguada (demo de la pregunta de
 *           investigacion en C11)
 *
 * Proposito:
 *   Implementar las estadisticas descriptivas de los tiempos medidos en ms:
 *   media, minimo, maximo, mediana y desviacion estandar muestral.
 *   Sigue programacion estructurada: una entrada y una salida por funcion,
 *   sin variables globales modificables.
 * ============================================================================ */
#include "estadisticas.h"

#include <math.h>
#include <stdbool.h>
#include <stdlib.h>

double media(const double *valores, size_t n)
{
    double resultado = 0.0;
    double suma = 0.0;
    size_t i;

    if (valores != NULL && n > 0U) {
        for (i = 0U; i < n; i = i + 1U) {
            suma = suma + valores[i];
        }
        resultado = suma / (double)n;
    }

    return resultado;
}

double minimo(const double *valores, size_t n)
{
    double resultado = 0.0;
    size_t i;

    if (valores != NULL && n > 0U) {
        resultado = valores[0];
        for (i = 1U; i < n; i = i + 1U) {
            if (valores[i] < resultado) {
                resultado = valores[i];
            }
        }
    }

    return resultado;
}

double maximo(const double *valores, size_t n)
{
    double resultado = 0.0;
    size_t i;

    if (valores != NULL && n > 0U) {
        resultado = valores[0];
        for (i = 1U; i < n; i = i + 1U) {
            if (valores[i] > resultado) {
                resultado = valores[i];
            }
        }
    }

    return resultado;
}

double mediana(const double *valores, size_t n)
{
    double resultado = 0.0;
    double *copia = NULL;
    double clave;
    size_t i;
    size_t j;
    bool desplazando;

    if (valores != NULL && n > 0U) {
        /* Se ordena una copia para conservar el orden cronologico del CSV. */
        copia = (double *)malloc(n * sizeof(double));
        if (copia != NULL) {
            for (i = 0U; i < n; i = i + 1U) {
                copia[i] = valores[i];
            }

            for (i = 1U; i < n; i = i + 1U) {
                clave = copia[i];
                j = i;
                desplazando = true;

                while (j > 0U && desplazando) {
                    if (copia[j - 1U] > clave) {
                        copia[j] = copia[j - 1U];
                        j = j - 1U;
                    } else {
                        desplazando = false;
                    }
                }
                copia[j] = clave;
            }

            if ((n % 2U) == 1U) {
                resultado = copia[n / 2U];
            } else {
                resultado = 0.5 * (copia[(n / 2U) - 1U] + copia[n / 2U]);
            }

            free(copia);
        }
    }

    return resultado;
}

double desviacion_estandar(const double *valores, size_t n)
{
    double resultado = 0.0;
    double promedio;
    double suma_cuadrados = 0.0;
    double diferencia;
    size_t i;

    /* Con menos de dos mediciones no existe desviacion muestral (n - 1). */
    if (valores != NULL && n > 1U) {
        promedio = media(valores, n);
        for (i = 0U; i < n; i = i + 1U) {
            diferencia = valores[i] - promedio;
            suma_cuadrados = suma_cuadrados + (diferencia * diferencia);
        }
        resultado = sqrt(suma_cuadrados / (double)(n - 1U));
    }

    return resultado;
}

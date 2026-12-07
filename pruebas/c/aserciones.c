/* ============================================================================
 * Archivo : aserciones.c
 * Proyecto: Simulacion de caida amortiguada (pruebas de la implementacion en
 *           C11)
 *
 * Proposito:
 *   Implementar las verificaciones comunes de los programas de prueba en C.
 *
 * Formato de salida:
 *   - Aprobada: "OK  <nombre>"; verificar_cercano agrega la diferencia
 *     obtenida y la tolerancia, para ver que margen queda.
 *   - Fallida : "FALLA <nombre>" y, en las lineas siguientes, el valor
 *     obtenido y el esperado (y en verificar_cercano tambien la diferencia
 *     y la tolerancia).
 *   Los mensajes estan en ASCII, sin tildes, como los del programa.
 * ========================================================================== */

#include "aserciones.h"

#include <inttypes.h>
#include <math.h>
#include <stdio.h>
#include <string.h>

/* Columna aproximada donde empiezan la diferencia y la tolerancia en las
 * lineas "OK" de verificar_cercano. */
#define ANCHO_NOMBRE 62

/* ----------------------------------------------------------------------------
 * informar (auxiliar privada)
 *
 * Proposito:
 *   Escribir la linea "OK  <nombre>" o "FALLA <nombre>" y actualizar el
 *   contador.
 *
 * Entradas:
 *   nombre   : descripcion de la prueba (ASCII).
 *   aprobada : verdadero si la prueba se cumple.
 *   detalle  : texto que sigue al nombre en la misma linea (puede ser "").
 *
 * Entradas y salidas:
 *   fallos : contador de fallas del programa; aumenta en 1 si no se aprueba.
 * -------------------------------------------------------------------------- */
static void informar(const char *nombre, bool aprobada, const char *detalle,
                     int *fallos) {
    size_t largo_nombre;
    int relleno;
    int i;

    largo_nombre = strlen(nombre);
    if (largo_nombre < (size_t)ANCHO_NOMBRE) {
        relleno = ANCHO_NOMBRE - (int)largo_nombre;
    } else {
        relleno = 1;
    }

    if (aprobada) {
        if (detalle[0] != '\0') {
            printf("OK  %s", nombre);
            for (i = 0; i < relleno; i++) {
                putchar(' ');
            }
            printf("%s\n", detalle);
        } else {
            printf("OK  %s\n", nombre);
        }
    } else {
        printf("FALLA %s\n", nombre);
        *fallos = *fallos + 1;
    }
}

void verificar_cercano(const char *nombre, double obtenido, double esperado,
                       double tolerancia, int *fallos) {
    double diferencia;
    bool aprobada;
    char detalle[64];

    diferencia = fabs(obtenido - esperado);
    aprobada = (diferencia <= tolerancia);

    (void)snprintf(detalle, sizeof(detalle), "|dif| = %10.3E  tol = %10.3E",
                   diferencia, tolerancia);
    informar(nombre, aprobada, detalle, fallos);

    if (!aprobada) {
        printf("      obtenido   : %25.16E\n", obtenido);
        printf("      esperado   : %25.16E\n", esperado);
        printf("      |dif|      : %25.16E\n", diferencia);
        printf("      tolerancia : %25.16E\n", tolerancia);
    }
}

void verificar_verdadero(const char *nombre, bool condicion, int *fallos) {
    informar(nombre, condicion, "", fallos);

    if (!condicion) {
        printf("      la condicion es falsa\n");
    }
}

void verificar_texto(const char *nombre, const char *obtenido,
                     const char *esperado, int *fallos) {
    bool aprobada;

    aprobada = (strcmp(obtenido, esperado) == 0);
    informar(nombre, aprobada, "", fallos);

    if (!aprobada) {
        printf("      obtenido : \"%s\"\n", obtenido);
        printf("      esperado : \"%s\"\n", esperado);
    }
}

void verificar_entero(const char *nombre, int64_t obtenido, int64_t esperado,
                      int *fallos) {
    bool aprobada;

    aprobada = (obtenido == esperado);
    informar(nombre, aprobada, "", fallos);

    if (!aprobada) {
        printf("      obtenido : %" PRId64 "\n", obtenido);
        printf("      esperado : %" PRId64 "\n", esperado);
    }
}

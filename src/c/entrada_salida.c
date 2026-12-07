/* ============================================================================
 * Archivo : entrada_salida.c
 * Proyecto: Simulacion de caida amortiguada (implementacion en C11)
 *
 * Proposito:
 *   Implementar la lectura segura de datos desde consola, la conversion
 *   estricta de texto a numero real y el formateo de resultados y errores.
 *
 * Relacion con el diseno:
 *   - docs/disenno-algoritmo.md (secciones 2, 3 y 5).
 *   - docs/diagramas/07-entrada-datos.svg y 08-mostrar-resultados.svg.
 * ========================================================================== */

#include "entrada_salida.h"

#include <errno.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "constantes.h"

/* Largo maximo de linea de entrada (incluyendo el terminador nulo); una linea
 * de 256 caracteres o mas se rechaza para no aceptar datos recortados. */
#define LARGO_ENTRADA 256

static bool es_espacio_o_tab(char c) {
    return c == ' ' || c == '\t';
}

static bool es_caracter_permitido(char c) {
    const char *permitidos = "0123456789+-.eEdDiInNfFtTyYaA";
    return strchr(permitidos, (unsigned char)c) != NULL;
}

static bool es_letra_exponente(char c) {
    return c == 'e' || c == 'E' || c == 'd' || c == 'D';
}

void convertir_texto_a_real(const char *texto, double *valor, bool *correcto) {
    char limpio[LARGO_ENTRADA];
    size_t inicio = 0;
    size_t fin = 0;
    size_t largo = 0;
    size_t i = 0;
    bool signos_correctos = true;
    bool caracteres_validos = true;
    bool forma_correcta = false;
    char *puntero_fin = NULL;
    double leido = 0.0;

    *valor = 0.0;
    *correcto = false;

    if (texto != NULL) {
        fin = strlen(texto);

        while (inicio < fin && es_espacio_o_tab(texto[inicio])) {
            inicio += 1;
        }

        while (fin > inicio && es_espacio_o_tab(texto[fin - 1])) {
            fin -= 1;
        }

        largo = fin - inicio;

        if (largo > 0 && largo < LARGO_ENTRADA) {
            memcpy(limpio, texto + inicio, largo);
            limpio[largo] = '\0';

            /* Regla 2 y 3: validar caracteres permitidos y ubicacion de signos. */
            for (i = 0; i < largo; i += 1) {
                if (!es_caracter_permitido(limpio[i])) {
                    caracteres_validos = false;
                }
                if (i > 0 && (limpio[i] == '+' || limpio[i] == '-')) {
                    if (!es_letra_exponente(limpio[i - 1])) {
                        signos_correctos = false;
                    }
                }
                /* Normalizar exponente Fortran d/D a e/E para strtod. */
                if (limpio[i] == 'd') {
                    limpio[i] = 'e';
                } else if (limpio[i] == 'D') {
                    limpio[i] = 'E';
                }
            }

            forma_correcta = caracteres_validos && signos_correctos;

            if (forma_correcta) {
                errno = 0;
                leido = strtod(limpio, &puntero_fin);

                if (puntero_fin != limpio && *puntero_fin == '\0') {
                    *valor = leido;
                    *correcto = true;
                }
            }
        }
    }
}

static void capturar_entrada(const char *indicacion,
                             char texto[LARGO_ENTRADA],
                             bool *capturada) {
    size_t leidos = 0;
    int ch = 0;
    bool fin_linea = false;
    bool desbordada = false;
    bool hay_bom = false;

    fputs(indicacion, stdout);
    fflush(stdout);

    texto[0] = '\0';
    *capturada = false;

    while (!fin_linea) {
        ch = fgetc(stdin);
        if (ch == EOF || ch == '\n') {
            fin_linea = true;
        } else {
            if (leidos < (size_t)(LARGO_ENTRADA - 1)) {
                texto[leidos] = (char)ch;
                leidos += 1;
            } else {
                desbordada = true;
            }
        }
    }

    if (ferror(stdin) || desbordada || (ch == EOF && leidos == 0)) {
        *capturada = false;
        texto[0] = '\0';
    } else {
        texto[leidos] = '\0';
        *capturada = true;

        /* Descartar marcas BOM UTF-8 (EF BB BF) consecutivas al inicio. */
        hay_bom = (leidos >= 3 &&
                   (unsigned char)texto[0] == 0xEF &&
                   (unsigned char)texto[1] == 0xBB &&
                   (unsigned char)texto[2] == 0xBF);

        while (hay_bom) {
            memmove(texto, texto + 3, leidos - 3 + 1);
            leidos -= 3;
            hay_bom = (leidos >= 3 &&
                       (unsigned char)texto[0] == 0xEF &&
                       (unsigned char)texto[1] == 0xBB &&
                       (unsigned char)texto[2] == 0xBF);
        }

        /* Eliminar retorno de carro final si la entrada viene con CRLF. */
        if (leidos > 0 && texto[leidos - 1] == '\r') {
            texto[leidos - 1] = '\0';
            leidos -= 1;
        }
    }
}

void leer_datos(double *masa_persona, double *masa_equipo, double *altura,
                bool *lectura_correcta) {
    char texto_persona[LARGO_ENTRADA];
    char texto_equipo[LARGO_ENTRADA];
    char texto_altura[LARGO_ENTRADA];
    bool capturada_persona = false;
    bool capturada_equipo = false;
    bool capturada_altura = false;
    bool convertida_persona = false;
    bool convertida_equipo = false;
    bool convertida_altura = false;
    bool conversiones_correctas = false;
    double valor_persona = 0.0;
    double valor_equipo = 0.0;
    double valor_altura = 0.0;

    *masa_persona = 0.0;
    *masa_equipo = 0.0;
    *altura = 0.0;
    *lectura_correcta = false;

    /* Solicitar y capturar las tres entradas. */
    capturar_entrada("Masa de la persona (kg): ",
                     texto_persona, &capturada_persona);
    capturar_entrada("Masa del equipo (kg): ",
                     texto_equipo, &capturada_equipo);
    capturar_entrada("Altura inicial (m): ",
                     texto_altura, &capturada_altura);

    /* Intentar convertir cada entrada completa a un numero. */
    convertir_texto_a_real(texto_persona, &valor_persona, &convertida_persona);
    convertir_texto_a_real(texto_equipo, &valor_equipo, &convertida_equipo);
    convertir_texto_a_real(texto_altura, &valor_altura, &convertida_altura);

    conversiones_correctas = capturada_persona && convertida_persona &&
                             capturada_equipo && convertida_equipo &&
                             capturada_altura && convertida_altura;

    if (conversiones_correctas) {
        *masa_persona = valor_persona;
        *masa_equipo = valor_equipo;
        *altura = valor_altura;
        *lectura_correcta = true;
    }
}

static void mostrar_valor(const char *etiqueta, double valor,
                          const char *unidad) {
    const double minimo_formato_fijo = 1.0e-3;
    const double maximo_formato_fijo = 1.0e10;
    double magnitud = fabs(valor);
    bool formato_fijo = ((magnitud >= minimo_formato_fijo &&
                          magnitud < maximo_formato_fijo) ||
                         magnitud <= 0.0);

    if (formato_fijo) {
        printf("%-34s%18.6f %s\n", etiqueta, valor, unidad);
    } else {
        printf("%-34s%18.6E %s\n", etiqueta, valor, unidad);
    }
}

void mostrar_resultados(double beta, resultado_caida resultado) {
    double velocidad_kmh = resultado.v * FACTOR_KMH;

    putchar('\n');
    puts("Resultados");
    mostrar_valor("Coeficiente de resistencia beta:", beta, "kg/s");
    mostrar_valor("Tiempo hasta el impacto:", resultado.t, "s");
    mostrar_valor("Distancia descendida:", resultado.x, "m");
    mostrar_valor("Velocidad de impacto:", resultado.v, "m/s");
    mostrar_valor("Velocidad de impacto:", velocidad_kmh, "km/h");
}

void mostrar_error(const char *mensaje) {
    putchar('\n');
    fflush(stdout);
    fprintf(stderr, "Error: %s\n", mensaje);
}

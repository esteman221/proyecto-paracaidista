/* ============================================================================
 * Archivo : demo_latencia.c
 * Proyecto: Simulacion de caida amortiguada (demo de la pregunta de
 *           investigacion en C11)
 *
 * Proposito:
 *   Responder, con la implementacion en C, la pregunta de investigacion:
 *   encontrar con el algoritmo el coeficiente beta para que una persona de
 *   80 kg con 50 kg de equipo, desde 1500 m, llegue al suelo a unos 8 km/h,
 *   y medir la latencia de esa busqueda en milisegundos.
 *
 * Relacion con el proyecto:
 *   Reutiliza los modulos de src/c/ sin copiarlos: buscar_beta (busqueda.h),
 *   validar_datos (validacion.h), convertir_texto_a_real y mostrar_error
 *   (entrada_salida.h), tipos.h y constantes.h.
 *   Solo mide la llamada a buscar_beta, tras una llamada de calentamiento.
 *
 * Uso:
 *   demo_latencia [masa_persona [masa_equipo [altura [repeticiones]]]]
 *   Valores por defecto: 80 kg, 50 kg, 1500 m y 30 repeticiones.
 * ============================================================================ */
#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#else
#include <time.h>
#endif

#include <inttypes.h>
#include <math.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "busqueda.h"
#include "constantes.h"
#include "entrada_salida.h"
#include "tipos.h"
#include "validacion.h"
#include "estadisticas.h"

#ifndef DEMO_OPCIONES
#ifdef __OPTIMIZE__
#define DEMO_OPCIONES "-std=c11 -O2"
#else
#define DEMO_OPCIONES "-std=c11 -O0"
#endif
#endif

#define CANTIDAD_ARGUMENTOS 4
#define ARGUMENTO_REPETICIONES 3
#define MAXIMO_REPETICIONES 1000000
#define LARGO_ARGUMENTO 256
#define LARGO_MENSAJE 400

/* ----------------------------------------------------------------------------
 * obtener_tasa_reloj
 *
 * Proposito:
 *   Obtener la frecuencia del reloj de alta resolucion en cuentas por segundo.
 * ---------------------------------------------------------------------------- */
static int64_t obtener_tasa_reloj(void)
{
    int64_t tasa = 0;

#ifdef _WIN32
    LARGE_INTEGER frecuencia;
    if (QueryPerformanceFrequency(&frecuencia) != 0) {
        tasa = (int64_t)frecuencia.QuadPart;
    }
#else
    tasa = 1000000000LL;
#endif

    return tasa;
}

/* ----------------------------------------------------------------------------
 * leer_reloj_cuentas
 *
 * Proposito:
 *   Leer una marca de tiempo monotona en cuentas de 64 bits.
 * ---------------------------------------------------------------------------- */
static int64_t leer_reloj_cuentas(void)
{
    int64_t cuentas = 0;

#ifdef _WIN32
    LARGE_INTEGER contador;
    if (QueryPerformanceCounter(&contador) != 0) {
        cuentas = (int64_t)contador.QuadPart;
    }
#else
    struct timespec ts;
    if (timespec_get(&ts, TIME_UTC) == TIME_UTC) {
        cuentas = ((int64_t)ts.tv_sec * 1000000000LL) + (int64_t)ts.tv_nsec;
    }
#endif

    return cuentas;
}

/* ----------------------------------------------------------------------------
 * es_entero_en_rango
 *
 * Proposito:
 *   Comprobar si un real finito representa exactamente un entero entre
 *   inferior y superior (ambos incluidos).
 * ---------------------------------------------------------------------------- */
static bool es_entero_en_rango(double valor, int inferior, int superior)
{
    bool aceptado = isfinite(valor);

    if (aceptado) {
        aceptado = (valor >= (double)inferior) && (valor <= (double)superior);
    }

    if (aceptado) {
        aceptado = !(fabs(valor - trunc(valor)) > 0.0);
    }

    return aceptado;
}

/* ----------------------------------------------------------------------------
 * leer_argumentos
 *
 * Proposito:
 *   Leer los argumentos opcionales de la linea de comandos o usar los valores
 *   por defecto (80, 50, 1500, 30), validando la sintaxis numerica con
 *   convertir_texto_a_real.
 * ---------------------------------------------------------------------------- */
static void leer_argumentos(int argc, char *argv[],
                            double *masa_persona, double *masa_equipo,
                            double *altura, int *repeticiones,
                            bool *correctos, char *mensaje)
{
    const char *nombres[CANTIDAD_ARGUMENTOS] = {
        "masa_persona", "masa_equipo", "altura", "repeticiones"
    };
    const char *defecto[CANTIDAD_ARGUMENTOS] = {
        "80", "50", "1500", "30"
    };
    double valores[CANTIDAD_ARGUMENTOS] = { 0.0, 0.0, 0.0, 0.0 };
    int cantidad_recibida = argc - 1;
    int pos;
    const char *texto;
    bool convertido;

    *repeticiones = 0;
    *correctos = true;
    mensaje[0] = '\0';

    if (cantidad_recibida > CANTIDAD_ARGUMENTOS) {
        *correctos = false;
        (void)snprintf(mensaje, LARGO_MENSAJE,
                       "Se recibieron %d argumentos; se aceptan como maximo %d",
                       cantidad_recibida, CANTIDAD_ARGUMENTOS);
    }

    pos = 0;
    while (*correctos && pos < CANTIDAD_ARGUMENTOS) {
        if (pos < cantidad_recibida) {
            texto = argv[pos + 1];
        } else {
            texto = defecto[pos];
        }

        if (strlen(texto) > LARGO_ARGUMENTO) {
            *correctos = false;
            (void)snprintf(mensaje, LARGO_MENSAJE,
                           "El argumento %s es demasiado largo (a lo sumo %d caracteres)",
                           nombres[pos], LARGO_ARGUMENTO);
        } else {
            convertir_texto_a_real(texto, &valores[pos], &convertido);
            if (!convertido) {
                *correctos = false;
                (void)snprintf(mensaje, LARGO_MENSAJE,
                               "El argumento %s no es un numero: \"%s\"",
                               nombres[pos], texto);
            }
        }

        pos = pos + 1;
    }

    if (*correctos) {
        if (es_entero_en_rango(valores[ARGUMENTO_REPETICIONES], 1, MAXIMO_REPETICIONES)) {
            *repeticiones = (int)valores[ARGUMENTO_REPETICIONES];
        } else {
            *correctos = false;
            (void)snprintf(mensaje, LARGO_MENSAJE,
                           "repeticiones debe ser un entero entre 1 y %d",
                           MAXIMO_REPETICIONES);
        }
    }

    *masa_persona = valores[0];
    *masa_equipo = valores[1];
    *altura = valores[2];
}

/* ----------------------------------------------------------------------------
 * resultados_iguales
 *
 * Proposito:
 *   Comparar bit a bit dos resultados de busqueda para verificar determinismo
 *   entre repeticiones sin generar advertencias de -Wfloat-equal.
 * ---------------------------------------------------------------------------- */
static bool resultados_iguales(const resultado_busqueda *a,
                               const resultado_busqueda *b)
{
    bool iguales;

    iguales = (a->exito == b->exito) &&
              (strcmp(a->motivo, b->motivo) == 0) &&
              (memcmp(&a->beta, &b->beta, sizeof(double)) == 0) &&
              (a->caida.exito == b->caida.exito) &&
              (strcmp(a->caida.motivo, b->caida.motivo) == 0) &&
              (memcmp(&a->caida.t, &b->caida.t, sizeof(double)) == 0) &&
              (memcmp(&a->caida.x, &b->caida.x, sizeof(double)) == 0) &&
              (memcmp(&a->caida.v, &b->caida.v, sizeof(double)) == 0) &&
              (a->caida.pasos_rk4 == b->caida.pasos_rk4) &&
              (a->simulaciones == b->simulaciones) &&
              (a->pasos_rk4 == b->pasos_rk4);

    return iguales;
}

/* ----------------------------------------------------------------------------
 * medir_latencia
 *
 * Proposito:
 *   Ejecutar buscar_beta N veces midiendo cada repeticion por separado.
 *   Usa variables volatile para evitar que -O2 saque la llamada del bucle o
 *   la elimine.
 * ---------------------------------------------------------------------------- */
static void medir_latencia(double masa, double altura, double objetivo,
                           const configuracion_numerica *configuracion,
                           const resultado_busqueda *referencia,
                           int64_t tasa, double *tiempos_ms,
                           size_t n_repeticiones, int *distintas)
{
    volatile double masa_volatil = masa;
    volatile double altura_volatil = altura;
    volatile double beta_volatil = 0.0;
    double masa_llamada;
    double altura_llamada;
    resultado_busqueda resultado;
    int64_t inicio;
    int64_t fin;
    size_t i;

    *distintas = 0;

    for (i = 0U; i < n_repeticiones; i = i + 1U) {
        inicio = leer_reloj_cuentas();

        masa_llamada = masa_volatil;
        altura_llamada = altura_volatil;
        resultado = buscar_beta(masa_llamada, altura_llamada, objetivo, *configuracion);
        beta_volatil = resultado.beta;

        fin = leer_reloj_cuentas();
        (void)beta_volatil;

        tiempos_ms[i] = ((double)(fin - inicio) * 1000.0) / (double)tasa;

        if (!resultados_iguales(&resultado, referencia)) {
            *distintas = *distintas + 1;
        }
    }
}

static void mostrar_caso(double masa_persona, double masa_equipo,
                         double masa_total, double altura, double objetivo,
                         const configuracion_numerica *configuracion)
{
    printf("# Demo de latencia de buscar_beta (C11)\n");
#ifdef __clang__
    printf("%-26s = Clang %s\n", "compilador", __clang_version__);
#elif defined(__GNUC__)
    printf("%-26s = GCC version %s\n", "compilador", __VERSION__);
#else
    printf("%-26s = Compilador C11\n", "compilador");
#endif
    printf("%-26s = %s\n\n", "opciones", DEMO_OPCIONES);

    printf("# Datos del caso\n");
    printf("%-26s = %.6f\n", "masa_persona_kg", masa_persona);
    printf("%-26s = %.6f\n", "masa_equipo_kg", masa_equipo);
    printf("%-26s = %.6f\n", "masa_total_kg", masa_total);
    printf("%-26s = %.6f\n", "altura_m", altura);
    printf("%-26s = %.12f\n", "objetivo_m_s", objetivo);
    printf("%-26s = %.6f\n", "objetivo_km_h", objetivo * FACTOR_KMH);
    printf("%-26s = %.6E\n", "tolerancia_velocidad_m_s", configuracion->tolerancia_velocidad);
    printf("%-26s = %.6E\n\n", "tolerancia_tiempo_s", configuracion->tolerancia_tiempo);
}

static void mostrar_resultado(const resultado_busqueda *referencia, double objetivo)
{
    double velocidad_kmh = referencia->caida.v * FACTOR_KMH;
    double diferencia = referencia->caida.v - objetivo;

    printf("# Resultado de la busqueda (llamada de calentamiento)\n");
    printf("%-26s = %s\n", "exito", referencia->exito ? "si" : "no");
    printf("%-26s = %s\n", "motivo", referencia->motivo);
    printf("%-26s = %.9f\n", "beta_kg_s", referencia->beta);
    printf("%-26s = %.9f\n", "tiempo_s", referencia->caida.t);
    printf("%-26s = %.9f\n", "distancia_m", referencia->caida.x);
    printf("%-26s = %.12f\n", "velocidad_m_s", referencia->caida.v);
    printf("%-26s = %.9f\n", "velocidad_km_h", velocidad_kmh);
    printf("%-26s = %.6E\n", "diferencia_velocidad_m_s", diferencia);
    printf("%-26s = %d\n", "simulaciones", referencia->simulaciones);
    printf("%-26s = %" PRId64 "\n\n", "pasos_rk4", referencia->pasos_rk4);
}

static void mostrar_medicion(const double *tiempos_ms, size_t n,
                             int64_t tasa, int distintas)
{
    double resolucion_ms = 1000.0 / (double)tasa;
    size_t i;

    printf("# Medicion (solo la llamada a buscar_beta; 1 llamada de calentamiento sin medir)\n");
    printf("%-26s = %zu\n", "repeticiones", n);
    printf("%-26s = %" PRId64 "\n", "tasa_reloj_cuentas_s", tasa);
    printf("%-26s = %.6E\n", "resolucion_reloj_ms", resolucion_ms);
    printf("%-26s = %s\n", "repeticiones_identicas", (distintas == 0) ? "si" : "no");
    printf("%-26s = %d\n\n", "repeticiones_distintas", distintas);

    printf("# Latencia de buscar_beta, en ms\n");
    printf("%-26s = %.6f\n", "latencia_promedio_ms", media(tiempos_ms, n));
    printf("%-26s = %.6f\n", "latencia_minima_ms", minimo(tiempos_ms, n));
    printf("%-26s = %.6f\n", "latencia_mediana_ms", mediana(tiempos_ms, n));
    printf("%-26s = %.6f\n", "latencia_maxima_ms", maximo(tiempos_ms, n));
    printf("%-26s = %.6f\n\n", "latencia_desviacion_ms", desviacion_estandar(tiempos_ms, n));

    printf("# Tiempos por repeticion (CSV)\n");
    printf("repeticion,ms\n");
    for (i = 0U; i < n; i = i + 1U) {
        printf("%zu,%.6f\n", i + 1U, tiempos_ms[i]);
    }
}

static void mostrar_uso(void)
{
    fprintf(stderr, "Uso: demo_latencia [masa_persona [masa_equipo [altura [repeticiones]]]]\n");
    fprintf(stderr, "Por defecto: 80 50 1500 30\n");
}

int main(int argc, char *argv[])
{
    configuracion_numerica configuracion = configuracion_por_defecto();
    double objetivo = VELOCIDAD_OBJETIVO;
    double masa_persona = 0.0;
    double masa_equipo = 0.0;
    double altura = 0.0;
    double masa_total = 0.0;
    int repeticiones = 0;
    bool argumentos_correctos = false;
    bool valido = false;
    bool programa_correcto = false;
    char mensaje[LARGO_MENSAJE];
    char motivo[LARGO_MOTIVO];
    int64_t tasa;
    resultado_busqueda referencia;
    double *tiempos_ms = NULL;
    int distintas = 0;
    int codigo_salida = 1;

    leer_argumentos(argc, argv, &masa_persona, &masa_equipo, &altura,
                    &repeticiones, &argumentos_correctos, mensaje);

    if (argumentos_correctos) {
        validar_datos(masa_persona, masa_equipo, altura, &valido, motivo, &masa_total);

        if (valido) {
            tasa = obtener_tasa_reloj();

            if (tasa > 0) {
                referencia = buscar_beta(masa_total, altura, objetivo, configuracion);

                mostrar_caso(masa_persona, masa_equipo, masa_total, altura,
                             objetivo, &configuracion);
                mostrar_resultado(&referencia, objetivo);

                if (referencia.exito) {
                    tiempos_ms = (double *)malloc((size_t)repeticiones * sizeof(double));

                    if (tiempos_ms != NULL) {
                        medir_latencia(masa_total, altura, objetivo, &configuracion,
                                       &referencia, tasa, tiempos_ms,
                                       (size_t)repeticiones, &distintas);
                        mostrar_medicion(tiempos_ms, (size_t)repeticiones, tasa, distintas);

                        programa_correcto = (distintas == 0);
                        if (!programa_correcto) {
                            mostrar_error("Las repeticiones no dieron todas el mismo resultado");
                        }

                        free(tiempos_ms);
                    } else {
                        mostrar_error("No hay memoria para guardar los tiempos");
                    }
                } else {
                    mostrar_error("La busqueda de beta fallo; no se mide la latencia");
                }
            } else {
                mostrar_error("El sistema no ofrece un reloj de alta resolucion");
            }
        } else {
            mostrar_error(motivo);
            mostrar_uso();
        }
    } else {
        mostrar_error(mensaje);
        mostrar_uso();
    }

    if (programa_correcto) {
        codigo_salida = 0;
    }

    return codigo_salida;
}

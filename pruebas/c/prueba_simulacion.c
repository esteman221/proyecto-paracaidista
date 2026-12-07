/* ============================================================================
 * Archivo : prueba_simulacion.c
 * Proyecto: Simulacion de caida amortiguada (pruebas de la implementacion en
 *           C11)
 *
 * Proposito:
 *   Probar la simulacion de una caida y la localizacion del impacto
 *   (src/c/simulacion.c):
 *     - simular_caida con m = 130 kg y H = 1500 m para beta = 0, 1, 10, 100
 *       y 600 kg/s, con H = 1 mm y con H = 1.5 cm y beta = 2000 kg/s;
 *     - el contador pasos_rk4 de simular_caida con H = 1 mm;
 *     - refinar_impacto llamado directamente desde un estado exacto anterior
 *       al suelo;
 *     - los caminos de error: refinamiento incompleto, intervalo irreducible,
 *       limite de pasos, paso temporal invalido y resultado numerico no
 *       finito.
 *
 * Relacion con el diseno (docs/disenno-algoritmo.md):
 *   - Seccion 9.2: parametros numericos.
 *   - Secciones 9.5 y 9.6: simular_caida y sus motivos.
 *   - Seccion 9.7: refinar_impacto.
 * ========================================================================== */

#include <math.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>

#include "aserciones.h"
#include "modelo.h"
#include "simulacion.h"
#include "solucion_analitica.h"
#include "tipos.h"

/* Masa total del caso de estudio (80 + 50 kg), en kg. */
#define MASA_CASO 130.0
/* Altura del caso de estudio, en m. */
#define ALTURA_CASO 1500.0
/* Altura menor que la recorrida en el primer paso de caida libre. */
#define ALTURA_PRIMER_PASO 1.0e-3
/* Caso con beta > 10 m: h = 0.2 m / beta = 0.013 s. */
#define BETA_TRANSITORIA 2000.0
#define ALTURA_TRANSITORIA 0.015
/* Caso de refinar_impacto. */
#define BETA_REFINAMIENTO 10.0
#define ALTURA_REFINAMIENTO 100.0
#define FRACCION_PREVIA 0.3

/* ----------------------------------------------------------------------------
 * probar_simular_caida (seccion 9.6)
 *
 * Proposito:
 *   Simular una caida y comparar el impacto con el exacto.
 * -------------------------------------------------------------------------- */
static void probar_simular_caida(const char *etiqueta, double altura_caida,
                                 double beta,
                                 configuracion_numerica configuracion,
                                 int *fallos) {
    resultado_caida resultado;
    double tiempo;
    double cota_tiempo;
    double cota_distancia;
    double cota_velocidad;
    char nombre[128];

    resultado = simular_caida(MASA_CASO, altura_caida, beta, configuracion);
    tiempo = tiempo_impacto_analitico(MASA_CASO, beta, altura_caida);
    cotas_impacto(MASA_CASO, beta, altura_caida,
                  paso_disenno(MASA_CASO, beta, configuracion),
                  resultado.pasos_rk4, configuracion.tolerancia_tiempo,
                  &cota_tiempo, &cota_distancia, &cota_velocidad);

    (void)snprintf(nombre, sizeof(nombre), "%s: oraculo x(T) = H", etiqueta);
    verificar_cercano(nombre, distancia_analitica(tiempo, MASA_CASO, beta),
                      altura_caida, 4.0 * espaciado(altura_caida), fallos);

    (void)snprintf(nombre, sizeof(nombre), "%s: exito", etiqueta);
    verificar_verdadero(nombre, resultado.exito, fallos);

    (void)snprintf(nombre, sizeof(nombre), "%s: motivo", etiqueta);
    verificar_texto(nombre, resultado.motivo, "Impacto localizado", fallos);

    (void)snprintf(nombre, sizeof(nombre), "%s: x = H", etiqueta);
    verificar_cercano(nombre, resultado.x, altura_caida, cota_distancia,
                      fallos);

    (void)snprintf(nombre, sizeof(nombre), "%s: t frente a la analitica",
                   etiqueta);
    verificar_cercano(nombre, resultado.t, tiempo, cota_tiempo, fallos);

    (void)snprintf(nombre, sizeof(nombre), "%s: v frente a la analitica",
                   etiqueta);
    verificar_cercano(nombre, resultado.v,
                      velocidad_analitica(tiempo, MASA_CASO, beta),
                      cota_velocidad, fallos);
}

/* ----------------------------------------------------------------------------
 * probar_pasos_primer_paso (secciones 9.6 y 9.7)
 *
 * Proposito:
 *   Comprobar que pasos_rk4 de simular_caida cuenta todas las llamadas a
 *   paso_rk4: bucle principal y refinamiento.
 * -------------------------------------------------------------------------- */
static void probar_pasos_primer_paso(configuracion_numerica configuracion,
                                     int *fallos) {
    const int64_t pasos_bucle = 1;
    const int64_t evaluacion_final = 1;
    resultado_caida resultado;
    double h;
    double x_paso;
    double v_paso;
    int64_t iteraciones_biseccion;
    int64_t pasos_esperados;

    h = paso_disenno(MASA_CASO, 0.0, configuracion);

    paso_rk4(0.0, 0.0, MASA_CASO, 0.0, h, &x_paso, &v_paso);
    verificar_verdadero(
        "simular_caida, H = 1 mm, beta = 0: precondicion un paso h alcanza H",
        x_paso >= ALTURA_PRIMER_PASO, fallos);

    iteraciones_biseccion =
        (int64_t)ceil(log(h / configuracion.tolerancia_tiempo) / log(2.0));
    pasos_esperados = pasos_bucle + iteraciones_biseccion + evaluacion_final;

    resultado =
        simular_caida(MASA_CASO, ALTURA_PRIMER_PASO, 0.0, configuracion);

    verificar_entero("simular_caida, H = 1 mm, beta = 0: pasos de paso_rk4",
                     resultado.pasos_rk4, pasos_esperados, fallos);
}

/* ----------------------------------------------------------------------------
 * estado_previo_al_impacto
 *
 * Proposito:
 *   Preparar el estado exacto a FRACCION_PREVIA * h del impacto del caso de
 *   refinar_impacto, y el tiempo adicional exacto hasta el suelo.
 * -------------------------------------------------------------------------- */
static void estado_previo_al_impacto(double h, double *x, double *v,
                                     double *dt_exacto, double *tiempo) {
    double tiempo_previo;

    *tiempo = tiempo_impacto_analitico(MASA_CASO, BETA_REFINAMIENTO,
                                       ALTURA_REFINAMIENTO);
    tiempo_previo = *tiempo - FRACCION_PREVIA * h;
    *dt_exacto = *tiempo - tiempo_previo;
    *x = distancia_analitica(tiempo_previo, MASA_CASO, BETA_REFINAMIENTO);
    *v = velocidad_analitica(tiempo_previo, MASA_CASO, BETA_REFINAMIENTO);
}

/* ----------------------------------------------------------------------------
 * probar_refinar_impacto (seccion 9.7)
 *
 * Proposito:
 *   Llamar a refinar_impacto desde un estado exacto anterior al suelo y
 *   comprobar el resultado.
 * -------------------------------------------------------------------------- */
static void probar_refinar_impacto(configuracion_numerica configuracion,
                                   int *fallos) {
    resultado_impacto impacto;
    double h;
    double x;
    double v;
    double dt_exacto;
    double tiempo;
    double x_paso;
    double v_paso;
    double cota_tiempo;
    double cota_distancia;
    double cota_velocidad;
    int evaluaciones_esperadas;

    h = paso_disenno(MASA_CASO, BETA_REFINAMIENTO, configuracion);
    estado_previo_al_impacto(h, &x, &v, &dt_exacto, &tiempo);

    paso_rk4(x, v, MASA_CASO, BETA_REFINAMIENTO, h, &x_paso, &v_paso);
    verificar_verdadero(
        "refinar_impacto: precondicion x < H <= x tras un paso h",
        x < ALTURA_REFINAMIENTO && x_paso >= ALTURA_REFINAMIENTO, fallos);

    impacto = refinar_impacto(
        x, v, MASA_CASO, BETA_REFINAMIENTO, ALTURA_REFINAMIENTO, h,
        configuracion.tolerancia_tiempo, configuracion.max_refinamientos);

    evaluaciones_esperadas =
        (int)ceil(log(h / configuracion.tolerancia_tiempo) / log(2.0)) + 1;
    cotas_impacto(MASA_CASO, BETA_REFINAMIENTO, ALTURA_REFINAMIENTO, h,
                  (int64_t)impacto.evaluaciones_rk4,
                  configuracion.tolerancia_tiempo, &cota_tiempo,
                  &cota_distancia, &cota_velocidad);

    verificar_verdadero("refinar_impacto: exito", impacto.exito, fallos);
    verificar_texto("refinar_impacto: motivo", impacto.motivo,
                    "Impacto localizado", fallos);
    verificar_verdadero("refinar_impacto: 0 <= dt <= h",
                        impacto.dt >= 0.0 && impacto.dt <= h, fallos);
    verificar_cercano("refinar_impacto: distancia = H", impacto.distancia,
                      ALTURA_REFINAMIENTO, cota_distancia, fallos);
    verificar_cercano("refinar_impacto: dt frente a la analitica", impacto.dt,
                      dt_exacto, cota_tiempo, fallos);
    verificar_cercano(
        "refinar_impacto: v frente a la analitica", impacto.velocidad,
        velocidad_analitica(tiempo, MASA_CASO, BETA_REFINAMIENTO),
        cota_velocidad, fallos);
    verificar_entero("refinar_impacto: evaluaciones de paso_rk4",
                     impacto.evaluaciones_rk4, evaluaciones_esperadas, fallos);
}

/* ----------------------------------------------------------------------------
 * probar_refinamiento_incompleto (seccion 9.7)
 * -------------------------------------------------------------------------- */
static void probar_refinamiento_incompleto(configuracion_numerica configuracion,
                                           int *fallos) {
    resultado_impacto impacto;
    double h;
    double x;
    double v;
    double dt_exacto;
    double tiempo;

    h = paso_disenno(MASA_CASO, BETA_REFINAMIENTO, configuracion);
    estado_previo_al_impacto(h, &x, &v, &dt_exacto, &tiempo);

    impacto = refinar_impacto(x, v, MASA_CASO, BETA_REFINAMIENTO,
                              ALTURA_REFINAMIENTO, h,
                              configuracion.tolerancia_tiempo, 5);

    verificar_verdadero("refinar_impacto, 5 refinamientos: sin exito",
                        !impacto.exito, fallos);
    verificar_texto("refinar_impacto, 5 refinamientos: motivo", impacto.motivo,
                    "Refinamiento incompleto", fallos);
    verificar_entero("refinar_impacto, 5 refinamientos: evaluaciones",
                     impacto.evaluaciones_rk4, 5, fallos);
}

/* ----------------------------------------------------------------------------
 * probar_intervalo_irreducible (seccion 9.7)
 * -------------------------------------------------------------------------- */
static void probar_intervalo_irreducible(configuracion_numerica configuracion,
                                         int *fallos) {
    resultado_impacto impacto;
    double h;
    double x;
    double v;
    double dt_exacto;
    double tiempo;

    h = paso_disenno(MASA_CASO, BETA_REFINAMIENTO, configuracion);
    estado_previo_al_impacto(h, &x, &v, &dt_exacto, &tiempo);

    impacto = refinar_impacto(x, v, MASA_CASO, BETA_REFINAMIENTO,
                              ALTURA_REFINAMIENTO, h, 1.0e-300,
                              configuracion.max_refinamientos);

    verificar_verdadero("refinar_impacto, tolerancia 1e-300 s: sin exito",
                        !impacto.exito, fallos);
    verificar_texto("refinar_impacto, tolerancia 1e-300 s: motivo",
                    impacto.motivo, "No se puede reducir mas el intervalo",
                    fallos);
}

/* ----------------------------------------------------------------------------
 * probar_limite_pasos (seccion 9.6)
 * -------------------------------------------------------------------------- */
static void probar_limite_pasos(configuracion_numerica configuracion,
                                int *fallos) {
    configuracion_numerica limitada;
    resultado_caida resultado;

    limitada = configuracion;
    limitada.max_pasos = 10;
    resultado = simular_caida(MASA_CASO, ALTURA_CASO, 0.0, limitada);

    verificar_verdadero("simular_caida, max_pasos = 10: sin exito",
                        !resultado.exito, fallos);
    verificar_texto("simular_caida, max_pasos = 10: motivo", resultado.motivo,
                    "Limite de pasos alcanzado", fallos);
    verificar_entero("simular_caida, max_pasos = 10: pasos de paso_rk4",
                     resultado.pasos_rk4, 10, fallos);
}

/* ----------------------------------------------------------------------------
 * probar_paso_invalido (seccion 9.6)
 * -------------------------------------------------------------------------- */
static void probar_paso_invalido(configuracion_numerica configuracion,
                                 int *fallos) {
    configuracion_numerica sin_paso;
    resultado_caida resultado;

    sin_paso = configuracion;
    sin_paso.paso_maximo = 0.0;
    resultado =
        simular_caida(MASA_CASO, ALTURA_CASO, BETA_REFINAMIENTO, sin_paso);

    verificar_verdadero("simular_caida, paso_maximo = 0: sin exito",
                        !resultado.exito, fallos);
    verificar_texto("simular_caida, paso_maximo = 0: motivo", resultado.motivo,
                    "Paso temporal invalido", fallos);
    verificar_entero("simular_caida, paso_maximo = 0: pasos de paso_rk4",
                     resultado.pasos_rk4, 0, fallos);
}

/* ----------------------------------------------------------------------------
 * probar_resultado_no_finito (secciones 9.6 y 9.7)
 * -------------------------------------------------------------------------- */
static void probar_resultado_no_finito(configuracion_numerica configuracion,
                                       int *fallos) {
    const double masa_minima = 1.0e-10;
    const double beta_enorme = 1.0e300;
    const double altura_no_finita = 1.0;
    const double tolerancia_amplia = 1.0;
    resultado_caida resultado;
    resultado_impacto impacto;
    double h;

    resultado =
        simular_caida(masa_minima, ALTURA_CASO, beta_enorme, configuracion);
    verificar_verdadero("simular_caida, beta / m desborda: sin exito",
                        !resultado.exito, fallos);
    verificar_texto("simular_caida, beta / m desborda: motivo",
                    resultado.motivo, "Resultado numerico no finito", fallos);
    verificar_entero("simular_caida, beta / m desborda: pasos de paso_rk4",
                     resultado.pasos_rk4, 1, fallos);

    h = configuracion.paso_maximo;
    impacto = refinar_impacto(
        0.0, 0.0, masa_minima, beta_enorme, altura_no_finita, h,
        configuracion.tolerancia_tiempo, configuracion.max_refinamientos);
    verificar_verdadero("refinar_impacto, beta / m desborda: sin exito",
                        !impacto.exito, fallos);
    verificar_texto("refinar_impacto, beta / m desborda: motivo",
                    impacto.motivo, "Resultado numerico no finito", fallos);
    verificar_entero("refinar_impacto, beta / m desborda: evaluaciones",
                     impacto.evaluaciones_rk4, 1, fallos);

    impacto = refinar_impacto(0.0, 0.0, masa_minima, beta_enorme,
                              altura_no_finita, h, tolerancia_amplia,
                              configuracion.max_refinamientos);
    verificar_verdadero("refinar_impacto, sin biseccion, no finito: sin exito",
                        !impacto.exito, fallos);
    verificar_texto("refinar_impacto, sin biseccion, no finito: motivo",
                    impacto.motivo, "Resultado numerico no finito", fallos);
    verificar_entero("refinar_impacto, sin biseccion, no finito: evaluaciones",
                     impacto.evaluaciones_rk4, 1, fallos);
}

/* ----------------------------------------------------------------------------
 * probar_oraculo_sin_convergencia
 * -------------------------------------------------------------------------- */
static void probar_oraculo_sin_convergencia(int *fallos) {
    verificar_verdadero(
        "oraculo, beta = 1e-25: sin convergencia devuelve NaN",
        isnan(tiempo_impacto_analitico(1.0e4, 1.0e-25, 1.0e-6)), fallos);
}

int main(void) {
    const double betas[5] = {0.0, 1.0, 10.0, 100.0, 600.0};
    configuracion_numerica configuracion;
    char etiqueta[64];
    int fallos;
    size_t i;

    fallos = 0;
    configuracion = configuracion_por_defecto();

    for (i = 0; i < sizeof(betas) / sizeof(betas[0]); i++) {
        (void)snprintf(etiqueta, sizeof(etiqueta), "simular_caida, beta = %ld",
                       lround(betas[i]));
        probar_simular_caida(etiqueta, ALTURA_CASO, betas[i], configuracion,
                             &fallos);
    }
    probar_simular_caida("simular_caida, H = 1 mm, beta = 0",
                         ALTURA_PRIMER_PASO, 0.0, configuracion, &fallos);
    probar_pasos_primer_paso(configuracion, &fallos);
    probar_simular_caida("simular_caida, H = 1.5 cm, beta = 2000",
                         ALTURA_TRANSITORIA, BETA_TRANSITORIA, configuracion,
                         &fallos);

    probar_refinar_impacto(configuracion, &fallos);
    probar_refinamiento_incompleto(configuracion, &fallos);
    probar_intervalo_irreducible(configuracion, &fallos);
    probar_limite_pasos(configuracion, &fallos);
    probar_paso_invalido(configuracion, &fallos);
    probar_resultado_no_finito(configuracion, &fallos);
    probar_oraculo_sin_convergencia(&fallos);

    return (fallos > 0) ? 1 : 0;
}

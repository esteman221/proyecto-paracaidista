/* ============================================================================
 * Archivo : prueba_busqueda.c
 * Proyecto: Simulacion de caida amortiguada (pruebas de la implementacion en
 *           C11)
 *
 * Proposito:
 *   Probar la busqueda automatica de beta (src/c/busqueda.c):
 *     - el caso de estudio (masa total 130 kg, altura 1500 m, objetivo
 *       8 / 3.6 m/s) y el mismo salto sin equipo (masa 80 kg);
 *     - objetivo inalcanzable, objetivo alcanzado sin resistencia y alturas a
 *       ambos lados del umbral de viabilidad;
 *     - los demas motivos de fallo: viabilidad no finita, limite superior
 *       invalido, solucion no encerrada, limite de iteraciones, precision
 *       insuficiente de la caida libre y fallo de una simulacion;
 *     - el contador pasos_rk4 de la busqueda.
 *
 * Relacion con el diseno (docs/disenno-algoritmo.md):
 *   - Seccion 10.2: criterio |v_impacto - objetivo| <= 1e-6 m/s.
 *   - Seccion 10.3: viabilidad con la caida libre, raiz(2 g H).
 *   - Secciones 10.4 y 10.5: encierro por duplicacion y biseccion.
 *   - Seccion 10.6: motivos de buscar_beta.
 *   - docs/modelo-matematico.md seccion 8: beta lo calcula el algoritmo; la
 *     prueba no escribe su valor, lo deduce de m g / objetivo.
 * ========================================================================== */

#include <float.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>

#include "aserciones.h"
#include "busqueda.h"
#include "constantes.h"
#include "simulacion.h"
#include "solucion_analitica.h"
#include "tipos.h"

/* Masa total del caso de estudio (80 + 50 kg) y la del salto sin equipo, kg. */
#define MASA_CASO 130.0
#define MASA_SIN_EQUIPO 80.0
/* Altura del caso de estudio, en m. */
#define ALTURA_CASO 1500.0
/* Altura con la que ni la caida libre llega al objetivo. */
#define ALTURA_INALCANZABLE 0.1

/* ----------------------------------------------------------------------------
 * probar_busqueda_exitosa (secciones 10.2 a 10.6)
 *
 * Proposito:
 *   Buscar beta para un salto de 1500 m y comprobar la solucion.
 * -------------------------------------------------------------------------- */
static void probar_busqueda_exitosa(const char *etiqueta, double masa,
                                    configuracion_numerica configuracion,
                                    int *fallos) {
    resultado_busqueda resultado;
    double tolerancia;
    double beta_referencia;
    double cota_beta;
    double tiempo;
    double cota_tiempo;
    double cota_distancia;
    double cota_velocidad;
    char nombre[128];

    resultado = buscar_beta(masa, ALTURA_CASO, VELOCIDAD_OBJETIVO, configuracion);

    tolerancia = configuracion.tolerancia_velocidad;
    beta_referencia = masa * GRAVEDAD / VELOCIDAD_OBJETIVO;
    cota_beta = beta_referencia * tolerancia / (VELOCIDAD_OBJETIVO - tolerancia);

    tiempo = tiempo_impacto_analitico(masa, resultado.beta, ALTURA_CASO);
    cotas_impacto(masa, resultado.beta, ALTURA_CASO,
                  paso_disenno(masa, resultado.beta, configuracion),
                  resultado.caida.pasos_rk4, configuracion.tolerancia_tiempo,
                  &cota_tiempo, &cota_distancia, &cota_velocidad);

    (void)snprintf(nombre, sizeof(nombre), "%s: exito", etiqueta);
    verificar_verdadero(nombre, resultado.exito, fallos);

    (void)snprintf(nombre, sizeof(nombre), "%s: motivo", etiqueta);
    verificar_texto(nombre, resultado.motivo, "Resistencia encontrada", fallos);

    (void)snprintf(nombre, sizeof(nombre), "%s: simulacion final exitosa",
                   etiqueta);
    verificar_verdadero(nombre, resultado.caida.exito, fallos);

    (void)snprintf(nombre, sizeof(nombre), "%s: v = objetivo", etiqueta);
    verificar_cercano(nombre, resultado.caida.v, VELOCIDAD_OBJETIVO, tolerancia,
                      fallos);

    (void)snprintf(nombre, sizeof(nombre), "%s: x = H", etiqueta);
    verificar_cercano(nombre, resultado.caida.x, ALTURA_CASO, cota_distancia,
                      fallos);

    (void)snprintf(nombre, sizeof(nombre), "%s: beta = m g / objetivo",
                   etiqueta);
    verificar_cercano(nombre, resultado.beta, beta_referencia, cota_beta,
                      fallos);

    (void)snprintf(nombre, sizeof(nombre), "%s: t frente a la analitica",
                   etiqueta);
    verificar_cercano(nombre, resultado.caida.t, tiempo, cota_tiempo, fallos);

    (void)snprintf(nombre, sizeof(nombre), "%s: v frente a la analitica",
                   etiqueta);
    verificar_cercano(nombre, resultado.caida.v,
                      velocidad_analitica(tiempo, masa, resultado.beta),
                      cota_velocidad, fallos);
}

/* ----------------------------------------------------------------------------
 * probar_inalcanzable (seccion 10.3)
 * -------------------------------------------------------------------------- */
static void probar_inalcanzable(configuracion_numerica configuracion,
                                int *fallos) {
    resultado_busqueda resultado;

    resultado = buscar_beta(MASA_CASO, ALTURA_INALCANZABLE, VELOCIDAD_OBJETIVO,
                            configuracion);

    verificar_verdadero("buscar_beta, altura 0.1 m: sin exito",
                        !resultado.exito, fallos);
    verificar_texto("buscar_beta, altura 0.1 m: motivo", resultado.motivo,
                    "Velocidad objetivo inalcanzable", fallos);
    verificar_entero("buscar_beta, altura 0.1 m: simulaciones",
                     resultado.simulaciones, 0, fallos);
}

/* ----------------------------------------------------------------------------
 * probar_sin_resistencia (seccion 10.3)
 * -------------------------------------------------------------------------- */
static void probar_sin_resistencia(configuracion_numerica configuracion,
                                   int *fallos) {
    resultado_busqueda resultado;
    double altura_limite;

    altura_limite =
        (VELOCIDAD_OBJETIVO * VELOCIDAD_OBJETIVO) / (2.0 * GRAVEDAD);
    resultado = buscar_beta(MASA_CASO, altura_limite, VELOCIDAD_OBJETIVO,
                            configuracion);

    verificar_verdadero("buscar_beta, H = v^2/(2 g): exito", resultado.exito,
                        fallos);
    verificar_texto("buscar_beta, H = v^2/(2 g): motivo", resultado.motivo,
                    "Objetivo alcanzado sin resistencia", fallos);
    verificar_cercano("buscar_beta, H = v^2/(2 g): beta = 0", resultado.beta,
                      0.0, 0.0, fallos);
    verificar_cercano("buscar_beta, H = v^2/(2 g): v = objetivo",
                      resultado.caida.v, VELOCIDAD_OBJETIVO,
                      configuracion.tolerancia_velocidad, fallos);
    verificar_entero("buscar_beta, H = v^2/(2 g): simulaciones",
                     resultado.simulaciones, 1, fallos);
    verificar_entero("buscar_beta, H = v^2/(2 g): pasos_rk4 = los de la simulacion",
                     resultado.pasos_rk4, resultado.caida.pasos_rk4, fallos);
}

/* ----------------------------------------------------------------------------
 * probar_borde_viabilidad (seccion 10.3)
 * -------------------------------------------------------------------------- */
static void probar_borde_viabilidad(configuracion_numerica configuracion,
                                    int *fallos) {
    resultado_busqueda resultado;
    double tolerancia;
    double velocidad_libre;

    tolerancia = configuracion.tolerancia_velocidad;

    velocidad_libre = VELOCIDAD_OBJETIVO - 1.1 * tolerancia;
    resultado = buscar_beta(MASA_CASO,
                            (velocidad_libre * velocidad_libre) /
                                (2.0 * GRAVEDAD),
                            VELOCIDAD_OBJETIVO, configuracion);
    verificar_verdadero("buscar_beta, raiz(2 g H) = objetivo - 1.1 tol: sin exito",
                        !resultado.exito, fallos);
    verificar_texto("buscar_beta, raiz(2 g H) = objetivo - 1.1 tol: motivo",
                    resultado.motivo, "Velocidad objetivo inalcanzable", fallos);

    velocidad_libre = VELOCIDAD_OBJETIVO - 0.9 * tolerancia;
    resultado = buscar_beta(MASA_CASO,
                            (velocidad_libre * velocidad_libre) /
                                (2.0 * GRAVEDAD),
                            VELOCIDAD_OBJETIVO, configuracion);
    verificar_verdadero("buscar_beta, raiz(2 g H) = objetivo - 0.9 tol: exito",
                        resultado.exito, fallos);
    verificar_texto("buscar_beta, raiz(2 g H) = objetivo - 0.9 tol: motivo",
                    resultado.motivo, "Objetivo alcanzado sin resistencia",
                    fallos);
    verificar_cercano("buscar_beta, raiz(2 g H) = objetivo - 0.9 tol: v = objetivo",
                      resultado.caida.v, VELOCIDAD_OBJETIVO, tolerancia,
                      fallos);
}

/* ----------------------------------------------------------------------------
 * probar_viabilidad_no_finita (secciones 10.3 y 10.6)
 * -------------------------------------------------------------------------- */
static void probar_viabilidad_no_finita(configuracion_numerica configuracion,
                                        int *fallos) {
    resultado_busqueda resultado;

    resultado =
        buscar_beta(MASA_CASO, DBL_MAX, VELOCIDAD_OBJETIVO, configuracion);

    verificar_verdadero("buscar_beta, altura huge: sin exito", !resultado.exito,
                        fallos);
    verificar_texto("buscar_beta, altura huge: motivo", resultado.motivo,
                    "Fallo numerico al comprobar viabilidad", fallos);
    verificar_entero("buscar_beta, altura huge: simulaciones",
                     resultado.simulaciones, 0, fallos);
}

/* ----------------------------------------------------------------------------
 * probar_revisar_precision (secciones 10.3 y 10.6)
 * -------------------------------------------------------------------------- */
static void probar_revisar_precision(configuracion_numerica configuracion,
                                     int *fallos) {
    configuracion_numerica impacto_grueso;
    resultado_busqueda resultado;

    impacto_grueso = configuracion;
    impacto_grueso.tolerancia_tiempo = 1.0e-2;
    resultado = buscar_beta(
        MASA_CASO, (VELOCIDAD_OBJETIVO * VELOCIDAD_OBJETIVO) / (2.0 * GRAVEDAD),
        VELOCIDAD_OBJETIVO, impacto_grueso);

    verificar_verdadero("buscar_beta, tolerancia_tiempo = 1e-2: sin exito",
                        !resultado.exito, fallos);
    verificar_texto("buscar_beta, tolerancia_tiempo = 1e-2: motivo",
                    resultado.motivo, "Revisar precision de la simulacion",
                    fallos);
    verificar_entero("buscar_beta, tolerancia_tiempo = 1e-2: simulaciones",
                     resultado.simulaciones, 1, fallos);
}

/* ----------------------------------------------------------------------------
 * probar_viabilidad_sin_pasos (secciones 10.3 y 10.6)
 * -------------------------------------------------------------------------- */
static void probar_viabilidad_sin_pasos(configuracion_numerica configuracion,
                                        int *fallos) {
    configuracion_numerica sin_pasos;
    resultado_busqueda resultado;

    sin_pasos = configuracion;
    sin_pasos.max_pasos = 0;
    resultado = buscar_beta(
        MASA_CASO, (VELOCIDAD_OBJETIVO * VELOCIDAD_OBJETIVO) / (2.0 * GRAVEDAD),
        VELOCIDAD_OBJETIVO, sin_pasos);

    verificar_verdadero(
        "buscar_beta, H = v^2/(2 g), max_pasos = 0: sin exito",
        !resultado.exito, fallos);
    verificar_texto("buscar_beta, H = v^2/(2 g), max_pasos = 0: motivo",
                    resultado.motivo, "Limite de pasos alcanzado", fallos);
    verificar_entero("buscar_beta, H = v^2/(2 g), max_pasos = 0: simulaciones",
                     resultado.simulaciones, 1, fallos);
}

/* ----------------------------------------------------------------------------
 * probar_limite_superior_invalido (secciones 10.4 y 10.6)
 * -------------------------------------------------------------------------- */
static void probar_limite_superior_invalido(
    configuracion_numerica configuracion, int *fallos) {
    const double masa_enorme = 1.0e308;
    resultado_busqueda resultado;

    resultado =
        buscar_beta(masa_enorme, ALTURA_CASO, VELOCIDAD_OBJETIVO, configuracion);

    verificar_verdadero("buscar_beta, masa 1e308: sin exito", !resultado.exito,
                        fallos);
    verificar_texto("buscar_beta, masa 1e308: motivo", resultado.motivo,
                    "Limite superior invalido", fallos);
    verificar_entero("buscar_beta, masa 1e308: simulaciones",
                     resultado.simulaciones, 1, fallos);
}

/* ----------------------------------------------------------------------------
 * probar_sin_encierro (seccion 10.4)
 * -------------------------------------------------------------------------- */
static void probar_sin_encierro(configuracion_numerica configuracion,
                                int *fallos) {
    configuracion_numerica sin_expansiones;
    resultado_busqueda resultado;

    sin_expansiones = configuracion;
    sin_expansiones.max_expansiones = 0;
    resultado = buscar_beta(MASA_CASO, ALTURA_CASO, VELOCIDAD_OBJETIVO,
                            sin_expansiones);

    verificar_verdadero("buscar_beta, max_expansiones = 0: sin exito",
                        !resultado.exito, fallos);
    verificar_texto("buscar_beta, max_expansiones = 0: motivo",
                    resultado.motivo, "No se pudo encerrar la solucion", fallos);
    verificar_entero("buscar_beta, max_expansiones = 0: simulaciones",
                     resultado.simulaciones, 1, fallos);
}

/* ----------------------------------------------------------------------------
 * probar_limite_iteraciones (seccion 10.5)
 * -------------------------------------------------------------------------- */
static void probar_limite_iteraciones(configuracion_numerica configuracion,
                                      int *fallos) {
    const int simulaciones_encierro = 4;
    configuracion_numerica una_iteracion;
    resultado_busqueda resultado;
    resultado_caida caida;
    double betas_simulados[5];
    int64_t pasos_esperados;
    int k;

    una_iteracion = configuracion;
    una_iteracion.max_busqueda = 1;
    resultado = buscar_beta(MASA_CASO, ALTURA_CASO, VELOCIDAD_OBJETIVO,
                            una_iteracion);

    betas_simulados[0] = MASA_CASO / TIEMPO_REFERENCIA;
    for (k = 1; k < simulaciones_encierro; k++) {
        betas_simulados[k] = 2.0 * betas_simulados[k - 1];
    }
    betas_simulados[simulaciones_encierro] =
        betas_simulados[simulaciones_encierro - 1] / 2.0;

    pasos_esperados = 0;
    for (k = 0; k < simulaciones_encierro + 1; k++) {
        caida = simular_caida(MASA_CASO, ALTURA_CASO, betas_simulados[k],
                              una_iteracion);
        pasos_esperados = pasos_esperados + caida.pasos_rk4;
    }

    verificar_verdadero("buscar_beta, max_busqueda = 1: sin exito",
                        !resultado.exito, fallos);
    verificar_texto("buscar_beta, max_busqueda = 1: motivo", resultado.motivo,
                    "Limite de iteraciones de busqueda alcanzado", fallos);
    verificar_entero("buscar_beta, max_busqueda = 1: simulaciones",
                     resultado.simulaciones, 5, fallos);
    verificar_cercano(
        "buscar_beta, max_busqueda = 1: beta = punto medio de [0, 1040]",
        resultado.beta, 4.0 * MASA_CASO / TIEMPO_REFERENCIA, 0.0, fallos);
    verificar_entero(
        "buscar_beta, max_busqueda = 1: pasos_rk4 = suma de las simulaciones",
        resultado.pasos_rk4, pasos_esperados, fallos);
}

/* ----------------------------------------------------------------------------
 * probar_fallo_simulacion (seccion 10.6)
 * -------------------------------------------------------------------------- */
static void probar_fallo_simulacion(configuracion_numerica configuracion,
                                    int *fallos) {
    configuracion_numerica pocos_pasos;
    resultado_busqueda resultado;

    pocos_pasos = configuracion;
    pocos_pasos.max_pasos = 10;
    resultado =
        buscar_beta(MASA_CASO, ALTURA_CASO, VELOCIDAD_OBJETIVO, pocos_pasos);

    verificar_verdadero("buscar_beta, max_pasos = 10: sin exito",
                        !resultado.exito, fallos);
    verificar_texto("buscar_beta, max_pasos = 10: motivo", resultado.motivo,
                    "Limite de pasos alcanzado", fallos);
    verificar_entero("buscar_beta, max_pasos = 10: simulaciones",
                     resultado.simulaciones, 1, fallos);
}

int main(void) {
    configuracion_numerica configuracion;
    int fallos;

    fallos = 0;
    configuracion = configuracion_por_defecto();

    probar_busqueda_exitosa("buscar_beta, caso de estudio", MASA_CASO,
                            configuracion, &fallos);
    probar_busqueda_exitosa("buscar_beta, masa del equipo 0", MASA_SIN_EQUIPO,
                            configuracion, &fallos);
    probar_inalcanzable(configuracion, &fallos);
    probar_sin_resistencia(configuracion, &fallos);
    probar_borde_viabilidad(configuracion, &fallos);
    probar_viabilidad_no_finita(configuracion, &fallos);
    probar_revisar_precision(configuracion, &fallos);
    probar_viabilidad_sin_pasos(configuracion, &fallos);
    probar_limite_superior_invalido(configuracion, &fallos);
    probar_sin_encierro(configuracion, &fallos);
    probar_limite_iteraciones(configuracion, &fallos);
    probar_fallo_simulacion(configuracion, &fallos);

    return (fallos > 0) ? 1 : 0;
}

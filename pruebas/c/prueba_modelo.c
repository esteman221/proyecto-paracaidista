/* ============================================================================
 * Archivo : prueba_modelo.c
 * Proyecto: Simulacion de caida amortiguada (pruebas de la implementacion en
 *           C11)
 *
 * Proposito:
 *   Probar el modelo fisico y el paso de Runge-Kutta (src/c/modelo.c):
 *     - calcular_derivadas con valores cuyo resultado se conoce exactamente;
 *     - paso_rk4 con h = 0, que no debe cambiar el estado;
 *     - paso_rk4 integrado con paso fijo desde el reposo hasta t ~ 10 s,
 *       frente a la solucion analitica, con m = 130 kg y
 *       beta = 0, 1, 10, 100, 600 y 2000 kg/s;
 *     - el orden 4 del metodo: al dividir h entre 2, el error se divide
 *       entre 16.
 *
 * Relacion con el diseno:
 *   - docs/disenno-algoritmo.md seccion 7: calcular_derivadas.
 *   - docs/disenno-algoritmo.md seccion 8: paso_rk4.
 *   - docs/disenno-algoritmo.md seccion 9.3: h = min(0.02, 0.2 m / beta).
 *   - docs/modelo-matematico.md seccion 9: solucion analitica.
 * ========================================================================== */

#include <float.h>
#include <math.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>

#include "aserciones.h"
#include "constantes.h"
#include "modelo.h"
#include "solucion_analitica.h"
#include "tipos.h"

/* Masa total del caso de estudio (80 + 50 kg), en kg. */
#define MASA_CASO 130.0
/* Tiempo final aproximado de la integracion, en s. */
#define TIEMPO_FINAL 10.0

/* ----------------------------------------------------------------------------
 * probar_calcular_derivadas (seccion 7)
 *
 * Proposito:
 *   Comprobar dx/dt = v y dv/dt = g - (beta / m) v con valores conocidos y en
 *   la velocidad limite.
 *
 * Entradas y salidas:
 *   fallos : puntero al contador de fallas del programa.
 * -------------------------------------------------------------------------- */
static void probar_calcular_derivadas(int *fallos) {
    double derivada_distancia;
    double derivada_velocidad;
    double velocidad_limite;

    /* Reposo: dv/dt debe ser g sin redondeo. */
    calcular_derivadas(0.0, MASA_CASO, 600.0, &derivada_distancia,
                       &derivada_velocidad);
    verificar_cercano("calcular_derivadas, reposo: dx/dt = 0",
                      derivada_distancia, 0.0, 0.0, fallos);
    verificar_cercano("calcular_derivadas, reposo: dv/dt = g",
                      derivada_velocidad, GRAVEDAD, 0.0, fallos);

    /* Sin resistencia (beta = 0): dv/dt = g para cualquier velocidad. */
    calcular_derivadas(50.0, MASA_CASO, 0.0, &derivada_distancia,
                       &derivada_velocidad);
    verificar_cercano("calcular_derivadas, beta = 0: dx/dt = v",
                      derivada_distancia, 50.0, 0.0, fallos);
    verificar_cercano("calcular_derivadas, beta = 0: dv/dt = g",
                      derivada_velocidad, GRAVEDAD, 0.0, fallos);

    /* m = 4, beta = 2, v = 3: calculo exacto en binario. */
    calcular_derivadas(3.0, 4.0, 2.0, &derivada_distancia, &derivada_velocidad);
    verificar_cercano("calcular_derivadas, m = 4, beta = 2, v = 3: dx/dt",
                      derivada_distancia, 3.0, 0.0, fallos);
    verificar_cercano("calcular_derivadas, m = 4, beta = 2, v = 3: dv/dt",
                      derivada_velocidad, GRAVEDAD - 1.5, 0.0, fallos);

    /* En la velocidad limite m g / beta la aceleracion es nula. */
    velocidad_limite = MASA_CASO * GRAVEDAD / 10.0;
    calcular_derivadas(velocidad_limite, MASA_CASO, 10.0, &derivada_distancia,
                       &derivada_velocidad);
    verificar_cercano("calcular_derivadas, velocidad limite: dv/dt = 0",
                      derivada_velocidad, 0.0, 4.0 * DBL_EPSILON * GRAVEDAD,
                      fallos);
}

/* ----------------------------------------------------------------------------
 * probar_paso_nulo (seccion 8)
 *
 * Proposito:
 *   Comprobar que un paso de duracion 0 devuelve el mismo estado.
 *
 * Entradas y salidas:
 *   fallos : puntero al contador de fallas del programa.
 * -------------------------------------------------------------------------- */
static void probar_paso_nulo(int *fallos) {
    double x_nuevo;
    double v_nuevo;

    paso_rk4(12.5, 3.25, MASA_CASO, 10.0, 0.0, &x_nuevo, &v_nuevo);
    verificar_cercano("paso_rk4 con h = 0: conserva x", x_nuevo, 12.5, 0.0,
                      fallos);
    verificar_cercano("paso_rk4 con h = 0: conserva v", v_nuevo, 3.25, 0.0,
                      fallos);
}

/* ----------------------------------------------------------------------------
 * integrar_desde_reposo
 *
 * Proposito:
 *   Avanzar desde el reposo con paso_rk4 y paso fijo h, y registrar a lo largo
 *   de la integracion el mayor error frente a la solucion analitica y la
 *   mayor estimacion del error de truncamiento.
 *
 * Entradas:
 *   beta  : constante de resistencia, en kg/s.
 *   h     : paso temporal, en s.
 *   pasos : cantidad de pasos.
 *
 * Salidas:
 *   x, v                : estado final, en m y m/s.
 *   error_maximo_v      : mayor |v - v_analitica| en los pasos, en m/s.
 *   error_maximo_x      : mayor |x - x_analitica| en los pasos, en m.
 *   estimacion_maxima_v : mayor error_rk4_velocidad en los pasos, en m/s.
 *   estimacion_maxima_x : mayor error_rk4_distancia en los pasos, en m.
 * -------------------------------------------------------------------------- */
static void integrar_desde_reposo(double beta, double h, int pasos, double *x,
                                  double *v, double *error_maximo_v,
                                  double *error_maximo_x,
                                  double *estimacion_maxima_v,
                                  double *estimacion_maxima_x) {
    double t;
    double x_nuevo;
    double v_nuevo;
    int paso;

    *x = 0.0;
    *v = 0.0;
    *error_maximo_v = 0.0;
    *error_maximo_x = 0.0;
    *estimacion_maxima_v = 0.0;
    *estimacion_maxima_x = 0.0;

    for (paso = 1; paso <= pasos; paso++) {
        paso_rk4(*x, *v, MASA_CASO, beta, h, &x_nuevo, &v_nuevo);
        *x = x_nuevo;
        *v = v_nuevo;
        t = (double)paso * h;

        *error_maximo_v = fmax(
            *error_maximo_v, fabs(*v - velocidad_analitica(t, MASA_CASO, beta)));
        *error_maximo_x = fmax(
            *error_maximo_x, fabs(*x - distancia_analitica(t, MASA_CASO, beta)));
        *estimacion_maxima_v = fmax(
            *estimacion_maxima_v, error_rk4_velocidad(t, MASA_CASO, beta, h));
        *estimacion_maxima_x = fmax(
            *estimacion_maxima_x, error_rk4_distancia(t, MASA_CASO, beta, h));
    }
}

/* ----------------------------------------------------------------------------
 * probar_rk4_contra_analitica (secciones 8 y 9.3; modelo seccion 9)
 *
 * Proposito:
 *   Integrar hasta t ~ 10 s con el paso del diseno y comparar con la
 *   solucion analitica el estado final y el mayor error del recorrido.
 *
 * Entradas:
 *   beta : constante de resistencia, en kg/s.
 *   h    : paso del diseno para esa beta, en s.
 *
 * Entradas y salidas:
 *   fallos : puntero al contador de fallas del programa.
 * -------------------------------------------------------------------------- */
static void probar_rk4_contra_analitica(double beta, double h, int *fallos) {
    double x;
    double v;
    double error_maximo_v;
    double error_maximo_x;
    double estimacion_maxima_v;
    double estimacion_maxima_x;
    double t;
    double v_exacta;
    double x_exacta;
    double redondeo_v;
    double redondeo_x;
    int pasos;
    char nombre[96];

    pasos = (int)llround(TIEMPO_FINAL / h);
    integrar_desde_reposo(beta, h, pasos, &x, &v, &error_maximo_v,
                          &error_maximo_x, &estimacion_maxima_v,
                          &estimacion_maxima_x);

    t = (double)pasos * h;
    v_exacta = velocidad_analitica(t, MASA_CASO, beta);
    x_exacta = distancia_analitica(t, MASA_CASO, beta);

    redondeo_v =
        redondeo_velocidad((int64_t)pasos, MASA_CASO, beta, h, v_exacta);
    redondeo_x = (double)pasos * espaciado(x_exacta);

    (void)snprintf(nombre, sizeof(nombre), "rk4, beta = %ld: v(%.3f s)",
                   lround(beta), t);
    verificar_cercano(
        nombre, v, v_exacta,
        2.0 * error_rk4_velocidad(t, MASA_CASO, beta, h) + redondeo_v, fallos);

    (void)snprintf(nombre, sizeof(nombre), "rk4, beta = %ld: x(%.3f s)",
                   lround(beta), t);
    verificar_cercano(
        nombre, x, x_exacta,
        2.0 * error_rk4_distancia(t, MASA_CASO, beta, h) + redondeo_x, fallos);

    (void)snprintf(nombre, sizeof(nombre),
                   "rk4, beta = %ld: error maximo de v en [0, %.3f] s",
                   lround(beta), t);
    verificar_cercano(nombre, error_maximo_v, 0.0,
                      2.0 * estimacion_maxima_v + redondeo_v, fallos);

    (void)snprintf(nombre, sizeof(nombre),
                   "rk4, beta = %ld: error maximo de x en [0, %.3f] s",
                   lround(beta), t);
    verificar_cercano(nombre, error_maximo_x, 0.0,
                      2.0 * estimacion_maxima_x + redondeo_x, fallos);
}

/* ----------------------------------------------------------------------------
 * probar_orden_rk4 (seccion 8)
 *
 * Proposito:
 *   Medir el orden del metodo: integrar hasta 10 s con h y con h / 2 y
 *   calcular p = log2(error(h) / error(h / 2)) con el mayor error de la
 *   velocidad.
 *
 * Entradas:
 *   beta : constante de resistencia, en kg/s.
 *   h    : paso del diseno para esa beta, en s.
 *
 * Entradas y salidas:
 *   fallos : puntero al contador de fallas del programa.
 * -------------------------------------------------------------------------- */
static void probar_orden_rk4(double beta, double h, int *fallos) {
    double x;
    double v;
    double error_x;
    double estimacion_v;
    double estimacion_x;
    double error_paso;
    double error_medio_paso;
    double orden;
    int pasos;
    char nombre[96];

    pasos = (int)llround(TIEMPO_FINAL / h);
    integrar_desde_reposo(beta, h, pasos, &x, &v, &error_paso, &error_x,
                          &estimacion_v, &estimacion_x);
    integrar_desde_reposo(beta, h / 2.0, 2 * pasos, &x, &v, &error_medio_paso,
                          &error_x, &estimacion_v, &estimacion_x);

    orden = log(error_paso / error_medio_paso) / log(2.0);

    (void)snprintf(nombre, sizeof(nombre),
                   "rk4, beta = %ld: orden observado con h y h/2",
                   lround(beta));
    verificar_cercano(nombre, orden, 4.0, 0.1, fallos);
}

int main(void) {
    const double betas[6] = {0.0, 1.0, 10.0, 100.0, 600.0, 2000.0};
    const double betas_orden[2] = {100.0, 600.0};
    configuracion_numerica configuracion;
    int fallos;
    size_t i;

    fallos = 0;
    configuracion = configuracion_por_defecto();

    probar_calcular_derivadas(&fallos);
    probar_paso_nulo(&fallos);

    for (i = 0; i < sizeof(betas) / sizeof(betas[0]); i++) {
        probar_rk4_contra_analitica(
            betas[i], paso_disenno(MASA_CASO, betas[i], configuracion), &fallos);
    }

    for (i = 0; i < sizeof(betas_orden) / sizeof(betas_orden[0]); i++) {
        probar_orden_rk4(
            betas_orden[i],
            paso_disenno(MASA_CASO, betas_orden[i], configuracion), &fallos);
    }

    return (fallos > 0) ? 1 : 0;
}

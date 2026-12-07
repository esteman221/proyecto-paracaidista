/* ============================================================================
 * Archivo : prueba_validacion.c
 * Proyecto: Simulacion de caida amortiguada (pruebas de la implementacion en
 *           C11)
 *
 * Proposito:
 *   Probar la validacion de las entradas sin pasar por la consola:
 *     - validar_datos (src/c/validacion.c): rechazo de masas de la persona y
 *       alturas no positivas, de masas del equipo negativas, de valores no
 *       finitos y de una suma de masas que desborda, con el motivo exacto;
 *       aceptacion de la masa del equipo 0 y del caso de estudio;
 *     - convertir_texto_a_real (src/c/entrada_salida.c): textos que son un
 *       unico numero y textos que no lo son.
 *
 * Relacion con el diseno (docs/disenno-algoritmo.md):
 *   - Seccion 2 "Entradas del usuario": valores numericos y finitos; masa de
 *     la persona y altura positivas; masa del equipo cero o positiva.
 *   - Seccion 5: validar_datos devuelve validez, causa y masa total.
 *   - Diagrama 07-entrada-datos.svg: cada entrada completa debe convertirse
 *     a un numero.
 * ========================================================================== */

#include <math.h>
#include <stdbool.h>
#include <stdio.h>

#include "aserciones.h"
#include "constantes.h"
#include "entrada_salida.h"
#include "validacion.h"

/* Datos del caso de estudio: masas en kg y altura en m. */
#define PERSONA_CASO 80.0
#define EQUIPO_CASO 50.0
#define ALTURA_CASO 1500.0
/* Masas finitas cuya suma desborda. */
#define MASA_ENORME 1.0e308

/* ----------------------------------------------------------------------------
 * probar_rechazo (secciones 2 y 5)
 * -------------------------------------------------------------------------- */
static void probar_rechazo(const char *caso, double masa_persona,
                           double masa_equipo, double altura_salto,
                           const char *motivo_esperado, int *fallos) {
    bool valido;
    char motivo[LARGO_MOTIVO];
    double masa_total;
    char nombre[128];

    validar_datos(masa_persona, masa_equipo, altura_salto, &valido, motivo,
                  &masa_total);

    (void)snprintf(nombre, sizeof(nombre), "validar_datos, %s: rechazado",
                   caso);
    verificar_verdadero(nombre, !valido, fallos);

    (void)snprintf(nombre, sizeof(nombre), "validar_datos, %s: motivo", caso);
    verificar_texto(nombre, motivo, motivo_esperado, fallos);
}

/* ----------------------------------------------------------------------------
 * probar_aceptacion (secciones 2 y 5)
 * -------------------------------------------------------------------------- */
static void probar_aceptacion(const char *caso, double masa_persona,
                              double masa_equipo, double altura_salto,
                              double masa_esperada, int *fallos) {
    bool valido;
    char motivo[LARGO_MOTIVO];
    double masa_total;
    char nombre[128];

    validar_datos(masa_persona, masa_equipo, altura_salto, &valido, motivo,
                  &masa_total);

    (void)snprintf(nombre, sizeof(nombre), "validar_datos, %s: valido", caso);
    verificar_verdadero(nombre, valido, fallos);

    (void)snprintf(nombre, sizeof(nombre), "validar_datos, %s: motivo", caso);
    verificar_texto(nombre, motivo, "Datos validos", fallos);

    (void)snprintf(nombre, sizeof(nombre), "validar_datos, %s: masa total",
                   caso);
    verificar_cercano(nombre, masa_total, masa_esperada, 0.0, fallos);
}

/* ----------------------------------------------------------------------------
 * probar_conversion_aceptada (diagrama 07)
 * -------------------------------------------------------------------------- */
static void probar_conversion_aceptada(const char *caso, const char *texto,
                                       double esperado, int *fallos) {
    double valor;
    bool correcto;
    char nombre[128];

    convertir_texto_a_real(texto, &valor, &correcto);

    (void)snprintf(nombre, sizeof(nombre),
                   "convertir_texto_a_real, %s: aceptado", caso);
    verificar_verdadero(nombre, correcto, fallos);

    (void)snprintf(nombre, sizeof(nombre),
                   "convertir_texto_a_real, %s: valor", caso);
    verificar_cercano(nombre, valor, esperado, 0.0, fallos);
}

/* ----------------------------------------------------------------------------
 * probar_conversion_infinito
 * -------------------------------------------------------------------------- */
static void probar_conversion_infinito(int *fallos) {
    double valor;
    bool correcto;

    convertir_texto_a_real("Inf", &valor, &correcto);

    verificar_verdadero("convertir_texto_a_real, \"Inf\": aceptado", correcto,
                        fallos);
    verificar_verdadero(
        "convertir_texto_a_real, \"Inf\": valor infinito positivo",
        !isfinite(valor) && valor > 0.0, fallos);
}

/* ----------------------------------------------------------------------------
 * probar_conversion_rechazada (diagrama 07)
 * -------------------------------------------------------------------------- */
static void probar_conversion_rechazada(const char *caso, const char *texto,
                                        int *fallos) {
    double valor;
    bool correcto;
    char nombre[128];

    convertir_texto_a_real(texto, &valor, &correcto);

    (void)snprintf(nombre, sizeof(nombre),
                   "convertir_texto_a_real, %s: rechazado", caso);
    verificar_verdadero(nombre, !correcto, fallos);

    (void)snprintf(nombre, sizeof(nombre),
                   "convertir_texto_a_real, %s: valor 0", caso);
    verificar_cercano(nombre, valor, 0.0, 0.0, fallos);
}

int main(void) {
    const char *motivo_signos =
        "Persona y altura deben ser positivas; equipo no negativo";
    const char *motivo_finitos = "Los valores deben ser finitos";
    const char *motivo_suma = "La suma de masas no es finita";
    const double infinito = (double)INFINITY;
    const double menos_infinito = -(double)INFINITY;
    const double no_numero = (double)NAN;
    int fallos;

    fallos = 0;

    /* Signos (seccion 2). */
    probar_rechazo("masa de la persona 0", 0.0, EQUIPO_CASO, ALTURA_CASO,
                   motivo_signos, &fallos);
    probar_rechazo("masa de la persona -1", -1.0, EQUIPO_CASO, ALTURA_CASO,
                   motivo_signos, &fallos);
    probar_rechazo("altura 0", PERSONA_CASO, EQUIPO_CASO, 0.0, motivo_signos,
                   &fallos);
    probar_rechazo("altura -1", PERSONA_CASO, EQUIPO_CASO, -1.0, motivo_signos,
                   &fallos);
    probar_rechazo("masa del equipo -1", PERSONA_CASO, -1.0, ALTURA_CASO,
                   motivo_signos, &fallos);

    /* Finitud (seccion 2). */
    probar_rechazo("masa de la persona Inf", infinito, EQUIPO_CASO, ALTURA_CASO,
                   motivo_finitos, &fallos);
    probar_rechazo("masa del equipo -Inf", PERSONA_CASO, menos_infinito,
                   ALTURA_CASO, motivo_finitos, &fallos);
    probar_rechazo("altura Inf", PERSONA_CASO, EQUIPO_CASO, infinito,
                   motivo_finitos, &fallos);
    probar_rechazo("masa de la persona NaN", no_numero, EQUIPO_CASO,
                   ALTURA_CASO, motivo_finitos, &fallos);
    probar_rechazo("masa del equipo NaN", PERSONA_CASO, no_numero, ALTURA_CASO,
                   motivo_finitos, &fallos);
    probar_rechazo("altura NaN", PERSONA_CASO, EQUIPO_CASO, no_numero,
                   motivo_finitos, &fallos);
    probar_rechazo("masas 1e308 + 1e308", MASA_ENORME, MASA_ENORME, ALTURA_CASO,
                   motivo_suma, &fallos);

    /* Datos validos. */
    probar_aceptacion("masa del equipo 0", PERSONA_CASO, 0.0, ALTURA_CASO,
                      PERSONA_CASO, &fallos);
    probar_aceptacion("caso de estudio", PERSONA_CASO, EQUIPO_CASO, ALTURA_CASO,
                      PERSONA_CASO + EQUIPO_CASO, &fallos);

    /* Conversion de texto: textos que son un unico numero. */
    probar_conversion_aceptada("\"80\"", "80", 80.0, &fallos);
    probar_conversion_aceptada("\"  80  \"", "  80  ", 80.0, &fallos);
    probar_conversion_aceptada("80 entre tabuladores", "\t80\t", 80.0, &fallos);
    probar_conversion_aceptada("\"1.5e3\"", "1.5e3", 1500.0, &fallos);
    probar_conversion_aceptada("\"1d3\"", "1d3", 1000.0, &fallos);
    probar_conversion_aceptada("\".5\"", ".5", 0.5, &fallos);
    probar_conversion_aceptada("\"+80\"", "+80", 80.0, &fallos);
    probar_conversion_aceptada("\"1e-5\"", "1e-5", 1.0e-5, &fallos);
    probar_conversion_infinito(&fallos);

    /* Conversion de texto: textos que no son un unico numero. */
    probar_conversion_rechazada("\"abc\"", "abc", &fallos);
    probar_conversion_rechazada("\"\"", "", &fallos);
    probar_conversion_rechazada("\"80 abc\"", "80 abc", &fallos);
    probar_conversion_rechazada("\"80,5\"", "80,5", &fallos);
    probar_conversion_rechazada("\"3*5\"", "3*5", &fallos);
    probar_conversion_rechazada("\"80+5\"", "80+5", &fallos);
    probar_conversion_rechazada("\"1e\"", "1e", &fallos);
    probar_conversion_rechazada("\"--5\"", "--5", &fallos);

    return (fallos > 0) ? 1 : 0;
}

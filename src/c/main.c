/* ============================================================================
 * Archivo : main.c
 * Proyecto: Simulacion de caida amortiguada (implementacion en C11)
 *
 * Proposito:
 *   Programa principal. Coordina el flujo completo: establece la
 *   configuracion numerica y la velocidad objetivo, lee y valida los datos,
 *   busca la constante de resistencia beta y muestra los resultados o la
 *   causa del error. No calcula ni valida nada por si mismo.
 *
 * Relacion con el diseno (docs/disenno-algoritmo.md):
 *   - Seccion 5: main no recibe entradas y se encarga de la coordinacion.
 *   - Seccion 6 "Flujo principal".
 *   - Diagrama docs/diagramas/01-main.svg: tres selecciones anidadas
 *     (lectura correcta, datos validos, busqueda exitosa) y una unica salida
 *     comun al final.
 *   - Seccion 11: los datos viajan por argumentos y resultados; no hay
 *     variables globales modificables.
 *
 * Uso:
 *   El programa pide, en este orden, la masa de la persona (kg), la masa del
 *   equipo (kg) y la altura inicial (m), una por linea.
 * ========================================================================== */

#include <stdbool.h>

#include "busqueda.h"
#include "constantes.h"
#include "entrada_salida.h"
#include "tipos.h"
#include "validacion.h"

int main(void) {
    configuracion_numerica configuracion = configuracion_por_defecto();
    double objetivo = VELOCIDAD_OBJETIVO;
    double masa_persona = 0.0;
    double masa_equipo = 0.0;
    double altura = 0.0;
    double masa_total = 0.0;
    bool lectura_correcta = false;
    bool valido = false;
    char motivo[LARGO_MOTIVO] = "";
    resultado_busqueda resultado_beta;

    leer_datos(&masa_persona, &masa_equipo, &altura, &lectura_correcta);

    if (lectura_correcta) {
        validar_datos(masa_persona, masa_equipo, altura,
                      &valido, motivo, &masa_total);

        if (valido) {
            resultado_beta = buscar_beta(masa_total, altura, objetivo,
                                         configuracion);

            if (resultado_beta.exito) {
                mostrar_resultados(resultado_beta.beta, resultado_beta.caida);
            } else {
                mostrar_error(resultado_beta.motivo);
            }
        } else {
            mostrar_error(motivo);
        }
    } else {
        mostrar_error("Lectura incorrecta; se requieren valores numericos");
    }

    /* Unica salida comun a todas las ramas. */
    return 0;
}

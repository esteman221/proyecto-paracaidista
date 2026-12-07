/* ============================================================================
 * Archivo : prueba_constantes.c
 * Proyecto: Simulacion de caida amortiguada (pruebas de la implementacion en
 *           C11)
 *
 * Proposito:
 *   Comprobar que las constantes y los valores por defecto del codigo
 *   coinciden con los datos del enunciado y del diseno, escritos aqui como
 *   literales.
 *
 * Relacion con el diseno:
 *   - docs/modelo-matematico.md seccion 3: g = 9.81 m/s^2.
 *   - docs/modelo-matematico.md seccion 7: objetivo = 8 / 3.6 = 20 / 9 m/s.
 *   - docs/disenno-algoritmo.md secciones 10.4 y 10.6: tiempo_referencia = 1 s.
 *   - docs/disenno-algoritmo.md secciones 9.2 y 10.2: parametros numericos
 *     propuestos.
 * ========================================================================== */

#include "aserciones.h"
#include "constantes.h"
#include "solucion_analitica.h"
#include "tipos.h"

int main(void) {
    configuracion_numerica configuracion;
    int fallos;

    fallos = 0;
    configuracion = configuracion_por_defecto();

    /* Datos del enunciado y del modelo. */
    verificar_cercano("constantes: gravedad = 9.81 m/s^2", GRAVEDAD, 9.81, 0.0,
                      &fallos);
    verificar_cercano("constantes: factor_kmh = 3.6", FACTOR_KMH, 3.6, 0.0,
                      &fallos);
    verificar_cercano("constantes: velocidad_objetivo_kmh = 8 km/h",
                      VELOCIDAD_OBJETIVO_KMH, 8.0, 0.0, &fallos);
    verificar_cercano("constantes: velocidad_objetivo = 8 / 3.6 m/s",
                      VELOCIDAD_OBJETIVO, 8.0 / 3.6, 0.0, &fallos);
    verificar_cercano("constantes: velocidad_objetivo = 20 / 9 m/s",
                      VELOCIDAD_OBJETIVO, 20.0 / 9.0,
                      2.0 * espaciado(20.0 / 9.0), &fallos);
    verificar_cercano("constantes: tiempo_referencia = 1 s", TIEMPO_REFERENCIA,
                      1.0, 0.0, &fallos);

    /* Parametros numericos propuestos en la seccion 9.2. */
    verificar_cercano("configuracion: paso_maximo = 0.02 s",
                      configuracion.paso_maximo, 0.02, 0.0, &fallos);
    verificar_cercano("configuracion: factor_paso = 0.2",
                      configuracion.factor_paso, 0.2, 0.0, &fallos);
    verificar_cercano("configuracion: tolerancia_tiempo = 1e-8 s",
                      configuracion.tolerancia_tiempo, 1.0e-8, 0.0, &fallos);
    verificar_entero("configuracion: max_pasos = 10000000",
                     configuracion.max_pasos, 10000000, &fallos);
    verificar_entero("configuracion: max_refinamientos = 80",
                     configuracion.max_refinamientos, 80, &fallos);

    /* Parametros propuestos en la seccion 10.2. */
    verificar_cercano("configuracion: tolerancia_velocidad = 1e-6 m/s",
                      configuracion.tolerancia_velocidad, 1.0e-6, 0.0, &fallos);
    verificar_entero("configuracion: max_expansiones = 60",
                     configuracion.max_expansiones, 60, &fallos);
    verificar_entero("configuracion: max_busqueda = 80",
                     configuracion.max_busqueda, 80, &fallos);

    return (fallos > 0) ? 1 : 0;
}

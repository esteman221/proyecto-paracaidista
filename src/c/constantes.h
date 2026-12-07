/* ============================================================================
 * Archivo : constantes.h
 * Proyecto: Simulacion de caida amortiguada (implementacion en C11)
 *
 * Proposito:
 *   Reunir en un solo lugar las constantes compartidas por todo el programa:
 *   la gravedad del modelo, el tiempo de referencia de la busqueda de beta,
 *   la conversion entre m/s y km/h, la velocidad objetivo del problema y el
 *   largo de los mensajes de causa.
 *
 * Relacion con el diseno (docs/disenno-algoritmo.md):
 *   - Seccion 4 "Parametros fisicos": gravedad de 9.81 m/s^2 y velocidad
 *     objetivo de 8 / 3.6 m/s.
 *   - Seccion 5: "La gravedad sera una constante comun del modelo".
 *   - Secciones 10.4 y 10.6: tiempo_referencia es una constante de 1 segundo.
 *   - Seccion 11: se evitan variables globales modificables; por eso este
 *     encabezado solo define constantes simbolicas.
 *   Las unidades siguen docs/modelo-matematico.md (seccion 3).
 * ========================================================================== */

#ifndef CONSTANTES_H
#define CONSTANTES_H

/* Aceleracion de la gravedad, en m/s^2 (simbolo g del modelo matematico). */
#define GRAVEDAD 9.81

/* Tiempo de referencia, en s. Al dividir la masa entre este valor se obtiene
 * el primer limite superior de beta, en kg/s (seccion 10.4). */
#define TIEMPO_REFERENCIA 1.0

/* Factor de conversion de velocidad: 1 m/s = 3.6 km/h. */
#define FACTOR_KMH 3.6

/* Velocidad de aterrizaje deseada, en km/h (dato del problema). */
#define VELOCIDAD_OBJETIVO_KMH 8.0

/* Velocidad objetivo en m/s: el dato 8 / 3.6 m/s de las secciones 4 y 10.2
 * del diseno y del diagrama 01-main.svg. */
#define VELOCIDAD_OBJETIVO (VELOCIDAD_OBJETIVO_KMH / FACTOR_KMH)

/* Largo fijo de los arreglos para mensajes "motivo" (ASCII sin tildes).
 * Todos los mensajes del pseudocodigo miden menos de 80 caracteres y caben
 * con su terminador nulo sin recortarse. */
#define LARGO_MOTIVO 80

#endif /* CONSTANTES_H */

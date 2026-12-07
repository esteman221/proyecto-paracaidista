{ =============================================================================
  Archivo : constantes.pas
  Proyecto: Simulacion de caida amortiguada (implementacion en Free Pascal)

  Proposito:
    Reunir en un solo lugar las constantes compartidas por todo el programa:
    la gravedad del modelo, el tiempo de referencia de la busqueda de beta,
    la conversion entre m/s y km/h y la velocidad objetivo del problema.

  Relacion con el diseno (docs/disenno-algoritmo.md):
    - Seccion 4 "Parametros fisicos": gravedad de 9.81 m/s^2 y velocidad
      objetivo de 8 / 3.6 m/s.
    - Seccion 5: "La gravedad sera una constante comun del modelo".
    - Secciones 10.4 y 10.6: tiempo_referencia es una constante de 1 segundo.
    - Seccion 11: se evitan variables globales modificables; esta unidad solo
      declara constantes inmutables (con J- / WRITEABLECONST OFF).
    Las unidades siguen docs/modelo-matematico.md (seccion 3).

  Notas de implementacion:
    Se usa el modo objfpc con cadenas largas (H+) y constantes no escribibles
    (J-) unicamente para disponer de AnsiString, enteros de 64 bits (Int64) y
    parametros out/const, garantizando que ninguna constante tipada pueda
    modificarse en ejecucion. No se utiliza programacion orientada a objetos
    en ninguna parte del proyecto.
    Toda la aritmetica real usa Double (IEEE 754 de 64 bits), suficiente para
    que las tolerancias del diseno (1e-8 s en el impacto y 1e-6 m/s en la
    velocidad) queden muy por encima del error de redondeo.
  ============================================================================= }
unit constantes;

{$mode objfpc}{$H+}{$J-}

interface

const
  { Aceleracion de la gravedad, en m/s^2 (simbolo g del modelo matematico). }
  gravedad: Double = 9.81;

  { Tiempo de referencia, en s. Al dividir la masa entre este valor se
    obtiene el primer limite superior de beta, en kg/s (seccion 10.4). }
  tiempo_referencia: Double = 1.0;

  { Factor de conversion de velocidad: 1 m/s = 3.6 km/h. }
  factor_kmh: Double = 3.6;

  { Velocidad de aterrizaje deseada, en km/h (dato del problema). }
  velocidad_objetivo_kmh: Double = 8.0;

  { Velocidad objetivo en m/s: el dato 8 / 3.6 m/s de las secciones 4 y 10.2
    del diseno y del diagrama 01-main.svg. Se calcula una sola vez aqui para
    que main, las pruebas y el demo de latencia usen exactamente el mismo
    valor. }
  velocidad_objetivo: Double = 8.0 / 3.6;

implementation

end.

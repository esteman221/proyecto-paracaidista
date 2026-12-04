# Pregunta de investigación

## Enunciado

Mediante el uso de los programas, de manera experimental, encontrar
el valor de proporción de la resistencia del paracaídas (beta) tal que,
desde una altura de 1500 m, una persona de 80 kg con un equipamiento
de 50 kg llegue al suelo a una velocidad de aproximadamente 8 km/h.

El valor deberá ser encontrado por el algoritmo.

## Organización

- `demos/c/`: programa de demostración en C.
- `demos/pascal/`: programa de demostración en Pascal.
- `demos/fortran/`: programa de demostración en Fortran.
- `resultados/`: salidas y mediciones de las ejecuciones.
- `RESPUESTA.md`: respuesta a la pregunta y comparación entre lenguajes.

## Datos del caso

| Dato | Valor |
|---|---:|
| Masa del paracaidista | 80 kg |
| Masa del equipo | 50 kg |
| Altura del salto | 1500 m |
| Velocidad objetivo | 8 km/h |

## Medición

Para cada lenguaje se registrará:

- Beta encontrado, en kg/s.
- Tiempo y velocidad de llegada al suelo.
- Latencia de la búsqueda de beta, en milisegundos.

# Latencia de la búsqueda de beta en C

Archivo generado para el demo de investigación en C (`investigacion/demos/c/medir.sh`):

```bash
bash investigacion/demos/c/medir.sh 100
```

## Entorno

| Dato | Valor |
|---|---|
| Fecha | 2026-12-06 18:46:44 -06:00 |
| Sistema operativo | Windows (x86_64) |
| Compilador | gcc.exe (MinGW-W64 x86_64-ucrt-posix-seh, built by Brecht Sanders, r3) 16.2.0 |
| Comprobación de advertencias | `-std=c11 -Wall -Wextra -Wpedantic -Wshadow -Wconversion -Wfloat-equal -Wstrict-prototypes -Wmissing-prototypes`: ninguna |
| Versiones medidas | `-std=c11 -O0` y `-std=c11 -O2` |
| Caso | 80 kg, 50 kg, 1500 m |
| Repeticiones | 100 por versión, más 1 llamada de calentamiento sin medir |
| Orden | primero `-O0` y después `-O2`, una tras otra |
| Reloj | `QueryPerformanceCounter` (64 bits): 10000000 cuentas/s (resolución 1.000000E-04 ms) |

## Resultados numéricos

| Dato | -O0 | -O2 |
|---|---:|---:|
| Éxito | si | si |
| Beta (kg/s) | 573.885154724 | 573.885154724 |
| Tiempo de llegada (s) | 675.226708140 | 675.226708140 |
| Distancia recorrida (m) | 1499.999999991 | 1499.999999991 |
| Velocidad de llegada (m/s) | 2.222221623093 | 2.222221623093 |
| Velocidad de llegada (km/h) | 7.999997843 | 7.999997843 |
| Diferencia con el objetivo (m/s) | -5.991292E-07 | -5.991292E-07 |
| Simulaciones por búsqueda | 25 | 25 |
| Pasos RK4 por búsqueda | 837049 | 837049 |
| Repeticiones con otro resultado | 0 | 0 |

Resultados idénticos con -O0 y -O2: si.

## Latencia de buscar_beta (ms)

| Versión | Promedio | Mínimo | Mediana | Máximo | Desviación |
|---|---:|---:|---:|---:|---:|
| `-std=c11 -O0` | 43.502700 | 42.515700 | 43.090800 | 49.560900 | 1.146722 |
| `-std=c11 -O2` | 12.212777 | 12.048300 | 12.128250 | 13.442300 | 0.226762 |

Relación -O0 / -O2: 3.56 con el promedio y 3.55 con la mediana.

Se mide solo la llamada a `buscar_beta`; la desviación es la muestral
(n − 1). Los tiempos de cada repetición están en `c-latencia.csv` y las
salidas completas del demo en `c-salida-O0.txt` y `c-salida-O2.txt`.

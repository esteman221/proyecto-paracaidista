# Latencia de la búsqueda de beta en Fortran

Archivo generado por `investigacion/demos/fortran/medir.sh`; no se edita
a mano. Para repetir la medición:

```bash
bash investigacion/demos/fortran/medir.sh 100
```

## Entorno

| Dato | Valor |
|---|---|
| Fecha | 2026-11-30 15:42:35 -0600 |
| Sistema operativo | Microsoft Windows 11 家庭中文版, versión 10.0.22631 |
| uname (sin el nombre del equipo) | MINGW64_NT-10.0-22631 3.6.9-b4195d69.x86_64 2026-06-06 17:49 UTC x86_64 Msys |
| Procesador | 12th Gen Intel(R) Core(TM) i5-12450H |
| Núcleos / hilos | 8 / 12 |
| Frecuencia informada | 2000 MHz (MaxClockSpeed de Win32_Processor) |
| Memoria | 31.7 GiB |
| Plan de energía | Equilibrado |
| Carga del procesador antes de medir | 2 % (LoadPercentage de Win32_Processor) |
| Compilador | GNU Fortran (MinGW-W64 x86_64-ucrt-posix-seh, built by Brecht Sanders, r3) 16.2.0 |
| Comprobación de advertencias | `-std=f2008 -Wall -Wextra -pedantic -fcheck=all`: ninguna |
| Versiones medidas | `-std=f2008 -O0` y `-std=f2008 -O2` (sin `-fcheck`) |
| Caso | 80 kg, 50 kg, 1500 m |
| Repeticiones | 100 por versión, más 1 llamada de calentamiento sin medir |
| Orden | primero `-O0` y después `-O2`, una tras otra |
| Reloj | `system_clock` con enteros de 64 bits: 10000000 cuentas/s (resolución 1.000000E-004 ms) |

## Resultados numéricos

| Dato | -O0 | -O2 |
|---|---:|---:|
| Éxito | si | si |
| Beta (kg/s) | 573.885154724 | 573.885154724 |
| Tiempo de llegada (s) | 675.226708140 | 675.226708140 |
| Distancia recorrida (m) | 1499.999999991 | 1499.999999991 |
| Velocidad de llegada (m/s) | 2.222221623093 | 2.222221623093 |
| Velocidad de llegada (km/h) | 7.999997843 | 7.999997843 |
| Diferencia con el objetivo (m/s) | -5.991292E-007 | -5.991292E-007 |
| Simulaciones por búsqueda | 25 | 25 |
| Pasos RK4 por búsqueda | 837049 | 837049 |
| Repeticiones con otro resultado | 0 | 0 |

Resultados idénticos con -O0 y -O2: si.

## Latencia de buscar_beta (ms)

| Versión | Promedio | Mínimo | Mediana | Máximo | Desviación |
|---|---:|---:|---:|---:|---:|
| `-std=f2008 -O0` | 29.869520 | 25.013600 | 29.554850 | 49.794700 | 2.871043 |
| `-std=f2008 -O2` | 19.139498 | 14.279400 | 18.435150 | 36.054300 | 3.282665 |

Relación -O0 / -O2: 1.56 con el promedio y 1.60 con la mediana.

Se mide solo la llamada a `buscar_beta`; la desviación es la muestral
(n − 1). Los tiempos de cada repetición están en `fortran-latencia.csv`
y las salidas completas del demo en `fortran-salida-O0.txt` y
`fortran-salida-O2.txt`.

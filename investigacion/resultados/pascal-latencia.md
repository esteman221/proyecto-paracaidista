# Latencia de la búsqueda de beta en Pascal

Archivo generado por `investigacion/demos/pascal/medir.sh`; no se edita
a mano. Para repetir la medición:

```bash
bash investigacion/demos/pascal/medir.sh 100
```

## Entorno

| Dato | Valor |
|---|---|
| Fecha | 2026-12-05 22:06:04 -0600 |
| Sistema operativo | Microsoft Windows 10 Pro, versión 10.0.19045 |
| uname (sin el nombre del equipo) | MINGW64_NT-10.0-19045 3.6.5-22c95533.x86_64 2025-10-10 12:02 UTC x86_64 Msys |
| Procesador | AMD Ryzen 5 5600G with Radeon Graphics |
| Núcleos / hilos | 6 / 12 |
| Frecuencia informada | 3901 MHz (MaxClockSpeed de Win32_Processor) |
| Memoria | 15.8 GiB |
| Plan de energía | Equilibrado |
| Carga del procesador antes de medir | 51 % (LoadPercentage de Win32_Processor) |
| Compilador | Free Pascal 3.2.2 |
| Comprobación de advertencias | `-Px86_64 -vewn -Sew -Cr -Co -Ci -Ct`: ninguna |
| Versiones medidas | `-Px86_64 -O-` y `-Px86_64 -O2` (sin comprobaciones en ejecución) |
| Caso | 80 kg, 50 kg, 1500 m |
| Repeticiones | 100 por versión, más 1 llamada de calentamiento sin medir |
| Orden | primero `-O-` y después `-O2`, una tras otra |
| Reloj | alta resolución (64 bits): 10000000 cuentas/s (resolución 1.000000E-004 ms) |

## Resultados numéricos

| Dato | -O- | -O2 |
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

Resultados idénticos con -O- y -O2: si.

## Latencia de buscar_beta (ms)

| Versión | Promedio | Mínimo | Mediana | Máximo | Desviación |
|---|---:|---:|---:|---:|---:|
| `-Px86_64 -O-` | 37.391044 | 34.272300 | 36.399200 | 45.445900 | 2.844964 |
| `-Px86_64 -O2` | 20.129085 | 18.869900 | 19.465600 | 24.576000 | 1.379282 |

Relación -O- / -O2: 1.86 con el promedio y 1.87 con la mediana.

Se mide solo la llamada a `buscar_beta`; la desviación es la muestral
(n − 1). Los tiempos de cada repetición están en `pascal-latencia.csv`
y las salidas completas del demo en `pascal-salida-O0.txt` y
`pascal-salida-O2.txt`.

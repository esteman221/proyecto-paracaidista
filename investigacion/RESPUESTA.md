# Respuesta a la pregunta de investigación

> Pendiente: comparación final entre los tres lenguajes en un mismo equipo.

## 1. Valor de beta encontrado

| Dato | Valor |
|---|---:|
| Beta | 573.885155 kg/s |
| Tiempo de llegada | 675.226708 s |
| Velocidad de llegada | 2.222222 m/s (7.999998 km/h) |

Valores obtenidos con la versión en Fortran (`demos/fortran/`, detalle en
`resultados/fortran-latencia.md`).

## 2. Verificación con la solución analítica

| Dato | Numérico | Analítico | Diferencia |
|---|---:|---:|---:|
| Beta (kg/s) | 573.8851547241211 | 573.885 | 1.55e-4 |
| Tiempo de llegada (s) | 675.226708140049 | 675.226708144894 | -4.85e-9 |
| Velocidad de llegada (m/s) | 2.2222216230929734 | 2.2222216230929759 | -2.5e-15 |

Diferencia = numérico − analítico. Los valores numéricos son los de
Fortran; el β numérico es exactamente 573.88515472412109375 kg/s, su
valor binario en doble precisión. Los analíticos salen de §9 de
`docs/modelo-matematico.md`, con g = 9.81 m/s², evaluados en precisión
extendida (aritmética decimal de 60 dígitos) a partir de los valores
binarios exactos de los resultados:

- **Beta:** con el beta encontrado, βT/m ≈ 2981 y e^(−βT/m) es 0 en
  doble precisión, así que la velocidad de llegada es la velocidad
  límite, v(T) = m g / β. El β exacto del modelo es entonces
  m g / v_obj = 130 · 9.81 / (8 / 3.6) = 573.885 kg/s.
- **Tiempo:** de x(T) = H, con la exponencial nula, queda
  T = H / v_lím + m / β, con v_lím = m g / β. Se calcula con el β
  numérico para comparar la simulación con la solución exacta del mismo
  β; con el β exacto, T cambiaría 1.82e-4 s por la diferencia de β, que
  se debe a la tolerancia de la búsqueda y no a la simulación.
- **Velocidad:** v(T) = (m g / β) (1 − e^(−βT/m)) = m g / β, con el
  mismo β numérico y ese T.

Causa de cada diferencia:

- **Beta:** la búsqueda se detiene en cuanto |v − v_obj| ≤ 1e-6 m/s.
  Como v = m g / β, un error Δv equivale a Δβ = β Δv / v, así que la
  tolerancia permite |Δβ| ≤ β · 1e-6 / v ≈ 2.58e-4 kg/s. La velocidad
  quedó 5.99e-7 m/s por debajo del objetivo, que corresponde a los
  1.55e-4 kg/s de la tabla.
- **Tiempo:** la localización del impacto termina con un intervalo de
  1e-8 s y devuelve su punto medio, a lo sumo a 5e-9 s del cruce; aquí
  aporta -4.18e-9 s. El resto es redondeo en los 33 761 pasos completos
  de 0.02 s: -0.32e-9 s de la suma de t y -0.35e-9 s de la suma de x.
  El error de truncamiento de RK4 no aporta. Como la EDO es lineal, cada
  paso multiplica la distancia de v a m g / β por el factor de
  amplificación de RK4, R(q) = 1 − q + q²/2 − q³/6 + q⁴/24, con
  q = h β / m. Tras n pasos, el error de v es
  −(m g / β) (R(q)^n − e^(−βt/m)), que a primer orden vale
  −g t e^(−βt/m) q⁴/120, y el de x es el de v con el signo contrario,
  dividido entre β/m. Ambos llevan el factor e^(−βt/m), así que en T
  son 0.
- **Velocidad:** no es redondeo acumulado, sino estancamiento. Cada paso
  acerca v a m g / β en 1 − R(q) ≈ 0.085 veces la distancia que falta
  (q ≈ 0.088). Después del paso 388 (t = 7.76 s), el último que cambia
  v, esa corrección es menor que media separación entre reales cerca de
  2.22 (2.2e-16), se pierde al redondear y v queda 2.5e-15 m/s por
  debajo de m g / β: unas 5.6 separaciones de 4.4e-16.

## 3. Comparación entre lenguajes

### Resultados numéricos

| Lenguaje | Beta (kg/s) | Tiempo (s) | Velocidad (km/h) |
|---|---:|---:|---:|
| C | 573.885155 | 675.226708 | 7.999998 |
| Pascal | 573.885155 | 675.226708 | 7.999998 |
| Fortran | 573.885155 | 675.226708 | 7.999998 |

### Latencia

| Lenguaje | Compilador y opciones | Latencia promedio (ms) | Latencia mínima (ms) |
|---|---|---:|---:|
| C | gcc 16.2.0, `-std=c11 -O0` | 43.50 | 42.52 |
| C | gcc 16.2.0, `-std=c11 -O2` | 12.21 | 12.05 |
| Pascal | Free Pascal 3.2.2, `-Px86_64 -O-` | 37.39 | 34.27 |
| Pascal | Free Pascal 3.2.2, `-Px86_64 -O2` | 20.13 | 18.87 |
| Fortran | gfortran 16.2.0, `-std=f2008 -O0` | 29.87 | 25.01 |
| Fortran | gfortran 16.2.0, `-std=f2008 -O2` | 19.14 | 14.28 |

Entornos de medición:

- **Fortran:** Microsoft Windows 11 家庭中文版 (Home China), versión
  10.0.22631; procesador 12th Gen Intel Core i5-12450H (8 núcleos,
  12 hilos); 31.7 GiB de memoria; plan de energía Equilibrado; GNU
  Fortran 16.2.0 de WinLibs (MinGW-W64 x86_64-ucrt-posix-seh). 100
  repeticiones por versión después de una llamada de calentamiento,
  medidas con `system_clock` de 64 bits (resolución 0.0001 ms); detalle
  en `resultados/fortran-latencia.md`. Además, quien midió comprobó con
  `Win32_Battery` que el equipo estaba conectado a la corriente; el
  script no registra ese dato.
- **Pascal:** Microsoft Windows 10 Pro, versión 10.0.19045; procesador
  AMD Ryzen 5 5600G with Radeon Graphics (6 núcleos, 12 hilos); 15.8 GiB
  de memoria; plan de energía Equilibrado; Free Pascal 3.2.2 (`-Px86_64`,
  Win64 x86-64). 100 repeticiones por versión después de una llamada de
  calentamiento, medidas con `QueryPerformanceCounter` de 64 bits
  (resolución 0.0001 ms); detalle en `resultados/pascal-latencia.md`.
  Al haberse medido en equipos distintos, las latencias de Pascal y
  Fortran no son directamente comparables entre sí hasta ejecutarse en
  el mismo hardware.

## 4. Análisis

- **Beta y verificación:** β = 573.885155 kg/s con 25 simulaciones
  (837 049 pasos RK4); las diferencias con la solución exacta (§2)
  quedan dentro de la tolerancia de velocidad, la del impacto y el
  redondeo.
- **Latencia:** una búsqueda tarda en promedio 19.14 ms con `-O2` y
  29.87 ms con `-O0`: `-O2` es 1.56 veces más rápida con el promedio y
  1.60 con la mediana (18.44 ms frente a 29.55 ms). Dividido entre los
  837 049 pasos RK4, son unos 22.9 ns por paso con `-O2` y 35.7 ns con
  `-O0`.
- **Efecto de `-O2`:** `-O2` solo cambia la latencia. Beta, tiempo,
  distancia, velocidad y contadores son idénticos en todas las cifras
  impresas con `-O0` y `-O2`, y bit a bit en las 100 repeticiones de
  cada versión.
- **Dispersión:** la desviación es de 2.87 ms (9.6 % del promedio) con
  `-O0` y de 3.28 ms (17.2 %) con `-O2`. Solo 1 repetición con `-O0` y
  3 con `-O2` superan 1.5 veces la mediana, con máximos de 49.79 y
  36.05 ms. Como cada repetición hace exactamente el mismo cálculo, la
  variación viene del entorno; por eso el mínimo y la mediana son las
  referencias más estables. Quien midió observó que había otros
  programas abiertos durante la medición.
- **C (resultados en `resultados/c-latencia.md`):** obtiene exactamente
  los mismos resultados numéricos que Fortran (`beta = 573.885154724 kg/s`,
  25 simulaciones, 837 049 pasos RK4, idénticos entre `-O0` y `-O2`).
  En latencia, compilado con `gcc 16.2.0` en Windows (100 repeticiones,
  reloj `QueryPerformanceCounter` de 0.0001 ms), promedia **43.50 ms**
  con `-O0` (mediana 43.09 ms, mínimo 42.52 ms) y **12.21 ms** con
  `-O2` (mediana 12.13 ms, mínimo 12.05 ms), una aceleración de **3.56x**
  (unos 14.6 ns por paso RK4 con `-O2`). (Las mediciones de C y Fortran
  se hicieron en sesiones y equipos distintos, por lo que los tiempos
  absolutos no son directamente comparables entre sí sin correr ambos en
  la misma máquina).

- **Pascal:** obtiene exactamente los mismos resultados numéricos que
  Fortran en todas las cifras impresas (`beta = 573.885154724 kg/s`,
  `t = 675.226708140 s`, `v = 2.222221623093 m/s`, 25 simulaciones y
  837 049 pasos RK4), tanto con `-O-` como con `-O2` y en las 100
  repeticiones. En su entorno, `-O2` promedia 20.13 ms (mediana 19.47 ms,
  mínimo 18.87 ms, desviación 1.38 ms) frente a 37.39 ms con `-O-`
  (mediana 36.40 ms, mínimo 34.27 ms, desviación 2.84 ms): `-O2` es
  1.86 veces más rápida en promedio (unos 24.0 ns por paso RK4 con
  `-O2` y 44.7 ns con `-O-`).

## 5. Conclusión

Con la versión en Fortran, el algoritmo encontró β ≈ 573.885 kg/s:
con ese valor, la persona de 80 kg con 50 kg de equipo llega al suelo
desde 1500 m en 675.23 s, a 7.999998 km/h. El resultado coincide con
el valor analítico m g / v_obj = 573.885 kg/s dentro de lo que permite
la tolerancia de 1e-6 m/s. En el entorno descrito, cada búsqueda tarda
en promedio 19.14 ms compilada con `-O2` y 29.87 ms con `-O0`.

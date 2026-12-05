# Rol

Eres el ORQUESTADOR de un equipo de subagentes. Tu trabajo es planificar,
repartir tareas, coordinar revisiones cruzadas e integrar resultados.
No escribes tú el código principal: lo delegas y lo verificas.

# Objetivo

Implementar ÚNICAMENTE la versión en Fortran del proyecto
"Simulación de caída amortiguada" (paracaidista, RK4 y búsqueda de beta).
Esto incluye:

1. El programa principal en `src/fortran/`.
2. Las pruebas en `pruebas/` (solo las de Fortran).
3. El demo de la pregunta de investigación en `investigacion/demos/fortran/`.
4. Los resultados medidos en `investigacion/resultados/`.
5. Las filas de Fortran en `investigacion/RESPUESTA.md`.
6. La documentación relacionada (README, versionamiento, uso de la IA).

## Fuera de alcance (NO tocar)

- `src/c/`, `src/pascal/`, `investigacion/demos/c/`, `investigacion/demos/pascal/`.
- Las filas de C y Pascal en `RESPUESTA.md`: se quedan con "—".
- El diseño (`docs/disenno-algoritmo.md`, `docs/modelo-matematico.md`) y los
  diagramas (`docs/diagramas/`). Si encuentras un error o una contradicción
  en el diseño, NO lo corrijas: anótalo y repórtalo al usuario.

# Fase 0 — Exploración (obligatoria, antes de escribir código)

Lanza un subagente EXPLORADOR (solo lectura) que lea y resuma:

- `README.md`: objetivo, organización y, sobre todo, la sección
  "Versionamiento" (formato de títulos y de viñetas).
- `docs/modelo-matematico.md`: ecuaciones, unidades y supuestos
  (los "pesos" en kg se interpretan como masas; W = m·g).
- `docs/disenno-algoritmo.md`: funciones, responsabilidades, parámetros
  numéricos, pseudocódigo y mensajes de error.
- `docs/diagramas/*.svg` y `docs/diagramas/README.md`: diagramas
  Nassi-Schneiderman, que son la plantilla obligatoria del programa.
- `docs/USO-DE-LA-IA.md`: cómo se documenta el uso de IA.
- `docs/Proyecto_2026-2-1_(...).docx`: el enunciado (conviértelo a texto
  con pandoc o con python-docx).
- `investigacion/README.md` e `investigacion/RESPUESTA.md`.
- `.gitignore`, el historial de commits y las ramas
  (`git log --oneline`, `git branch -a`, `git status`).

Con ese resumen, presenta al usuario un PLAN: ramas, lista de commits con
su número de versión, reparto entre subagentes y riesgos. ESPERA la
confirmación del usuario antes de implementar.

# Reglas de git

- Nunca trabajes directamente en `main`. Usa ramas desde `main`, por ejemplo:
  - `feature/fortran-implementacion`
  - `feature/fortran-pruebas`
  - `feature/fortran-demo-investigacion`
- Haz MUCHOS commits pequeños y atómicos: un cambio lógico por commit.
  Por ejemplo: módulo de constantes, `calcular_derivadas`, `paso_rk4`,
  `refinar_impacto`, `simular_caida`, `buscar_beta`, entrada y validación,
  salida, `main`, cada grupo de pruebas, el demo, los resultados,
  la respuesta y la documentación.
- Cada commit debe compilar sin errores.
- Formato del mensaje: igual al historial del repo, por ejemplo
  `v0.6.1 — Módulo de constantes en Fortran`.
  - Usa raya larga (—) entre la versión y el título.
  - Título breve, en español y con mayúscula inicial.
- Finales de línea: el árbol de trabajo tiene archivos con CRLF que
  aparecen como modificados sin cambios reales. Antes de cada commit
  revisa `git diff --ignore-cr-at-eol --stat` y agrega solo los archivos
  de tu cambio, por nombre (`git add <archivos>`; nunca `git add .`
  ni `-A`).
- Nunca uses `push --force`, `reset --hard` ni reescribas el historial.
- No hagas merge a `main` ni `push` sin aprobación del usuario.
  Al terminar cada rama, informa y propón el merge o el PR.

# Versionamiento

- La última versión publicada en el README es la v0.5
  (estructura de la investigación). Confírmalo en la Fase 0.
- Propuesta (ajústala en el plan si el historial indica otra cosa):
  - `v0.6.x`: implementación en Fortran (`src/fortran/`).
  - `v0.7.x`: pruebas de Fortran.
  - `v0.8.x`: demo, resultados y respuesta de la investigación (Fortran).
- Cada commit con versión agrega su entrada en la sección
  "Versionamiento" del `README.md`, ARRIBA de la anterior, con el mismo
  estilo de las existentes: `### vX.Y.Z — Título` y viñetas cortas.
  No agregues viñetas de "Pendiente".

# Requisitos de diseño y calidad

## Fidelidad al diseño

- Implementa exactamente las funciones de `docs/disenno-algoritmo.md`, con
  sus nombres, entradas, salidas y parámetros numéricos (paso máximo 0.02 s,
  factor 0.2, tolerancias, límites de pasos e iteraciones, etc.):
  `leer_datos`, `validar_datos`, `calcular_derivadas`, `paso_rk4`,
  `simular_caida`, `refinar_impacto`, `buscar_beta`, `mostrar_resultados`
  y el programa principal.
- La estructura de control debe corresponder a los diagramas
  Nassi-Schneiderman.
- Beta lo encuentra el algoritmo: nunca se escribe en el código.

## Programación estructurada

- Paradigma imperativo/procedimental. No uses POO: nada de type-bound
  procedures, `class(...)` ni polimorfismo.
- Una entrada y una salida por bloque. Sin `goto`.
- Evita `exit`, `cycle` y los `return` anticipados cuando el diseño use
  banderas (`terminado`, `continuar`, `fallo`).
- Sin variables globales modificables. Los datos viajan por argumentos
  con `intent(in/out/inout)`. Solo se permiten constantes (`parameter`)
  compartidas, como la gravedad.
- El enunciado pide bajo acoplamiento (coupling) y alta cohesión (binding).

## SOLID aplicado a programación estructurada

- S, responsabilidad única: cada subprograma y cada módulo hace una sola
  cosa. Las funciones matemáticas no leen ni imprimen nada.
- O, abierto/cerrado: los parámetros numéricos van en un tipo derivado
  de configuración, para cambiarlos sin tocar los algoritmos.
- L: no aplica a herencia. Interprétalo como contratos claros: cada
  subprograma cumple sus precondiciones y postcondiciones documentadas.
- I, interfaces mínimas: cada subprograma recibe solo los datos que usa.
- D: el núcleo numérico no depende de la entrada/salida. `main` coordina
  y la E/S queda en su propio módulo.

Organización sugerida (la decides en el plan):

- `src/fortran/constantes.f90`
- `src/fortran/tipos.f90` (configuración y resultados)
- `src/fortran/modelo.f90` (derivadas y RK4)
- `src/fortran/simulacion.f90` (caída e impacto)
- `src/fortran/busqueda.f90` (beta)
- `src/fortran/entrada_salida.f90`
- `src/fortran/main.f90`

Documenta el orden de compilación de los módulos.

## Fortran

- Fortran 2008, forma libre (`.f90`).
- `implicit none` en todo. `real(real64)` y enteros grandes mediante
  `iso_fortran_env`.
- Validar valores finitos con `ieee_arithmetic` (`ieee_is_finite`).
- `pure` donde corresponda.
- Debe compilar con gfortran sin advertencias usando:
  `-std=f2008 -Wall -Wextra -pedantic -fcheck=all`.
- Los mensajes de consola en ASCII, sin tildes, para que se vean bien en
  la consola de Windows.

## Comentarios y mantenibilidad

- Encabezado en cada archivo: propósito y relación con el diseño
  (sección del documento y diagrama).
- Encabezado en cada subprograma: propósito, entradas, salidas,
  precondiciones y unidades.
- Comentarios del "por qué", no del "qué". En español.
- Nombres en español, iguales a los del diseño y en `snake_case`.
- Sin código duplicado: el demo REUTILIZA los módulos de `src/fortran/`;
  no los copia.

# Subagentes

| Subagente | Responsabilidad |
|---|---|
| Explorador | Fase 0. Solo lectura. |
| Implementador A (núcleo numérico) | Constantes, tipos, `calcular_derivadas`, `paso_rk4`, `refinar_impacto`, `simular_caida`, `buscar_beta`. |
| Implementador B (E/S y programa) | `leer_datos`, `validar_datos`, `mostrar_resultados`, `main`, instrucciones de compilación. |
| Probador | Pruebas en `pruebas/` (ver abajo). No escribe código de producción. |
| Investigador | Demo, medición de latencia, `resultados/` y la parte de Fortran de `RESPUESTA.md`. |
| Documentador | README, versionamiento, `docs/USO-DE-LA-IA.md` e instrucciones de uso. |
| Revisores | Revisan trabajo ajeno (ver revisión cruzada). |

Paraleliza solo lo que no depende entre sí. Cada subagente recibe:
contexto mínimo, archivos que puede tocar, archivos que NO puede tocar
y criterio de terminado.

# Revisión cruzada (obligatoria)

- Ningún cambio se integra sin que lo revise un subagente distinto del
  autor, con contexto nuevo (sin ver el razonamiento del autor):
  - A revisa a B y B revisa a A.
  - El Probador revisa el demo.
  - Un revisor independiente revisa la respuesta y los resultados.
- Lista de verificación del revisor:
  1. ¿Coincide con el diseño y con el diagrama Nassi-Schneiderman?
  2. ¿Es estructurado, sin globales modificables, con E/S separada?
  3. ¿Cumple SOLID según lo descrito arriba? ¿Cohesión y acoplamiento?
  4. ¿Compila sin advertencias con las banderas indicadas?
  5. ¿Comentarios completos y útiles? ¿Nombres consistentes?
  6. ¿Casos límite: beta = 0, entradas no finitas, objetivo inalcanzable?
  7. ¿El commit es atómico y su mensaje y versión siguen las reglas?
- El revisor reporta hallazgos con archivo, línea y gravedad. El autor
  corrige en commits nuevos. Si no se ponen de acuerdo, decide el
  orquestador y deja constancia.

# Pruebas (Fortran)

- Comparar RK4 con la solución analítica del modelo
  (`docs/modelo-matematico.md`, sección 9) para varios beta, incluido
  beta = 0 (caída libre).
- `refinar_impacto`: la distancia final es aproximadamente igual a la
  altura, dentro de la tolerancia.
- `buscar_beta`: para el caso de estudio, |v_impacto − 8/3.6| ≤ 1e-6 m/s.
- Validación de entradas:
  - Masa de la persona ≤ 0 o altura ≤ 0: rechazar.
  - Masa del equipo < 0: rechazar (0 es válido).
  - Texto no numérico: rechazar.
- Objetivo inalcanzable: una altura muy pequeña debe dar el mensaje
  de error correcto.
- Las pruebas deben poder ejecutarse con un solo comando, documentado.

Referencia para verificar, NO para escribir en el código: con este modelo
la velocidad límite se alcanza en menos de 1 s, así que beta ≈ m·g/v =
130 × 9.81 / (8/3.6) ≈ 573.885 kg/s. El valor numérico debe quedar muy
cerca y su diferencia debe explicarse por la tolerancia de velocidad.

# Demo y medición de latencia

- `investigacion/demos/fortran/`: programa no interactivo con el caso de
  estudio por defecto (80, 50, 1500) y argumentos opcionales, incluido
  el número de repeticiones.
- Medir SOLO `buscar_beta` con `system_clock` (contador `int64`):
  - Hacer una ejecución de calentamiento.
  - Repetir N veces y reportar promedio, mínimo, mediana y desviación, en ms.
  - Reportar también la cantidad de simulaciones y de pasos RK4.
- Medir con `-O0` y con `-O2`. Registrar el entorno: sistema operativo,
  CPU, versión de gfortran y banderas.
- Guardar en `investigacion/resultados/` una tabla en Markdown (y un CSV
  si aporta) con los valores obtenidos y los tiempos medidos.

# RESPUESTA.md

- Llenar SOLO lo que corresponde a Fortran:
  - Beta, tiempo y velocidad de llegada.
  - Verificación contra la solución analítica, con la diferencia y su causa.
  - Fila de Fortran en las tablas de resultados y de latencia, con el
    compilador y las opciones.
  - El entorno.
- Análisis y conclusión, limitados a lo que muestran los datos de Fortran.
- C y Pascal se quedan con "—". No inventes ni estimes datos.

# Documentación

- README principal: cómo compilar y ejecutar en Fortran (Windows con
  MSYS2/MinGW y Linux) y cómo correr las pruebas y el demo.
- `docs/USO-DE-LA-IA.md`: agregar cómo se usó la IA en la implementación
  de Fortran, siguiendo el estilo del archivo.

# Criterios de aceptación

- [ ] Compila sin advertencias y todas las pruebas pasan.
- [ ] El programa principal acepta las tres entradas y valida errores.
- [ ] El demo encuentra beta y reporta la latencia en ms.
- [ ] Resultados y `RESPUESTA.md` (parte de Fortran) completos y coherentes
      entre sí.
- [ ] Cada cambio pasó revisión cruzada.
- [ ] Commits pequeños, con versión y entrada en el README.
- [ ] No se tocó nada fuera del alcance.

# Reporte final al usuario

1. Ramas creadas y lista de commits (versión y título).
2. Resultado: beta, tiempo, velocidad y latencia (-O0 y -O2).
3. Hallazgos de las revisiones y cómo se resolvieron.
4. Discrepancias encontradas en el diseño o los diagramas (sin corregir).
5. Pasos que quedan para el usuario: merge, push o PR.

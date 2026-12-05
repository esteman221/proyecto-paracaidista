# Instrucciones para asistentes de IA

Este archivo es la fuente única de instrucciones para cualquier
asistente de IA que trabaje en el repositorio (Claude Code, Gemini CLI,
Codex, Copilot, Cursor, etc.). `CLAUDE.md`, `GEMINI.md` y
`.github/copilot-instructions.md` solo remiten aquí. Si cambias una
regla, cámbiala en este archivo.

Todo el trabajo, los comentarios y la documentación van en español.

## Proyecto

Simulación de caída amortiguada de un paracaidista con RK4 y búsqueda
automática de la constante de resistencia beta (ver `README.md`). Es
el Proyecto 1 de IC4700 Lenguajes de Programación: el mismo algoritmo,
con programación estructurada, en **C, Pascal y Fortran**.

| Parte | Estado |
|---|---|
| Modelo, diseño y diagramas (`docs/`) | Terminados |
| Fortran (`src/fortran/`, `pruebas/fortran/`, `investigacion/demos/fortran/`) | Terminado (v0.6 – v0.9.1) |
| C (`src/c/`) | Pendiente |
| Pascal (`src/pascal/`) | Pendiente |

Caso de estudio: 80 kg + 50 kg, 1500 m, objetivo 8 km/h. Resultado de
referencia en Fortran: beta = 573.885155 kg/s. Beta lo encuentra el
algoritmo: **nunca** se escribe en el código.

## Fuentes de verdad (léelas antes de programar)

- `docs/modelo-matematico.md`: ecuaciones, unidades y solución analítica (§9).
- `docs/disenno-algoritmo.md`: funciones, parámetros numéricos,
  pseudocódigo y mensajes de error.
- `docs/diagramas/*.svg`: diagramas Nassi-Schneiderman. Son la
  plantilla obligatoria: la estructura de control debe corresponder.
- `docs/Proyecto_2026-2-1_(...).docx`: el enunciado.
- `investigacion/README.md` e `investigacion/RESPUESTA.md`.
- La implementación en Fortran es la referencia de cómo se interpretó
  el diseño (decisiones comentadas en el código).

**No modifiques** el modelo, el diseño ni los diagramas. Si encuentras
un error o una contradicción, anótalo y repórtalo al usuario.

## Reglas de código (todos los lenguajes)

- Paradigma imperativo/procedimental. Sin POO.
- Programación estructurada: una entrada y una salida por bloque; sin
  `goto`; evita `break`/`exit`/`continue`/`return` anticipado donde el
  diseño usa banderas (`terminado`, `continuar`, `fallo`).
- Sin variables globales modificables; los datos viajan por parámetros.
  Solo constantes compartidas (por ejemplo la gravedad).
- Bajo acoplamiento y alta cohesión: el núcleo numérico no lee ni
  imprime; la E/S va en su propio módulo; `main` solo coordina.
- Parámetros numéricos en un tipo o registro de configuración.
- Nombres en español, en `snake_case`, iguales a los del diseño.
- Comentarios en español que expliquen el porqué. Encabezado por archivo
  (propósito, sección del diseño y diagrama) y por subprograma
  (propósito, entradas, salidas, precondiciones, unidades).
- Mensajes de consola en ASCII, sin tildes, con los textos del
  pseudocódigo.
- Compila sin advertencias con las banderas estrictas del lenguaje.
- Las demos reutilizan los módulos de `src/`; no los copian.

## Fortran (ya implementado)

Requiere gfortran (Fortran 2008). Detalles en el `README.md`, sección
"Compilación y uso (Fortran)".

```bash
bash src/fortran/compilar.sh                       # programa principal
bash pruebas/fortran/ejecutar_pruebas.sh           # 271 verificaciones
bash investigacion/demos/fortran/medir.sh 30       # latencia; sobrescribe investigacion/resultados/
```

En Windows, si `gfortran` no está en el PATH de la shell, agrega la
carpeta `bin` de gfortran (WinLibs o MSYS2 UCRT64). No ejecutes
`medir.sh` salvo que se pida medir: reemplaza resultados versionados.

## Git y versionamiento

- No trabajes directamente en `main`: usa ramas (`feature/<tema>`).
- Commits pequeños y atómicos; cada uno compila y pasa sus pruebas.
- Mensaje: `vX.Y.Z — Título breve en español` (raya larga U+2014, con
  espacios). Ejemplo: `v0.10.1 — Módulo de constantes en C`.
- Cada commit agrega su entrada en la sección "Versionamiento" del
  `README.md`, **arriba** de la más reciente, con el formato
  `### vX.Y.Z — Título`, línea en blanco y viñetas cortas. Sin viñetas
  de "Pendiente". Las entradas viejas son historia: no se editan.
- El README y varios `.md` usan CRLF y el repo tiene
  `core.autocrlf=true`. Conserva los finales de línea (herramientas como
  `awk`/`sed` de Git Bash pueden quitar los CR). Los `.sh` van en LF
  (cada carpeta con scripts tiene su `.gitattributes`).
- `git add` por nombre de archivo; nunca `git add .` ni `-A`.
- Nunca `push --force`, `reset --hard` ni reescribir el historial.
- No hagas merge a `main` ni `push` sin aprobación del usuario.

## Uso de la IA

Cada integrante documenta su propio uso de la IA en `docs/USO-IA-*.md`
(ejemplos: `USO-IA-P1.md`, `USO-IA-FORTRAN.md`). El enunciado pide:
nombre del asistente de programación, si fue versión libre o con
suscripción (con desglose de tokens y costo en colones), justificación
si se usan varios asistentes y la secuencia de prompts. Los prompts
largos se guardan en `docs/prompts/`.

## Tareas de varios pasos

Para tareas grandes (por ejemplo, implementar C o Pascal) sigue el
procedimiento de `.claude/skills/orquestar-tarea/SKILL.md`: exploración,
plan aprobado por el usuario, implementación en commits pequeños, **una
sola revisión** independiente y reporte final. Si tu herramienta no
tiene subagentes, haz las mismas fases tú mismo, en orden.

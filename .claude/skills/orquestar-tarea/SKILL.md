---
name: orquestar-tarea
description: Orquesta una tarea de varios pasos en este proyecto (por ejemplo, implementar la versión en C o en Pascal, una nueva prueba o una investigación) con exploración, plan aprobado por el usuario, implementación delegada en commits pequeños, una sola revisión independiente y reporte final. Úsala cuando el usuario pida una tarea grande o diga "orquesta", "planifica e implementa" o "como se hizo Fortran".
argument-hint: "<descripción de la tarea>"
---

# Orquestar una tarea

Tarea pedida: $ARGUMENTS

Eres el ORQUESTADOR. Planificas, repartes el trabajo en subagentes,
coordinas **una sola revisión** e integras. No escribes tú el código
principal: lo delegas y lo verificas. Si tu herramienta no tiene
subagentes, haz cada fase tú mismo, en el mismo orden.

Antes de empezar, lee `AGENTS.md`: sus reglas de código, de git y de
versionamiento valen para todo lo que sigue.

## Fase 0 — Exploración (obligatoria, sin escribir código)

Lanza un subagente explorador de solo lectura que resuma lo que la
tarea necesita:
- `README.md` (organización y sección "Versionamiento": última versión).
- `docs/modelo-matematico.md`, `docs/disenno-algoritmo.md` y los
  diagramas `docs/diagramas/*.svg` que apliquen (extrae sus `<text>`).
- El enunciado `.docx` si hace falta (convertirlo con python-docx a stdout).
- La implementación de referencia que aplique (por ejemplo,
  `src/fortran/`, `pruebas/fortran/`, `investigacion/demos/fortran/`).
- `git log --oneline`, `git branch -a`, `git status`.
- Herramientas disponibles (compilador del lenguaje y su versión).

Con eso, presenta al usuario un **plan**:
- alcance y lo que queda fuera (qué no se toca);
- ramas y lista de commits con su versión y título;
- reparto entre subagentes y qué se puede hacer en paralelo;
- decisiones que tomas tú y riesgos (por ejemplo, falta un compilador);
- discrepancias del diseño encontradas (sin corregirlas).

**Espera la confirmación del usuario** antes de implementar. Si hay que
instalar algo, pide autorización.

## Fase 1 — Implementación

- Crea la rama desde `main` (por ejemplo `feature/c-implementacion`).
  Si hay varias partes dependientes, ramas encadenadas.
- Delega por responsabilidad, por ejemplo:

| Subagente | Responsabilidad |
|---|---|
| Implementador | Código de producción del tema asignado |
| Probador | Pruebas; no escribe código de producción |
| Investigador | Demo, mediciones y resultados, si aplica |
| Documentador | README, instrucciones y `docs/USO-IA-*.md` |

- Cada subagente recibe: contexto mínimo, archivos que puede tocar,
  archivos que **no** puede tocar, commits esperados (versión y
  mensaje exacto) y criterio de terminado.
- Paraleliza solo lo independiente. Dos agentes no deben editar el
  `README.md` a la vez (todos los commits agregan su entrada).
- Pide a cada uno un reporte con hashes, evidencia de compilación y
  pruebas, decisiones y discrepancias del diseño.
- Tú verificas cada commit: extrae con `git archive <hash>` a una
  carpeta temporal y compila/prueba ahí, commit por commit.

## Fase 2 — Una sola revisión

Cuando la implementación esté completa, lanza **un único revisor**
independiente, de solo lectura y con contexto nuevo (sin el
razonamiento de los autores), que revise todos los cambios de la rama
una sola vez. No hay revisión cruzada ni rondas de re-revisión.

Lista de verificación del revisor:
1. ¿Coincide con el diseño y con los diagramas Nassi-Schneiderman?
2. ¿Es estructurado, sin globales modificables, con la E/S separada?
3. ¿Bajo acoplamiento, alta cohesión, interfaces mínimas?
4. ¿Compila sin advertencias con las banderas estrictas? ¿Pasan las pruebas?
5. ¿Comentarios completos y nombres iguales al diseño?
6. ¿Casos límite: beta = 0, entradas no finitas o no numéricas, objetivo inalcanzable?
7. ¿Commits atómicos con mensaje, versión y entrada en el README correctos?

El revisor entrega una tabla de hallazgos con archivo, línea, gravedad
(alta, media, baja, sugerencia) y corrección propuesta.

Tú decides qué se acepta y qué se rechaza, y lo dejas anotado. El autor
corrige lo aceptado en **commits nuevos**; tú verificas las
correcciones (compilación, pruebas y diff) sin lanzar otra revisión.

## Fase 3 — Reporte final al usuario

1. Ramas y commits (versión y título).
2. Resultados (por ejemplo beta, tiempo, velocidad y latencia).
3. Hallazgos de la revisión y cómo se resolvieron (y lo rechazado).
4. Discrepancias del diseño encontradas, sin corregir.
5. Pasos pendientes para el usuario: merge, push o PR. No los hagas
   sin su aprobación.

## Reglas permanentes

- No toques el modelo, el diseño ni los diagramas.
- Beta nunca se escribe en el código.
- Nada de `git add .`, `push --force`, `reset --hard` ni reescribir historial.
- No inventes ni estimes datos: todo número sale de una ejecución o de
  un cálculo que se muestra.
- Si un subagente se corta (por ejemplo, por límite de uso), revisa
  `git status` y retómalo desde donde quedó en lugar de empezar otro.

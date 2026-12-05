# Instrucciones para GitHub Copilot

Lee y sigue `AGENTS.md`, en la raíz del repositorio: es la fuente
única de instrucciones del proyecto (reglas de código, git,
versionamiento y documentación del uso de la IA).

Resumen mínimo:
- Todo en español. Programación estructurada, sin POO ni globales
  modificables; nombres y estructura según `docs/disenno-algoritmo.md`
  y los diagramas Nassi-Schneiderman de `docs/diagramas/`.
- No modifiques `docs/modelo-matematico.md`, `docs/disenno-algoritmo.md`
  ni los diagramas.
- Beta lo encuentra el algoritmo; nunca se escribe en el código.
- Commits `vX.Y.Z — Título` con su entrada en "Versionamiento" del README.
- Tareas de varios pasos: `.claude/skills/orquestar-tarea/SKILL.md`.

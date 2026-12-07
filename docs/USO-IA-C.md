# Uso de inteligencia artificial — Implementación en C

Nota técnica sobre el uso de inteligencia artificial en la versión en C
del Proyecto 1 (implementación, demo de latencia y suite de pruebas).
Sigue la convención de que cada integrante documente su propio uso de
la IA (ver `AGENTS.md` y `USO-IA-P1.md`).

## 1. Asistente de programación

| Dato | Valor |
|---|---|
| Asistente de programación | Antigravity (Google), modo agente en IDE |
| Modelos utilizados | Claude Opus 5.5 (Medium) en exploración/plan; Gemini 4 Hydrogen (Medium) en ejecución |
| Condición de uso | Plan para estudiantes de ₡2 600 mensuales (suscripción, no es versión libre) |
| Fecha de uso | 6 de diciembre de 2026 |
| Modalidad | Orquestador con delegación a subagentes (`implementador-c`, revisor `research`, `probador-c`) |

### Justificación del uso de varios modelos

Se utilizó **un único asistente** (Antigravity), cambiando el selector de
modelo durante la sesión:

- **Claude Opus 5.5 (Medium):** empleado en la Fase 0 (exploración del
  repositorio, lectura del modelo matemático, diseño, diagramas y
  referencia en Fortran, y elaboración del plan aprobado).
- **Gemini 4 Hydrogen (Medium):** empleado a partir de la Fase 1 para
  coordinar la implementación en `src/c/`, la revisión independiente,
  el demo de latencia (`investigacion/demos/c/`), la suite de pruebas
  (`pruebas/c/`) y esta documentación.

Ambos modelos operaron bajo las mismas reglas de `AGENTS.md`,
`GEMINI.md` y la skill `orquestar-tarea`.

Herramientas que no son asistentes de IA: `gcc.exe` 16.2.0 (WinLibs,
instalado con `winget`), PowerShell, Git y GitHub Desktop.

## 2. Desglose de tokens y costo en colones

| Dato | Registro |
|---|---|
| Tokens de entrada / salida / caché | No disponibles: la interfaz de Antigravity no expone un contador de tokens por conversación |
| Condición de uso | Suscripción mensual (plan para estudiantes) |
| Costo mensual del plan | **₡2 600.00** |
| Parte proporcional a 1 día de uso (1/30) | **₡86.67** |

- El plan es de tarifa fija (₡2 600 al mes para estudiantes), por lo que
  no hay un cobro adicional por token dentro de la cuota de uso.
- Siguiendo el criterio de `USO-IA-P1.md`, no se consigna cero ni se
  estiman conteos de tokens cuando la herramienta no proporciona ese
  desglose.

## 3. Secuencia de prompts

### 3.1 Prompts de la estudiante

1. Solicitud inicial: explorar el repositorio, revisar los archivos
   `.md` (en especial `AGENTS.md`) e iniciar la implementación en el
   lenguaje C según el enunciado.
2. Aprobación del plan de implementación en C (`plan-implementacion-c.md`,
   incluyendo la instalación de WinLibs/GCC con `winget`).
3. Consulta sobre GitHub Desktop: por qué no aparecían cambios pendientes
   tras el commit y cómo revisar y subir la rama.
4. Consulta sobre qué faltaba por realizar en C respecto a Fortran
   (demo de investigación, pruebas y nota de uso de IA).
5. Consulta sobre si *Publish branch* en GitHub Desktop ocurre en local o
   sube al remoto.
6. Verificación de captura de pantalla en GitHub tras publicar
   `feature/c-implementacion`.
7. Indicación de continuar con `demo investigación` sin abrir PR todavía.
8. Confirmación de *Publish branch* de `feature/c-demo-investigacion` y
   solicitud de continuar con `c-pruebas`.
9. Solicitud de redactar este documento (`docs/USO-IA-C.md`).

### 3.2 Delegación a subagentes

1. **`implementador-c`**: implementación modular en `src/c/` (`constantes.h`,
   `tipos`, `modelo`, `simulacion`, `busqueda`, `validacion`,
   `entrada_salida`, `main.c`, `compilar.sh`, `.gitattributes`) y
   entradas `v0.10`–`v0.10.6` en `README.md`.
2. **`research` (Revisor Independiente C)**: revisión única de solo
   lectura sobre `src/c/` y `README.md` (2 hallazgos menores corregidos
   antes del commit `b3f872c` en `feature/c-implementacion`).
3. **`probador-c`**: implementación y ejecución de `pruebas/c/` (271
   verificaciones aprobadas, 0 fallidas, 0 advertencias de compilación)
   para el commit `4f40743` en `feature/c-pruebas`.

## 4. Control humano

- La estudiante aprobó el plan de implementación antes de escribir código,
  supervisó las ramas y ejecutó *Publish branch* en GitHub Desktop para
  `feature/c-implementacion` y `feature/c-demo-investigacion`.
- El modelo matemático, el diseño (`docs/disenno-algoritmo.md`) y los
  diagramas Nassi-Schneiderman (`docs/diagramas/*.svg`) no se
  modificaron.

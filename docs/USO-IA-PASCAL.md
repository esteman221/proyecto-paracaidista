# Uso de inteligencia artificial — Implementación en Pascal

Nota técnica sobre el asistente de programación usado en la versión en
Pascal del Proyecto 1 (integrante: Fabricio Hernández). Sigue la convención de que cada
integrante documente su propio uso de la IA (ver `USO-IA-P1.md` y
`USO-IA-FORTRAN.md`).

## 1. Asistente de programación

| Dato | Valor |
|---|---|
| Asistente de programación | Antigravity (agente de programación) |
| Modelo | Gemini 4 Neon (Medium) |
| Condición de uso | Suscripción **Google AI Pro** con descuento estudiantil (no es versión libre) |
| Periodo de uso | 5 de diciembre de 2026 (1 día) |
| Modalidad | Asistente único trabajando por etapas aprobadas por el estudiante, más un subagente revisor independiente de solo lectura (mismo asistente y modelo) |

Se usó **un solo asistente de programación** (el subagente revisor de la
Etapa 4 es una instancia de solo lectura del mismo asistente y modelo, no
un asistente diferente), por lo que no aplica justificar el uso de varios
asistentes.

Herramientas que no son asistentes de IA: Free Pascal Compiler 3.2.2
(`fpc -Px86_64`), instalado mediante `winget`, y Git Bash para ejecutar
los scripts de compilación, pruebas y medición.

## 2. Desglose de tokens y costo en colones

### Tokens

Antigravity no expone un contador local de tokens por solicitud ni un
registro exportable de uso de entrada/salida en el espacio de trabajo.
Siguiendo el criterio de `USO-IA-P1.md`, no se consignan estimaciones ni
ceros en lugar de datos no disponibles:

| Dato | Registro |
|---|---|
| Tokens de entrada | No disponible en el entorno local de Antigravity |
| Tokens de salida | No disponible en el entorno local de Antigravity |

### Costo en colones

| Concepto | Valor |
|---|---|
| Plan contratado | Google AI Pro (descuento estudiantil, tarifa fija mensual) |
| Costo mensual del plan | **₡2 600.00** |
| Parte proporcional a 1 día de uso (1/30) | **₡86.67** |

- El plan es de tarifa fija: los tokens no tienen un costo adicional
  dentro de los límites del plan, por lo que el costo real corresponde a
  la suscripción mensual (₡2 600.00) o a su fracción proporcional por el
  día trabajado en el proyecto (₡86.67).

## 3. Secuencia de prompts

### 3.1 Prompts del estudiante

1. **Exploración y plan por etapas** (con captura de la coordinación del equipo):
   > "yo soy Fabricio Hernández, crea un plan para ir haciendo mi parte por etapa, analiza bien cada readme o archivo markdown que venga en el proyecto como dice la imagen. Cuando hayas hecho el plan, me avisas"
2. **Aprobación del plan, rama e instalación de Free Pascal:**
   > "Super, crea una rama para respetando la estructura y formato de nombre del repo. La rama nueva va a ser para bretear lo de las etapas en pascarl, haz la fase 1. Autorizo que instales free pascal"
3. **Confirmación de instalación y control de commits:**
   > "ya se instalo, cualquier cosa, no hagas los commits ni los push, de eso me encargo yo, solo dame la info para llenar el commit. Continua con la etapa 1"
4. **Inicio de Etapa 2 (suite de pruebas):**
   > "sigamos con la etapa 2, hazlo si como dices en otra rama llamada feature/pascal-pruebas"
5. **Inicio de Etapa 3 (demo, mediciones y documentación):**
   > "listo. Sigue con la etapa 3"
6. **Inicio de Etapa 4 (revisión independiente y correcciones):**
   > "listo, sigue con al etapa 4"
7. **Verificación frente al enunciado completo del Proyecto 1 (PDF):**
   > "Estas son las instrucciones completas del proyecto 1. Que hace falta para completar mi parte?"
8. **Cierre de documentación de uso de IA:**
   > "ayudame entonces con lo que hace falta" / "Yo uso Google AI Pro, pago 2600 colones mensuales gracias a un descuento estudiantil"

### 3.2 Prompt de revisión independiente (correcciones de v0.12.1)

En la Etapa 4 se lanzó un subagente revisor independiente de solo lectura
con contexto nuevo para auditar toda la implementación en Pascal frente a
`AGENTS.md`, `docs/modelo-matematico.md`, `docs/disenno-algoritmo.md` y
los 8 diagramas Nassi-Schneiderman (7 puntos de verificación de
`.claude/skills/orquestar-tarea/SKILL.md`). La revisión detectó 1 hallazgo
medio (constantes tipadas modificables por defecto sin `{$J-}`), 5 bajos
y 3 sugerencias; se aceptaron y corrigieron 7 de ellos en `v0.12.1`,
revalidando las 271 pruebas y la compilación estricta sin advertencias.

## 4. Control humano y verificación

- El estudiante aprobó el plan por etapas antes de iniciar la
  implementación, instaló Free Pascal con privilegios de administrador y
  ejecutó manualmente todos los `git add` y `git commit` de cada rama.
- El modelo matemático (`docs/modelo-matematico.md`), el diseño
  (`docs/disenno-algoritmo.md`) y los diagramas Nassi-Schneiderman
  (`docs/diagramas/*.svg`) no fueron modificados.
- Toda la implementación se validó con compilación estricta sin
  advertencias (`-vewn -Sew -Cr -Co -Ci -Ct`), con las 271 verificaciones
  de `pruebas/pascal/ejecutar_pruebas.sh` y con 100 repeticiones de
  latencia en `investigacion/demos/pascal/medir.sh`.

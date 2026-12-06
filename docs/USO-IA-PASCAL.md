# Uso de inteligencia artificial — Implementación en Pascal

Nota técnica sobre el asistente de programación usado en la versión en
Pascal del Proyecto 1 (integrante: Simso). Sigue la convención de que cada
integrante documente su propio uso de la IA (ver `USO-IA-P1.md` y
`USO-IA-FORTRAN.md`).

## 1. Asistente de programación

| Dato | Valor |
|---|---|
| Asistente de programación | Antigravity (agente de programación) |
| Modelo | Gemini 4 Neon (Medium) |
| Condición de uso | Pendiente de confirmar por el estudiante (versión libre o suscripción y monto exacto en colones) |
| Periodo de uso | 5 de diciembre de 2026 |
| Modalidad | Asistente único trabajando por etapas aprobadas por el estudiante |

Se usó **un solo asistente de programación**, por lo que no aplica
justificar el uso de varios asistentes.

Herramientas que no son asistentes de IA: Free Pascal Compiler 3.2.2
(`fpc -Px86_64`), instalado mediante `winget`, y Git Bash para ejecutar
los scripts de compilación, pruebas y medición.

## 2. Desglose de tokens y costo en colones

> Nota: Antigravity no expone un contador local de tokens por solicitud en
> el espacio de trabajo; no se consignan estimaciones ni ceros en lugar de
> datos desconocidos (criterio de `USO-IA-P1.md`). El estudiante debe
> completar el tipo de cuenta (libre o suscripción) y, si corresponde, el
> costo en colones con su base de cálculo antes de la entrega final.

| Dato | Registro |
|---|---|
| Tokens de entrada | No disponible en el entorno local |
| Tokens de salida | No disponible en el entorno local |
| Costo atribuible al proyecto | Pendiente de completar por el estudiante |
| Costo en colones | Pendiente de completar por el estudiante |

## 3. Secuencia de prompts del estudiante

1. **Exploración y plan por etapas** (con captura de la coordinación del equipo):
   > "yo soy simso, crea un plan para ir haciendo mi parte por etapa, analiza bien cada readme o archivo markdown que venga en el proyecto como dice la imagen. Cuando hayas hecho el plan, me avisas"
2. **Aprobación del plan, rama e instalación de Free Pascal:**
   > "Super, crea una rama para respetando la estructura y formato de nombre del repo. La rama nueva va a ser para bretear lo de las etapas en pascarl, haz la fase 1. Autorizo que instales free pascal"
3. **Confirmación de instalación y control de commits:**
   > "ya se instalo, cualquier cosa, no hagas los commits ni los push, de eso me encargo yo, solo dame la info para llenar el commit. Continua con la etapa 1"
4. **Inicio de Etapa 2 (pruebas):**
   > "sigamos con la etapa 2, hazlo si como dices en otra rama llamada feature/pascal-pruebas"
5. **Inicio de Etapa 3 (demo, mediciones y documentación):**
   > "listo. Sigue con la etapa 3"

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

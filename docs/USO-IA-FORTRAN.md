# Uso de inteligencia artificial — Implementación en Fortran

Nota técnica sobre el asistente de programación usado en la versión en
Fortran del Proyecto 1. Sigue la convención de que cada integrante
documente su propio uso de la IA (ver `USO-IA-P1.md`).

## 1. Asistente de programación

| Dato | Valor |
|---|---|
| Asistente de programación | Claude Code (CLI), de Anthropic |
| Modelo | Claude (`claude-opus-5-5`, según los registros de la sesión) |
| Condición de uso | Suscripción **Claude Pro** (no es versión libre) |
| Periodo de uso | 29 de noviembre al 5 de diciembre de 2026 |
| Modalidad | Un agente orquestador que delega en subagentes del mismo modelo |

Se usó **un solo asistente de programación**. Los "agentes" (explorador,
implementadores, probador, investigador, documentador y revisores) son
instancias del mismo asistente con instrucciones distintas, no
asistentes diferentes, así que no hay que justificar el uso de varios.

Herramientas que no son asistentes de IA: gfortran 16.2.0 (WinLibs),
instalado con winget, para compilar, probar y medir.

## 2. Desglose del uso de tokens

Los datos salen de los registros locales de la sesión de Claude Code
(campo `usage` de cada respuesta del modelo), sumados al 5 de diciembre
de 2026. Cada respuesta se contó una sola vez.

| Componente | Solicitudes | Entrada | Salida | Escritura de caché | Lectura de caché | Total |
|---|---:|---:|---:|---:|---:|---:|
| Orquestador | 132 | 340 | 162 393 | 1 799 154 | 34 797 463 | 36 759 350 |
| Subagentes (14) | 858 | 1 762 | 1 419 760 | 7 444 251 | 152 677 219 | 161 542 992 |
| **Total** | **990** | **2 102** | **1 582 153** | **9 243 405** | **187 474 682** | **198 302 342** |

- Casi todo el volumen (94.5 %) es lectura de caché: el contexto ya
  enviado (código, diseño y conversación) se reutiliza en cada solicitud.
- Los tokens de salida (código, pruebas, documentación y reportes) son
  1.58 millones.
- El subagente que más consumió fue el probador (cerca de 46.5 millones
  en total), por las pruebas de mutación y las dos rondas de correcciones.
- Durante el trabajo se alcanzó tres veces el límite de uso de 5 horas
  del plan; el trabajo se reanudó al restablecerse.

## 3. Costo en colones

| Concepto | Valor |
|---|---:|
| Precio de lista de Claude Pro (pago mensual) | US$ 20.00 |
| Tipo de cambio de referencia BCCR, venta (4–5 dic 2026) | ₡445.26 |
| Costo mensual del plan | **₡8 905.20** |
| Parte proporcional a los 7 días de uso (7/30) | **₡2 077.88** |

- El plan es de tarifa fija: los tokens no tienen un costo adicional
  dentro de los límites de uso, así que el costo real es la suscripción.
- Los montos no incluyen impuestos. El tipo de cambio se tomó de fuentes
  que citan al BCCR; conviene confirmarlo en el sitio del BCCR para la
  fecha de pago.

## 4. Secuencia de prompts

### 4.1 Prompts del estudiante

1. El archivo `docs/prompts/prompt-orquestador-fortran.md` (texto
   completo en ese archivo). Define el rol de orquestador, el alcance,
   las reglas de git y de versionamiento, los requisitos de diseño
   (programación estructurada, SOLID, Fortran 2008), los subagentes, la
   revisión cruzada, las pruebas, el demo y la documentación.
2. "1. Confirmo el plan 2. A": aprueba el plan y elige instalar
   gfortran con WinLibs mediante winget.
3. "continue" (dos veces): reanudar después de los cortes por límite
   de uso.
4. "se actualizo el readme en el main quiero que arregle eso y hacer
   merge de todo a main": resolver los conflictos con `main` e integrar.
5. "si": autoriza el `push` a GitHub.
6. Pedido de esta nota técnica, con los requisitos del enunciado, y de
   subir el prompt inicial al repositorio.

### 4.2 Prompts del orquestador a los subagentes

El orquestador redactó un prompt por tarea, con el contexto mínimo, los
archivos permitidos y prohibidos, los commits esperados y el criterio
de terminado. En orden:

| # | Subagente | Tarea | Commits |
|---:|---|---|---|
| 1 | Explorador | Leer diseño, diagramas, enunciado y repositorio (solo lectura) | — |
| 2 | Implementador A | Núcleo numérico: constantes, tipos, derivadas, RK4, simulación, impacto y búsqueda de beta | v0.6 – v0.6.6 |
| 3 | Revisor B | Revisar el núcleo contra el pseudocódigo y los diagramas | — |
| 4 | Implementador B | Validación, lectura, salida, `main` y `compilar.sh` | v0.6.7 – v0.6.11 |
| 5 | Implementador A | Corregir los hallazgos de su revisión | v0.6.12 – v0.6.13 |
| 6 | Revisor A | Revisar entrada, salida y `main` | — |
| 7 | Implementador B | Corregir: líneas largas, formato de salida, BOM de PowerShell, script | v0.6.14 – v0.6.21 |
| 8 | Documentador | Instrucciones de compilación y uso, y sus correcciones | v0.6.18, v0.6.22 – v0.6.23 |
| 9 | Revisor de documentación | Probar cada comando documentado | — |
| 10 | Probador | Pruebas de `pruebas/fortran/` y sus correcciones | v0.7 – v0.7.14 |
| 11 | Revisor de pruebas | Cobertura, oráculos, tolerancias y pruebas de mutación | — |
| 12 | Probador (contadores) | Pruebas de los contadores de pasos RK4 | v0.7.15 – v0.7.16 |
| 13 | Investigador | Demo de latencia, mediciones y `RESPUESTA.md`, y sus correcciones | v0.8 – v0.8.3, v0.8.6 – v0.8.9, v0.8.11 |
| 14 | Revisor del demo | Revisar el demo y `medir.sh` | — |
| 15 | Revisor de resultados | Verificar resultados y `RESPUESTA.md` con cálculo independiente | — |
| 16 | Documentador | Uso de la IA e instrucciones del demo | v0.8.4 – v0.8.5, v0.8.10 |

Cada corrección se pidió con un mensaje que citaba el hallazgo del
revisor (archivo, línea, gravedad y corrección propuesta) y lo que el
orquestador decidió aceptar o rechazar. El detalle de cada cambio está
en la sección "Versionamiento" del `README.md`.

## 5. Control humano

- El estudiante aprobó el plan antes de implementar y autorizó la
  instalación de gfortran, el merge a `main` y el `push`.
- El modelo matemático, el diseño y los diagramas Nassi-Shneiderman los
  hizo el equipo humano; los agentes no los modificaron y solo anotaron
  las discrepancias en los comentarios del código.

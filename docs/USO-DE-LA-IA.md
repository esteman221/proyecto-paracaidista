# Uso de la inteligencia artificial

Se utilizó inteligencia artificial como apoyo en la redacción de la documentación del proyecto y en la creación de los diagramas Nassi-Shneiderman en formato `.svg`.

Este apoyo incluyó la mejora de la claridad y organización de los textos, así como la generación del código SVG necesario para representar visualmente los algoritmos documentados.

## Implementación en Fortran

La versión en Fortran 2008 se hizo con un equipo de agentes de IA en Claude Code, con el modelo Claude. Un agente orquestador los coordinó a partir de un prompt del estudiante. Para compilar y probar se usó gfortran 16.2.0 de WinLibs, que se instaló con winget con autorización del estudiante.

Cada agente tuvo una tarea:

- Explorador: leyó el enunciado, el diseño y los diagramas. Con eso, el orquestador propuso un plan, que el estudiante aprobó antes de empezar a implementar.
- Implementador del núcleo numérico: escribió los módulos `constantes`, `tipos`, `modelo`, `simulacion` y `busqueda`.
- Implementador de entrada y salida: escribió `validacion`, `entrada_salida`, `main` y `compilar.sh`.
- Probador: escribió las pruebas de `pruebas/fortran/`.
- Investigador: escribió el demo de latencia, hizo las mediciones y completó la parte de Fortran de `investigacion/RESPUESTA.md`.
- Documentador: escribió las instrucciones del README.

Los cambios los revisaron agentes revisores distintos de su autor, que empezaban sin el contexto de quien los escribió, y lo que encontraron se corrigió en commits nuevos. Por ejemplo, la revisión detectó que una línea de entrada de más de 256 caracteres se recortaba y podía aceptarse como número, y que la entrada encadenada desde PowerShell 5.1 con la consola en UTF-8 llega con uno o dos BOM al inicio; en ambos casos se corrigió la lectura.

El modelo matemático, el diseño del algoritmo y los diagramas Nassi-Shneiderman los elaboró el equipo humano del proyecto antes de esta etapa. Los agentes los usaron como referencia y no los modificaron: cuando encontraron discrepancias, solo las anotaron en los comentarios del código. El estudiante debe revisar cada rama antes de integrarla; ninguna se integra a `main` sin su aprobación.

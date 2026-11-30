! =============================================================================
! Archivo : main.f90
! Proyecto: Simulación de caída amortiguada (implementación en Fortran 2008)
!
! Propósito:
!   Programa principal. Coordina el flujo completo: establece la
!   configuración numérica y la velocidad objetivo, lee y valida los datos,
!   busca la constante de resistencia beta y muestra los resultados o la
!   causa del error. No calcula ni valida nada por sí mismo: cada tarea la
!   hace el módulo responsable.
!
! Relación con el diseño (docs/disenno-algoritmo.md):
!   - §5: main no recibe entradas y se encarga de la coordinación.
!   - §6 "Flujo principal".
!   - Diagrama docs/diagramas/01-main.svg: tres selecciones anidadas
!     (lectura correcta, datos válidos, búsqueda exitosa) y una única salida
!     común al final. No hay reintentos ni terminaciones intermedias.
!   - §11: los datos viajan por argumentos y resultados; no hay variables
!     globales modificables.
!
! Uso:
!   El programa pide, en este orden, la masa de la persona (kg), la masa
!   del equipo (kg) y la altura inicial (m), una por línea.
! =============================================================================
program paracaidista
   use constantes, only: rk, largo_motivo, velocidad_objetivo_kmh, factor_kmh
   use tipos, only: configuracion_numerica, resultado_busqueda
   use validacion, only: validar_datos
   use entrada_salida, only: leer_datos, mostrar_resultados, mostrar_error
   use busqueda, only: buscar_beta
   implicit none

   ! Parámetros numéricos del algoritmo (valores por defecto de §9.2 y §10.2).
   type(configuracion_numerica) :: configuracion
   ! Velocidad de llegada deseada, en m/s.
   real(rk) :: objetivo
   ! Datos del usuario: masas en kg y altura en m.
   real(rk) :: masa_persona, masa_equipo, altura
   ! Masa total calculada por validar_datos, en kg.
   real(rk) :: masa_total
   ! Banderas del diseño: lectura correcta y datos válidos.
   logical :: lectura_correcta, valido
   ! Causa del resultado de la validación.
   character(len=largo_motivo) :: motivo
   ! Resultado de la búsqueda de beta. No se llama "busqueda" porque ese es
   ! el nombre del módulo usado y el estándar no permite repetirlo aquí.
   type(resultado_busqueda) :: resultado_beta

   ! Establecer configuración numérica y velocidad objetivo (8 / 3.6 m/s).
   configuracion = configuracion_numerica()
   objetivo = velocidad_objetivo_kmh / factor_kmh

   write(*, '(A)') 'Simulacion de caida amortiguada'

   call leer_datos(masa_persona, masa_equipo, altura, lectura_correcta)

   if (lectura_correcta) then

      ! Valores finitos y signos válidos; masa total finita.
      call validar_datos(masa_persona, masa_equipo, altura, valido, motivo, masa_total)

      if (valido) then

         resultado_beta = buscar_beta(masa_total, altura, objetivo, configuracion)

         if (resultado_beta%exito) then
            call mostrar_resultados(resultado_beta%beta, resultado_beta%caida)
         else
            ! Motivo del fallo de la búsqueda.
            call mostrar_error(trim(resultado_beta%motivo))
         end if

      else

         ! Causa de los datos inválidos.
         call mostrar_error(trim(motivo))

      end if

   else

      call mostrar_error('Lectura incorrecta; se requieren valores numericos')

   end if

   ! Finalizar programa: única salida, común a todas las ramas.

end program paracaidista

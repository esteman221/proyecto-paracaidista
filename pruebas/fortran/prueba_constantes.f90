! =============================================================================
! Archivo : prueba_constantes.f90
! Proyecto: Simulación de caída amortiguada (pruebas de la implementación en
!           Fortran 2008)
!
! Propósito:
!   Comprobar que las constantes y los valores por defecto del código
!   coinciden con los datos del enunciado y del diseño, escritos aquí como
!   literales. Las demás pruebas toman gravedad, velocidad_objetivo y
!   configuracion_numerica() del propio código como valores de referencia,
!   así que un dato mal copiado en src/fortran/constantes.f90 o en
!   src/fortran/tipos.f90 las afectaría a todas por igual sin que ninguna
!   fallara.
!
! Relación con el diseño:
!   - docs/modelo-matematico.md §3: g = 9.81 m/s².
!   - docs/modelo-matematico.md §7: objetivo = 8 / 3.6 = 20 / 9 m/s.
!   - docs/disenno-algoritmo.md §10.4 y §10.6: tiempo_referencia = 1 s.
!   - docs/disenno-algoritmo.md §9.2 y §10.2: parámetros numéricos
!     propuestos.
!
! Tolerancias:
!   Tolerancia 0: el código y la prueba escriben el mismo literal o la misma
!   operación entre literales (8 / 3.6), que el compilador redondea igual.
!   La comparación con 20 / 9 admite 2 unidades de spacing: 3.6 no es
!   exacto en binario y 8 / 3.6 redondea dos veces (el literal y la
!   división), con un error relativo de a lo sumo eps, algo más de una
!   unidad de spacing de 2.22.
! =============================================================================
program prueba_constantes
   use constantes, only: rk, gravedad, tiempo_referencia, factor_kmh, &
                         velocidad_objetivo_kmh, velocidad_objetivo
   use tipos, only: configuracion_numerica
   use aserciones, only: verificar_cercano, verificar_entero
   implicit none

   type(configuracion_numerica) :: configuracion
   integer :: fallos

   fallos = 0
   configuracion = configuracion_numerica()

   ! Datos del enunciado y del modelo.
   call verificar_cercano('constantes: gravedad = 9.81 m/s^2', gravedad, 9.81_rk, 0.0_rk, fallos)
   call verificar_cercano('constantes: factor_kmh = 3.6', factor_kmh, 3.6_rk, 0.0_rk, fallos)
   call verificar_cercano('constantes: velocidad_objetivo_kmh = 8 km/h', velocidad_objetivo_kmh, &
                          8.0_rk, 0.0_rk, fallos)
   call verificar_cercano('constantes: velocidad_objetivo = 8 / 3.6 m/s', velocidad_objetivo, &
                          8.0_rk / 3.6_rk, 0.0_rk, fallos)
   call verificar_cercano('constantes: velocidad_objetivo = 20 / 9 m/s', velocidad_objetivo, &
                          20.0_rk / 9.0_rk, 2.0_rk * spacing(20.0_rk / 9.0_rk), fallos)
   call verificar_cercano('constantes: tiempo_referencia = 1 s', tiempo_referencia, 1.0_rk, &
                          0.0_rk, fallos)

   ! Parámetros numéricos propuestos en §9.2.
   call verificar_cercano('configuracion: paso_maximo = 0.02 s', configuracion%paso_maximo, &
                          0.02_rk, 0.0_rk, fallos)
   call verificar_cercano('configuracion: factor_paso = 0.2', configuracion%factor_paso, &
                          0.2_rk, 0.0_rk, fallos)
   call verificar_cercano('configuracion: tolerancia_tiempo = 1e-8 s', configuracion%tolerancia_tiempo, &
                          1.0e-8_rk, 0.0_rk, fallos)
   ! max_pasos es de 64 bits; 10000000 cabe en un entero por defecto y la
   ! conversión es exacta.
   call verificar_entero('configuracion: max_pasos = 10000000', int(configuracion%max_pasos), &
                         10000000, fallos)
   call verificar_entero('configuracion: max_refinamientos = 80', configuracion%max_refinamientos, &
                         80, fallos)

   ! Parámetros propuestos en §10.2.
   call verificar_cercano('configuracion: tolerancia_velocidad = 1e-6 m/s', &
                          configuracion%tolerancia_velocidad, 1.0e-6_rk, 0.0_rk, fallos)
   call verificar_entero('configuracion: max_expansiones = 60', configuracion%max_expansiones, &
                         60, fallos)
   call verificar_entero('configuracion: max_busqueda = 80', configuracion%max_busqueda, 80, fallos)

   ! Única salida del programa: código distinto de 0 si algo falló.
   if (fallos > 0) error stop 1

end program prueba_constantes

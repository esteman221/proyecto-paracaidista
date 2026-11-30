! =============================================================================
! Archivo : constantes.f90
! Proyecto: Simulación de caída amortiguada (implementación en Fortran 2008)
!
! Propósito:
!   Reunir en un solo lugar las constantes compartidas por todo el programa:
!   la clase de real del núcleo numérico, la gravedad del modelo, el tiempo
!   de referencia de la búsqueda de beta, la conversión entre m/s y km/h,
!   la velocidad objetivo del problema y el largo de los mensajes de causa.
!
! Relación con el diseño (docs/disenno-algoritmo.md):
!   - §4 "Parámetros físicos": gravedad de 9.81 m/s² y velocidad objetivo
!     de 8 / 3.6 m/s.
!   - §5: "La gravedad será una constante común del modelo".
!   - §10.4 y §10.6: tiempo_referencia es una constante de 1 segundo.
!   - §11: se evitan variables globales modificables; por eso este módulo
!     solo declara constantes con el atributo parameter.
!   Las unidades siguen docs/modelo-matematico.md (§3).
! =============================================================================
module constantes
   use, intrinsic :: iso_fortran_env, only: real64
   implicit none
   private

   public :: rk
   public :: gravedad
   public :: tiempo_referencia
   public :: factor_kmh
   public :: velocidad_objetivo_kmh
   public :: largo_motivo

   ! Clase de real de doble precisión (IEEE 754 de 64 bits). Se usa en todo
   ! el núcleo para que las tolerancias del diseño (1e-8 s en el impacto,
   ! §9.2, y 1e-6 m/s en la velocidad, §10.2) queden muy por encima del
   ! error de redondeo de la aritmética.
   integer, parameter :: rk = real64

   ! Aceleración de la gravedad, en m/s² (símbolo g del modelo matemático).
   real(rk), parameter :: gravedad = 9.81_rk

   ! Tiempo de referencia, en s. Al dividir la masa entre este valor se
   ! obtiene el primer límite superior de beta, en kg/s (§10.4).
   real(rk), parameter :: tiempo_referencia = 1.0_rk

   ! Factor de conversión de velocidad: 1 m/s = 3.6 km/h.
   real(rk), parameter :: factor_kmh = 3.6_rk

   ! Velocidad de aterrizaje deseada, en km/h (dato del problema). Se guarda
   ! en km/h, como la da el enunciado; su valor en m/s es
   ! velocidad_objetivo, definida a continuación.
   real(rk), parameter :: velocidad_objetivo_kmh = 8.0_rk

   ! Velocidad objetivo en m/s: el dato 8 / 3.6 m/s de §4 y §10.2 del diseño
   ! y del diagrama 01-main.svg. Se calcula una sola vez aquí para que main,
   ! las pruebas y el demo de latencia usen exactamente el mismo valor.
   real(rk), parameter, public :: velocidad_objetivo = velocidad_objetivo_kmh / factor_kmh

   ! Largo fijo de los mensajes "motivo" con los que cada función explica
   ! su resultado. Se usan los textos ASCII, sin tildes, del pseudocódigo
   ! del diseño (§9.6, §9.7 y §10.6), y no las variantes con tilde de los
   ! diagramas, para no depender de la codificación de la consola de
   ! Windows. Todos miden menos de 80 caracteres y caben sin recortarse.
   integer, parameter :: largo_motivo = 80

end module constantes

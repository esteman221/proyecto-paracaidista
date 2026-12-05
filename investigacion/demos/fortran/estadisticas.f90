! =============================================================================
! Archivo : estadisticas.f90
! Proyecto: Simulación de caída amortiguada (demo de la pregunta de
!           investigación en Fortran 2008)
!
! Propósito:
!   Resumir los tiempos medidos por el demo de latencia: media, mínimo,
!   máximo, mediana y desviación estándar muestral de un arreglo de tiempos
!   en milisegundos.
!
! Relación con la pregunta de investigación (investigacion/README.md):
!   La latencia de la búsqueda de beta se mide repitiendo la búsqueda N
!   veces. Una sola medición puede verse afectada por el sistema operativo
!   (interrupciones, cambios de frecuencia, otros procesos), así que se
!   informan varias estadísticas:
!     - media y desviación: el comportamiento típico y su dispersión;
!     - mínimo: la medición menos perturbada, la más cercana al costo real
!       del cálculo;
!     - mediana: un valor central que no se desplaza por unas pocas
!       mediciones anómalas, como sí lo hace la media;
!     - máximo: el peor caso observado.
!
! Convenciones:
!   - Todas son funciones puras: no leen ni escriben nada y no modifican el
!     arreglo recibido (§11 del diseño: sin globales modificables).
!   - Las unidades del resultado son las del arreglo (aquí, ms).
!   - Con un arreglo vacío no hay datos que resumir; para no dividir entre
!     cero ni devolver los valores extremos de minval y maxval, todas
!     devuelven 0. El demo siempre las llama con al menos una medición.
! =============================================================================
module estadisticas
   use constantes, only: rk
   implicit none
   private

   public :: media
   public :: minimo
   public :: maximo
   public :: mediana
   public :: desviacion_estandar

contains

   ! --------------------------------------------------------------------------
   ! media
   !
   ! Propósito:
   !   Promedio aritmético de los valores: suma / n.
   !
   ! Entradas:
   !   valores : arreglo de mediciones (por ejemplo, tiempos en ms).
   !
   ! Salida:
   !   promedio : media de los valores; 0 si el arreglo está vacío.
   ! --------------------------------------------------------------------------
   pure function media(valores) result(promedio)
      real(rk), intent(in) :: valores(:)
      real(rk) :: promedio

      promedio = 0.0_rk
      if (size(valores) > 0) then
         promedio = sum(valores) / real(size(valores), rk)
      end if

   end function media

   ! --------------------------------------------------------------------------
   ! minimo
   !
   ! Propósito:
   !   Menor valor del arreglo.
   !
   ! Entradas:
   !   valores : arreglo de mediciones.
   !
   ! Salida:
   !   menor : valor mínimo; 0 si el arreglo está vacío (minval devolvería
   !           el mayor real representable, que no es una medición).
   ! --------------------------------------------------------------------------
   pure function minimo(valores) result(menor)
      real(rk), intent(in) :: valores(:)
      real(rk) :: menor

      menor = 0.0_rk
      if (size(valores) > 0) then
         menor = minval(valores)
      end if

   end function minimo

   ! --------------------------------------------------------------------------
   ! maximo
   !
   ! Propósito:
   !   Mayor valor del arreglo.
   !
   ! Entradas:
   !   valores : arreglo de mediciones.
   !
   ! Salida:
   !   mayor : valor máximo; 0 si el arreglo está vacío (maxval devolvería
   !           el menor real representable).
   ! --------------------------------------------------------------------------
   pure function maximo(valores) result(mayor)
      real(rk), intent(in) :: valores(:)
      real(rk) :: mayor

      mayor = 0.0_rk
      if (size(valores) > 0) then
         mayor = maxval(valores)
      end if

   end function maximo

   ! --------------------------------------------------------------------------
   ! mediana
   !
   ! Propósito:
   !   Valor central de los datos ordenados. Con n impar es el elemento
   !   (n + 1) / 2; con n par, el promedio de los elementos n / 2 y
   !   n / 2 + 1.
   !
   ! Método:
   !   Se ordena una COPIA por inserción, porque el arreglo recibido es
   !   intent(in) y el demo conserva el orden de las repeticiones para el
   !   archivo CSV. La inserción es O(n²), suficiente para las decenas o
   !   centenas de repeticiones del demo, y se escribe sin exit: el
   !   desplazamiento de cada elemento se controla con una bandera.
   !
   ! Entradas:
   !   valores : arreglo de mediciones.
   !
   ! Salida:
   !   central : mediana de los valores; 0 si el arreglo está vacío.
   ! --------------------------------------------------------------------------
   pure function mediana(valores) result(central)
      real(rk), intent(in) :: valores(:)
      real(rk) :: central

      real(rk) :: copia(size(valores))
      real(rk) :: clave
      integer :: n, i, j
      logical :: desplazando

      n = size(valores)
      central = 0.0_rk

      if (n > 0) then

         copia = valores

         ! Ordenamiento por inserción, de menor a mayor. Invariante: al
         ! empezar la vuelta i, copia(1:i-1) está ordenado. Se desplazan a la
         ! derecha los elementos mayores que la clave y luego se inserta.
         do i = 2, n
            clave = copia(i)
            j = i - 1
            desplazando = .true.

            ! Fortran no garantiza evaluar en cortocircuito, así que
            ! "j >= 1 .and. copia(j) > clave" podría leer copia(0). Por eso
            ! la condición se separa en dos selecciones.
            do while (desplazando)
               if (j < 1) then
                  desplazando = .false.
               else if (copia(j) <= clave) then
                  desplazando = .false.
               else
                  copia(j + 1) = copia(j)
                  j = j - 1
               end if
            end do

            copia(j + 1) = clave
         end do

         if (mod(n, 2) == 1) then
            central = copia((n + 1) / 2)
         else
            central = (copia(n / 2) + copia(n / 2 + 1)) / 2.0_rk
         end if

      end if

   end function mediana

   ! --------------------------------------------------------------------------
   ! desviacion_estandar
   !
   ! Propósito:
   !   Desviación estándar muestral:
   !     s = raíz( suma (x_i - media)² / (n - 1) )
   !   Se divide entre n - 1 (corrección de Bessel) porque las repeticiones
   !   son una muestra de todas las ejecuciones posibles y la media se estima
   !   con los mismos datos. Se calcula en dos pasadas (primero la media,
   !   luego las diferencias) en lugar de con suma(x²) - n media², que resta
   !   números casi iguales cuando la dispersión es pequeña frente a la
   !   media, como ocurre con tiempos parecidos entre sí.
   !
   ! Entradas:
   !   valores : arreglo de mediciones.
   !
   ! Salida:
   !   desviacion : desviación estándar muestral; 0 si hay menos de dos
   !                valores (con uno solo no hay dispersión que estimar y
   !                n - 1 sería 0).
   ! --------------------------------------------------------------------------
   pure function desviacion_estandar(valores) result(desviacion)
      real(rk), intent(in) :: valores(:)
      real(rk) :: desviacion

      real(rk) :: promedio
      integer :: n

      n = size(valores)
      desviacion = 0.0_rk

      if (n > 1) then
         promedio = media(valores)
         desviacion = sqrt(sum((valores - promedio)**2) / real(n - 1, rk))
      end if

   end function desviacion_estandar

end module estadisticas

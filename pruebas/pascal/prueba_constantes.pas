{ =============================================================================
  Archivo : prueba_constantes.pas
  Proyecto: Simulacion de caida amortiguada (pruebas de la implementacion en
            Free Pascal)

  Proposito:
    Comprobar que las constantes y los valores por defecto del codigo
    coinciden con los datos del enunciado y del diseno, escritos aqui como
    literales (modelo-matematico.md secciones 3 y 7; disenno-algoritmo.md
    secciones 9.2, 10.2, 10.4 y 10.6).
  ============================================================================= }
program prueba_constantes;

{$mode objfpc}{$H+}

uses
  Math,
  constantes,
  tipos,
  solucion_analitica,
  aserciones;

var
  configuracion: configuracion_numerica;
  fallos: LongInt;

begin
  SetExceptionMask([
    exInvalidOp, exDenormalized, exZeroDivide,
    exOverflow, exUnderflow, exPrecision
  ]);

  fallos := 0;
  configuracion := configuracion_por_defecto;

  { Datos del enunciado y del modelo. }
  verificar_cercano('constantes: gravedad = 9.81 m/s^2', gravedad, 9.81, 0.0, fallos);
  verificar_cercano('constantes: factor_kmh = 3.6', factor_kmh, 3.6, 0.0, fallos);
  verificar_cercano('constantes: velocidad_objetivo_kmh = 8 km/h',
                    velocidad_objetivo_kmh, 8.0, 0.0, fallos);
  verificar_cercano('constantes: velocidad_objetivo = 8 / 3.6 m/s',
                    velocidad_objetivo, Double(8.0) / Double(3.6), 0.0, fallos);
  verificar_cercano('constantes: velocidad_objetivo = 20 / 9 m/s',
                    velocidad_objetivo, Double(20.0) / Double(9.0),
                    2.0 * espaciado_double(Double(20.0) / Double(9.0)), fallos);
  verificar_cercano('constantes: tiempo_referencia = 1 s',
                    tiempo_referencia, 1.0, 0.0, fallos);

  { Parametros numericos propuestos en la seccion 9.2. }
  verificar_cercano('configuracion: paso_maximo = 0.02 s',
                    configuracion.paso_maximo, 0.02, 0.0, fallos);
  verificar_cercano('configuracion: factor_paso = 0.2',
                    configuracion.factor_paso, 0.2, 0.0, fallos);
  verificar_cercano('configuracion: tolerancia_tiempo = 1e-8 s',
                    configuracion.tolerancia_tiempo, 1.0e-8, 0.0, fallos);
  verificar_entero('configuracion: max_pasos = 10000000',
                   configuracion.max_pasos, 10000000, fallos);
  verificar_entero('configuracion: max_refinamientos = 80',
                   configuracion.max_refinamientos, 80, fallos);

  { Parametros propuestos en la seccion 10.2. }
  verificar_cercano('configuracion: tolerancia_velocidad = 1e-6 m/s',
                    configuracion.tolerancia_velocidad, 1.0e-6, 0.0, fallos);
  verificar_entero('configuracion: max_expansiones = 60',
                   configuracion.max_expansiones, 60, fallos);
  verificar_entero('configuracion: max_busqueda = 80',
                   configuracion.max_busqueda, 80, fallos);

  if fallos > 0 then
    Halt(1);
end.

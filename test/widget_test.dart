// Pruebas unitarias de las reglas académicas (no requieren Firebase).
// Ejecutar con:  flutter test
import 'package:flutter_test/flutter_test.dart';
import 'package:sga_uvc/models/asignatura.dart';
import 'package:sga_uvc/models/calificacion.dart';
import 'package:sga_uvc/models/historial_academico.dart';
import 'package:sga_uvc/models/matricula.dart';
import 'package:sga_uvc/utils/calculos_academicos.dart';
import 'package:sga_uvc/utils/constantes.dart';
import 'package:sga_uvc/utils/horarios.dart';
import 'package:sga_uvc/utils/validaciones.dart';

RegistroHistorial _registro({
  required String asignaturaId,
  required int creditos,
  required String estado,
  double? p1,
  double? p2,
  double? p3,
}) {
  final m = Matricula(
    id: 'm_$asignaturaId$estado$p1',
    estudianteId: 'e1',
    seccionId: 's1',
    asignaturaId: asignaturaId,
    periodo: 'III-2026',
    fechaMatricula: DateTime(2026),
    estado: estado,
  );
  return RegistroHistorial(
    matricula: m,
    asignatura: Asignatura(
      id: asignaturaId,
      codigo: asignaturaId,
      nombre: asignaturaId,
      descripcion: '',
      creditos: creditos,
      carreraId: 'c1',
      nivel: 1,
    ),
    calificacion: Calificacion(
      matriculaId: m.id,
      estudianteId: 'e1',
      seccionId: 's1',
      parcial1: p1,
      parcial2: p2,
      parcial3: p3,
      resultado: determinarResultado(p1, p2, p3),
    ),
  );
}

void main() {
  group('Nota final y resultado', () {
    test('Ejemplo 8.2: 25 + 28 + 35 = 88 aprobado', () {
      expect(calcularNotaFinal(25, 28, 35), 88);
      expect(determinarResultado(25, 28, 35), Resultado.aprobado);
    });
    test('Parcial pendiente produce resultado pendiente', () {
      expect(calcularNotaFinal(25, null, 35), isNull);
      expect(determinarResultado(25, null, 35), Resultado.pendiente);
    });
    test('Un cero es una nota registrada', () {
      expect(calcularNotaFinal(0, 0, 0), 0);
      expect(determinarResultado(0, 0, 0), Resultado.reprobado);
    });
    test('70 aprueba y 69.99 reprueba', () {
      expect(determinarResultado(20, 20, 30), Resultado.aprobado);
      expect(determinarResultado(20, 20, 29.99), Resultado.reprobado);
    });
  });

  group('Índice académico (ejemplo 8.3)', () {
    test('1070 / 13 = 82.31', () {
      final r = calcularResumen([
        _registro(asignaturaId: 'prg', creditos: 4, estado: EstadoMatricula.finalizada, p1: 30, p2: 25, p3: 35),
        _registro(asignaturaId: 'mat', creditos: 3, estado: EstadoMatricula.finalizada, p1: 25, p2: 25, p3: 30),
        _registro(asignaturaId: 'bd', creditos: 4, estado: EstadoMatricula.finalizada, p1: 25, p2: 25, p3: 35),
        _registro(asignaturaId: 'ing', creditos: 2, estado: EstadoMatricula.finalizada, p1: 20, p2: 20, p3: 25),
      ]);
      expect(r.indice, 82.31);
      expect(r.creditosCursados, 13);
      expect(r.creditosAprobados, 11);
      expect(r.reprobadas, 1);
    });
    test('Retiradas y en curso no cuentan; créditos aprobados sin duplicar', () {
      final r = calcularResumen([
        _registro(asignaturaId: 'prg', creditos: 4, estado: EstadoMatricula.finalizada, p1: 10, p2: 10, p3: 10),
        _registro(asignaturaId: 'prg', creditos: 4, estado: EstadoMatricula.finalizada, p1: 30, p2: 30, p3: 30),
        _registro(asignaturaId: 'red', creditos: 3, estado: EstadoMatricula.retirada),
        _registro(asignaturaId: 'bd', creditos: 4, estado: EstadoMatricula.matriculada, p1: 30, p2: 30, p3: 40),
      ]);
      // (30×4 + 90×4) / 8 = 60
      expect(r.indice, 60);
      expect(r.creditosAprobados, 4);
      expect(r.retiradas, 1);
      expect(r.enCurso, 1);
    });
  });

  group('Conflictos de horario', () {
    test('Ejemplo 12.3: 10:00-11:00 vs 10:30-11:30 el mismo día choca', () {
      expect(
        hayTraslape(
            dias1: ['Lunes', 'Miércoles'], inicio1: '10:00', fin1: '11:00',
            dias2: ['Miércoles'], inicio2: '10:30', fin2: '11:30'),
        isTrue,
      );
    });
    test('Horarios consecutivos no chocan', () {
      expect(
        hayTraslape(
            dias1: ['Lunes'], inicio1: '10:00', fin1: '11:00',
            dias2: ['Lunes'], inicio2: '11:00', fin2: '12:00'),
        isFalse,
      );
    });
    test('Días distintos no chocan', () {
      expect(
        hayTraslape(
            dias1: ['Lunes'], inicio1: '10:00', fin1: '11:00',
            dias2: ['Martes'], inicio2: '10:00', fin2: '11:00'),
        isFalse,
      );
    });
  });

  group('Validaciones', () {
    test('Parciales', () {
      expect(Validaciones.parsearParcial('', 30).$1, isNull);
      expect(Validaciones.parsearParcial('', 30).$2, isNull);
      expect(Validaciones.parsearParcial('31', 30).$2, isNotNull);
      expect(Validaciones.parsearParcial('-1', 30).$2, isNotNull);
      expect(Validaciones.parsearParcial('25,5', 30).$1, 25.5);
    });
    test('Correo y período', () {
      expect(Validaciones.correo('ana@uvc.edu'), isNull);
      expect(Validaciones.correo('ana@'), isNotNull);
      expect(Validaciones.periodo('III-2026'), isNull);
      expect(Validaciones.periodo('2026-3'), isNotNull);
    });
    test('Orden de períodos', () {
      expect(ordenarPeriodosDesc(['I-2026', 'III-2025', 'II-2026']),
          ['II-2026', 'I-2026', 'III-2025']);
    });
  });
}

import '../utils/calculos_academicos.dart';
import '../utils/constantes.dart';
import 'asignatura.dart';
import 'calificacion.dart';
import 'carrera.dart';
import 'estudiante.dart';
import 'matricula.dart';
import 'seccion.dart';

/// Una matrícula con sus documentos relacionados (vista del historial).
class RegistroHistorial {
  final Matricula matricula;
  final Calificacion? calificacion;
  final Seccion? seccion;
  final Asignatura? asignatura;

  const RegistroHistorial({
    required this.matricula,
    this.calificacion,
    this.seccion,
    this.asignatura,
  });

  int get creditos => asignatura?.creditos ?? 0;
  bool get esDefinitivo => matricula.estado == EstadoMatricula.finalizada;
  String get nombreAsignatura => asignatura?.nombre ?? '(asignatura no encontrada)';

  /// Resultado a mostrar: retirada, pendiente, aprobado o reprobado.
  String get resultado {
    if (matricula.estado == EstadoMatricula.retirada) return Resultado.retirada;
    return calificacion?.resultadoCalculado ?? Resultado.pendiente;
  }
}

/// Historial académico completo de un estudiante (Proceso 5).
class HistorialAcademico {
  final Estudiante estudiante;
  final Carrera? carrera;
  final List<RegistroHistorial> registros;
  final ResumenAcademico resumen;

  HistorialAcademico({
    required this.estudiante,
    required this.carrera,
    required this.registros,
  }) : resumen = calcularResumen(registros);

  factory HistorialAcademico.construir({
    required Estudiante estudiante,
    required Map<String, Carrera> carreras,
    required Iterable<Matricula> matriculas,
    required Map<String, Calificacion> calificaciones,
    required Map<String, Seccion> secciones,
    required Map<String, Asignatura> asignaturas,
  }) {
    final regs = matriculas
        .where((m) => m.estudianteId == estudiante.id)
        .map((m) => RegistroHistorial(
              matricula: m,
              calificacion: calificaciones[m.id],
              seccion: secciones[m.seccionId],
              asignatura: asignaturas[m.asignaturaId],
            ))
        .toList();
    return HistorialAcademico(
      estudiante: estudiante,
      carrera: carreras[estudiante.carreraId],
      registros: regs,
    );
  }

  /// Períodos del más reciente al más antiguo.
  List<String> get periodos =>
      ordenarPeriodosDesc(registros.map((r) => r.matricula.periodo));

  List<RegistroHistorial> delPeriodo(String periodo) {
    final l = registros.where((r) => r.matricula.periodo == periodo).toList();
    l.sort((a, b) => a.nombreAsignatura.compareTo(b.nombreAsignatura));
    return l;
  }

  List<RegistroHistorial> porResultado(String resultado) =>
      registros.where((r) => r.resultado == resultado).toList();
}

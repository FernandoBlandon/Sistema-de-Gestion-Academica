import '../models/calificacion.dart';
import '../models/historial_academico.dart';
import '../models/matricula.dart';
import 'constantes.dart';

/// Cálculos automáticos (sección 8.1 de los lineamientos).

double redondear2(double v) => (v * 100).roundToDouble() / 100;

double promedio(Iterable<double> valores) {
  if (valores.isEmpty) return 0;
  return valores.reduce((a, b) => a + b) / valores.length;
}

double porcentaje(num parte, num total) => total == 0 ? 0 : parte / total * 100;

/// Nota final = P1 + P2 + P3, solo cuando los tres parciales están completos.
double? calcularNotaFinal(double? p1, double? p2, double? p3) {
  if (p1 == null || p2 == null || p3 == null) return null;
  return redondear2(p1 + p2 + p3);
}

/// Pendiente / aprobado (>= 70) / reprobado (< 70).
String determinarResultado(double? p1, double? p2, double? p3) {
  final nf = calcularNotaFinal(p1, p2, p3);
  if (nf == null) return Resultado.pendiente;
  return nf >= ReglasNotas.notaAprobacion
      ? Resultado.aprobado
      : Resultado.reprobado;
}

/// Ordena períodos tipo "III-2026" cronológicamente.
int _clavePeriodo(String p) {
  const romanos = {'I': 1, 'II': 2, 'III': 3, 'IV': 4};
  final partes = p.split('-');
  if (partes.length != 2) return 0;
  final anio = int.tryParse(partes[1]) ?? 0;
  return anio * 10 + (romanos[partes[0]] ?? 0);
}

int compararPeriodos(String a, String b) {
  final r = _clavePeriodo(a).compareTo(_clavePeriodo(b));
  return r != 0 ? r : a.compareTo(b);
}

/// Lista de períodos del más reciente al más antiguo.
List<String> ordenarPeriodosDesc(Iterable<String> periodos) {
  final l = periodos.where((p) => p.isNotEmpty).toSet().toList();
  l.sort((a, b) => compararPeriodos(b, a));
  return l;
}

// ---------------------------------------------------------------------------
// Índice académico y resumen del estudiante
// ---------------------------------------------------------------------------

class ResumenAcademico {
  final double indice; // Σ(nota × créditos) / Σ créditos cursados finalizados
  final int creditosAprobados; // asignaturas distintas aprobadas y finalizadas
  final int creditosCursados; // créditos de intentos finalizados
  final int aprobadas;
  final int reprobadas;
  final int retiradas;
  final int enCurso;
  final bool tieneIndice;

  const ResumenAcademico({
    required this.indice,
    required this.creditosAprobados,
    required this.creditosCursados,
    required this.aprobadas,
    required this.reprobadas,
    required this.retiradas,
    required this.enCurso,
    required this.tieneIndice,
  });
}

ResumenAcademico calcularResumen(List<RegistroHistorial> registros) {
  double sumaPonderada = 0;
  int creditosCursados = 0;
  int aprobadas = 0, reprobadas = 0, retiradas = 0, enCurso = 0;
  final creditosPorAsignaturaAprobada = <String, int>{};

  for (final r in registros) {
    final estado = r.matricula.estado;
    if (estado == EstadoMatricula.retirada) {
      retiradas++;
      continue;
    }
    if (estado == EstadoMatricula.matriculada) {
      enCurso++;
      continue;
    }
    // Finalizada: cada intento cuenta para el índice.
    final nf = r.calificacion?.notaFinalCalculada;
    if (nf == null) continue;
    sumaPonderada += nf * r.creditos;
    creditosCursados += r.creditos;
    if (nf >= ReglasNotas.notaAprobacion) {
      aprobadas++;
      // Los créditos de una misma asignatura se cuentan una sola vez.
      creditosPorAsignaturaAprobada[r.matricula.asignaturaId] = r.creditos;
    } else {
      reprobadas++;
    }
  }

  final creditosAprobados =
      creditosPorAsignaturaAprobada.values.fold<int>(0, (a, b) => a + b);

  return ResumenAcademico(
    indice: creditosCursados == 0
        ? 0
        : redondear2(sumaPonderada / creditosCursados),
    creditosAprobados: creditosAprobados,
    creditosCursados: creditosCursados,
    aprobadas: aprobadas,
    reprobadas: reprobadas,
    retiradas: retiradas,
    enCurso: enCurso,
    tieneIndice: creditosCursados > 0,
  );
}

/// Clasificación del índice académico para reportes.
String clasificarIndice(double indice) {
  if (indice >= 90) return 'Excelencia académica (90–100)';
  if (indice >= 80) return 'Muy bueno (80–89.99)';
  if (indice >= 70) return 'Bueno (70–79.99)';
  return 'Bajo rendimiento (< 70)';
}

const categoriasIndice = [
  'Excelencia académica (90–100)',
  'Muy bueno (80–89.99)',
  'Bueno (70–79.99)',
  'Bajo rendimiento (< 70)',
];

// ---------------------------------------------------------------------------
// Estadísticas de una sección
// ---------------------------------------------------------------------------

class EstadisticasSeccion {
  final int total;
  final int activos;
  final int retirados;
  final int aprobados;
  final int reprobados;
  final int pendientes;
  final double promedio;
  final double porcentajeAprobacion;

  const EstadisticasSeccion({
    required this.total,
    required this.activos,
    required this.retirados,
    required this.aprobados,
    required this.reprobados,
    required this.pendientes,
    required this.promedio,
    required this.porcentajeAprobacion,
  });
}

/// Promedio = Σ notas finales completas / estudiantes no retirados con notas completas.
/// % aprobación = aprobados / estudiantes con resultado (aprobado o reprobado) × 100.
EstadisticasSeccion calcularEstadisticasSeccion(
  List<Matricula> matriculas,
  Map<String, Calificacion> calificacionesPorMatricula,
) {
  final noRetiradas =
      matriculas.where((m) => m.estado != EstadoMatricula.retirada).toList();
  final notas = <double>[];
  int ap = 0, rep = 0, pen = 0;
  for (final m in noRetiradas) {
    final c = calificacionesPorMatricula[m.id];
    final res = c?.resultadoCalculado ?? Resultado.pendiente;
    if (res == Resultado.aprobado) {
      ap++;
    } else if (res == Resultado.reprobado) {
      rep++;
    } else {
      pen++;
    }
    final nf = c?.notaFinalCalculada;
    if (nf != null) notas.add(nf);
  }
  return EstadisticasSeccion(
    total: matriculas.length,
    activos: noRetiradas.length,
    retirados: matriculas.length - noRetiradas.length,
    aprobados: ap,
    reprobados: rep,
    pendientes: pen,
    promedio: redondear2(promedio(notas)),
    porcentajeAprobacion: redondear2(porcentaje(ap, ap + rep)),
  );
}

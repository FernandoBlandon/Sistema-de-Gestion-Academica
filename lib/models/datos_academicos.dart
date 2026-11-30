import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/calculos_academicos.dart';
import '../utils/constantes.dart';
import 'asignatura.dart';
import 'calificacion.dart';
import 'carrera.dart';
import 'estudiante.dart';
import 'historial_academico.dart';
import 'matricula.dart';
import 'seccion.dart';

class IndicadoresDashboard {
  final int carrerasActivas;
  final int estudiantesActivos;
  final int asignaturasActivas;
  final int seccionesAbiertas;
  final int matriculasActivas;
  final int estudiantesMatriculados;
  final int cuposDisponibles;
  final int aprobadasFinalizadas;
  final int reprobadasFinalizadas;
  final double promedioDefinitivo;
  final int notasDefinitivas;
  final double promedioProvisional;
  final int notasProvisionales;

  const IndicadoresDashboard({
    required this.carrerasActivas,
    required this.estudiantesActivos,
    required this.asignaturasActivas,
    required this.seccionesAbiertas,
    required this.matriculasActivas,
    required this.estudiantesMatriculados,
    required this.cuposDisponibles,
    required this.aprobadasFinalizadas,
    required this.reprobadasFinalizadas,
    required this.promedioDefinitivo,
    required this.notasDefinitivas,
    required this.promedioProvisional,
    required this.notasProvisionales,
  });
}

class FilaEstudiantesCarrera {
  final Carrera carrera;
  final int activos;
  final int inactivos;
  const FilaEstudiantesCarrera(this.carrera, this.activos, this.inactivos);
  int get total => activos + inactivos;
}

class FilaMatriculasPeriodo {
  final String periodo;
  final int activas;
  final int retiradas;
  final int finalizadas;
  const FilaMatriculasPeriodo(
      this.periodo, this.activas, this.retiradas, this.finalizadas);
  int get total => activas + retiradas + finalizadas;
}

class FilaRendimientoAsignatura {
  final Asignatura asignatura;
  final double promedio;
  final int conNota;
  final int aprobados;
  final int reprobados;
  final int pendientes;
  final bool incluyeProvisionales;
  const FilaRendimientoAsignatura({
    required this.asignatura,
    required this.promedio,
    required this.conNota,
    required this.aprobados,
    required this.reprobados,
    required this.pendientes,
    required this.incluyeProvisionales,
  });
  double get porcentajeAprobacion => porcentaje(aprobados, aprobados + reprobados);
}

class FilaIndiceEstudiante {
  final Estudiante estudiante;
  final Carrera? carrera;
  final ResumenAcademico resumen;
  const FilaIndiceEstudiante(this.estudiante, this.carrera, this.resumen);
}

/// Instantánea en memoria de las seis colecciones. Se reconstruye cada vez
/// que Firestore notifica un cambio (snapshots), por lo que el Dashboard y
/// los reportes siempre reflejan los datos actuales.
class DatosAcademicos {
  final List<Carrera> carreras;
  final List<Estudiante> estudiantes;
  final List<Asignatura> asignaturas;
  final List<Seccion> secciones;
  final List<Matricula> matriculas;
  final List<Calificacion> calificaciones;

  late final Map<String, Carrera> carrerasPorId = {
    for (final c in carreras) c.id: c
  };
  late final Map<String, Estudiante> estudiantesPorId = {
    for (final e in estudiantes) e.id: e
  };
  late final Map<String, Asignatura> asignaturasPorId = {
    for (final a in asignaturas) a.id: a
  };
  late final Map<String, Seccion> seccionesPorId = {
    for (final s in secciones) s.id: s
  };
  late final Map<String, Calificacion> calificacionesPorMatricula = {
    for (final c in calificaciones) c.matriculaId: c
  };

  DatosAcademicos({
    required this.carreras,
    required this.estudiantes,
    required this.asignaturas,
    required this.secciones,
    required this.matriculas,
    required this.calificaciones,
  });

  /// El orden de los snapshots debe ser: carreras, estudiantes, asignaturas,
  /// secciones, matriculas, calificaciones.
  factory DatosAcademicos.desdeSnapshots(
      List<QuerySnapshot<Map<String, dynamic>>> s) {
    return DatosAcademicos(
      carreras: s[0].docs.map(Carrera.fromDoc).toList()
        ..sort((a, b) => a.nombre.compareTo(b.nombre)),
      estudiantes: s[1].docs.map(Estudiante.fromDoc).toList()
        ..sort((a, b) => a.apellidos.compareTo(b.apellidos)),
      asignaturas: s[2].docs.map(Asignatura.fromDoc).toList()
        ..sort((a, b) => a.nombre.compareTo(b.nombre)),
      secciones: s[3].docs.map(Seccion.fromDoc).toList()
        ..sort((a, b) => a.codigo.compareTo(b.codigo)),
      matriculas: s[4].docs.map(Matricula.fromDoc).toList(),
      calificaciones: s[5].docs.map(Calificacion.fromDoc).toList(),
    );
  }

  bool get vacio =>
      carreras.isEmpty && estudiantes.isEmpty && asignaturas.isEmpty;

  List<String> get periodos => ordenarPeriodosDesc([
        ...secciones.map((s) => s.periodo),
        ...matriculas.map((m) => m.periodo),
      ]);

  // ------------------------------------------------------------- Dashboard
  IndicadoresDashboard indicadores(String? periodo) {
    bool enPeriodo(String p) => periodo == null || p == periodo;

    final secPeriodo = secciones.where((s) => enPeriodo(s.periodo));
    final abiertas = secPeriodo.where((s) => s.estado == EstadoSeccion.abierta);
    final matPeriodo = matriculas.where((m) => enPeriodo(m.periodo)).toList();
    final activas =
        matPeriodo.where((m) => m.estado == EstadoMatricula.matriculada);
    final noRetiradas =
        matPeriodo.where((m) => m.estado != EstadoMatricula.retirada);
    final finalizadas =
        matPeriodo.where((m) => m.estado == EstadoMatricula.finalizada);

    int ap = 0, rep = 0;
    final notasDef = <double>[];
    for (final m in finalizadas) {
      final nf = calificacionesPorMatricula[m.id]?.notaFinalCalculada;
      if (nf == null) continue;
      notasDef.add(nf);
      if (nf >= ReglasNotas.notaAprobacion) {
        ap++;
      } else {
        rep++;
      }
    }
    final notasProv = <double>[];
    for (final m in activas) {
      final nf = calificacionesPorMatricula[m.id]?.notaFinalCalculada;
      if (nf != null) notasProv.add(nf);
    }

    return IndicadoresDashboard(
      carrerasActivas: carreras.where((c) => c.activo).length,
      estudiantesActivos: estudiantes.where((e) => e.activo).length,
      asignaturasActivas: asignaturas.where((a) => a.activo).length,
      seccionesAbiertas: abiertas.length,
      matriculasActivas: activas.length,
      estudiantesMatriculados: noRetiradas.map((m) => m.estudianteId).toSet().length,
      cuposDisponibles: abiertas.fold<int>(0, (a, s) => a + s.cupoDisponible),
      aprobadasFinalizadas: ap,
      reprobadasFinalizadas: rep,
      promedioDefinitivo: redondear2(promedio(notasDef)),
      notasDefinitivas: notasDef.length,
      promedioProvisional: redondear2(promedio(notasProv)),
      notasProvisionales: notasProv.length,
    );
  }

  // ------------------------------------------------------------- Reportes
  List<FilaEstudiantesCarrera> estudiantesPorCarrera() => carreras.map((c) {
        final est = estudiantes.where((e) => e.carreraId == c.id);
        final act = est.where((e) => e.activo).length;
        return FilaEstudiantesCarrera(c, act, est.length - act);
      }).toList();

  List<FilaMatriculasPeriodo> matriculasPorPeriodo() => periodos.map((p) {
        final m = matriculas.where((x) => x.periodo == p);
        int cuenta(String e) => m.where((x) => x.estado == e).length;
        return FilaMatriculasPeriodo(
          p,
          cuenta(EstadoMatricula.matriculada),
          cuenta(EstadoMatricula.retirada),
          cuenta(EstadoMatricula.finalizada),
        );
      }).toList();

  List<Seccion> seccionesDelPeriodo(String? periodo) => secciones
      .where((s) => periodo == null || s.periodo == periodo)
      .toList();

  List<FilaRendimientoAsignatura> rendimientoPorAsignatura(
    String? periodo, {
    required bool soloDefinitivos,
  }) {
    final filas = <FilaRendimientoAsignatura>[];
    for (final a in asignaturas) {
      final mats = matriculas.where((m) =>
          m.asignaturaId == a.id &&
          (periodo == null || m.periodo == periodo) &&
          (soloDefinitivos
              ? m.estado == EstadoMatricula.finalizada
              : m.estado != EstadoMatricula.retirada));
      if (mats.isEmpty) continue;
      final notas = <double>[];
      int ap = 0, rep = 0, pen = 0;
      bool provisional = false;
      for (final m in mats) {
        final c = calificacionesPorMatricula[m.id];
        final res = c?.resultadoCalculado ?? Resultado.pendiente;
        if (res == Resultado.pendiente) {
          pen++;
          continue;
        }
        if (m.estado != EstadoMatricula.finalizada) provisional = true;
        notas.add(c!.notaFinalCalculada!);
        if (res == Resultado.aprobado) {
          ap++;
        } else {
          rep++;
        }
      }
      filas.add(FilaRendimientoAsignatura(
        asignatura: a,
        promedio: redondear2(promedio(notas)),
        conNota: notas.length,
        aprobados: ap,
        reprobados: rep,
        pendientes: pen,
        incluyeProvisionales: provisional,
      ));
    }
    filas.sort((x, y) => y.promedio.compareTo(x.promedio));
    return filas;
  }

  HistorialAcademico? historialDe(String estudianteId) {
    final e = estudiantesPorId[estudianteId];
    if (e == null) return null;
    return HistorialAcademico.construir(
      estudiante: e,
      carreras: carrerasPorId,
      matriculas: matriculas,
      calificaciones: calificacionesPorMatricula,
      secciones: seccionesPorId,
      asignaturas: asignaturasPorId,
    );
  }

  /// Índice académico definitivo de cada estudiante con matrículas finalizadas.
  List<FilaIndiceEstudiante> clasificacionPorIndice() {
    final filas = <FilaIndiceEstudiante>[];
    for (final e in estudiantes) {
      final h = historialDe(e.id);
      if (h == null || !h.resumen.tieneIndice) continue;
      filas.add(FilaIndiceEstudiante(e, h.carrera, h.resumen));
    }
    filas.sort((a, b) => b.resumen.indice.compareTo(a.resumen.indice));
    return filas;
  }
}

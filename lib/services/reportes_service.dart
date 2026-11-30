import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/asignatura.dart';
import '../models/calificacion.dart';
import '../models/carrera.dart';
import '../models/datos_academicos.dart';
import '../models/estudiante.dart';
import '../models/historial_academico.dart';
import '../models/matricula.dart';
import '../models/seccion.dart';
import '../utils/constantes.dart';
import '../utils/streams.dart';

/// Servicio de consultas combinadas para el Dashboard, reportes e historial.
class ReportesService {
  final FirebaseFirestore _db;
  ReportesService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  /// Las seis colecciones en tiempo real (Dashboard y reportes).
  Stream<DatosAcademicos> streamDatos() => combinarConsultas([
        _db.collection(Colecciones.carreras),
        _db.collection(Colecciones.estudiantes),
        _db.collection(Colecciones.asignaturas),
        _db.collection(Colecciones.secciones),
        _db.collection(Colecciones.matriculas),
        _db.collection(Colecciones.calificaciones),
      ]).map(DatosAcademicos.desdeSnapshots);

  /// PROCESO 5: Historial académico de un estudiante. Consulta filtrada por
  /// estudiante en matriculas y calificaciones, más los catálogos relacionados.
  Stream<HistorialAcademico?> streamHistorial(String estudianteId) =>
      combinarConsultas([
        _db
            .collection(Colecciones.estudiantes)
            .where(FieldPath.documentId, isEqualTo: estudianteId),
        _db.collection(Colecciones.carreras),
        _db
            .collection(Colecciones.matriculas)
            .where('estudianteId', isEqualTo: estudianteId),
        _db
            .collection(Colecciones.calificaciones)
            .where('estudianteId', isEqualTo: estudianteId),
        _db.collection(Colecciones.secciones),
        _db.collection(Colecciones.asignaturas),
      ]).map((s) {
        if (s[0].docs.isEmpty) return null;
        final est = Estudiante.fromDoc(s[0].docs.first);
        final cals = s[3].docs.map(Calificacion.fromDoc);
        return HistorialAcademico.construir(
          estudiante: est,
          carreras: {for (final d in s[1].docs) d.id: Carrera.fromDoc(d)},
          matriculas: s[2].docs.map(Matricula.fromDoc).toList(),
          calificaciones: {for (final c in cals) c.matriculaId: c},
          secciones: {for (final d in s[4].docs) d.id: Seccion.fromDoc(d)},
          asignaturas: {for (final d in s[5].docs) d.id: Asignatura.fromDoc(d)},
        );
      });
}

import 'package:cloud_firestore/cloud_firestore.dart';

import 'conversion.dart';

/// Colección: matriculas
/// El identificador del documento es determinista:
///   {estudianteId}_{asignaturaId}_{periodo}
/// lo que impide matricular la misma asignatura dos veces en un período.
class Matricula {
  final String id;
  final String estudianteId;
  final String seccionId;
  final String asignaturaId;
  final String periodo;
  final DateTime fechaMatricula;
  final DateTime? fechaRetiro;
  final String estado;
  final String observaciones;

  const Matricula({
    this.id = '',
    required this.estudianteId,
    required this.seccionId,
    required this.asignaturaId,
    required this.periodo,
    required this.fechaMatricula,
    this.fechaRetiro,
    required this.estado,
    this.observaciones = '',
  });

  factory Matricula.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    return Matricula(
      id: doc.id,
      estudianteId: aTexto(d['estudianteId']),
      seccionId: aTexto(d['seccionId']),
      asignaturaId: aTexto(d['asignaturaId']),
      periodo: aTexto(d['periodo']),
      fechaMatricula: aFecha(d['fechaMatricula']) ?? DateTime(2000),
      fechaRetiro: aFecha(d['fechaRetiro']),
      estado: aTexto(d['estado']),
      observaciones: aTexto(d['observaciones']),
    );
  }

  Map<String, dynamic> toMap() => {
        'estudianteId': estudianteId,
        'seccionId': seccionId,
        'asignaturaId': asignaturaId,
        'periodo': periodo,
        'fechaMatricula': Timestamp.fromDate(fechaMatricula),
        'fechaRetiro':
            fechaRetiro == null ? null : Timestamp.fromDate(fechaRetiro!),
        'estado': estado,
        'observaciones': observaciones,
      };
}

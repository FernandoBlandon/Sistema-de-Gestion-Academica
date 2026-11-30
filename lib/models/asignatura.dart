import 'package:cloud_firestore/cloud_firestore.dart';

import 'conversion.dart';

/// Colección: asignaturas
class Asignatura {
  final String id;
  final String codigo;
  final String nombre;
  final String descripcion;
  final int creditos;
  final String carreraId;
  final int nivel;
  final bool activo;

  const Asignatura({
    this.id = '',
    required this.codigo,
    required this.nombre,
    required this.descripcion,
    required this.creditos,
    required this.carreraId,
    required this.nivel,
    this.activo = true,
  });

  factory Asignatura.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    return Asignatura(
      id: doc.id,
      codigo: aTexto(d['codigo']),
      nombre: aTexto(d['nombre']),
      descripcion: aTexto(d['descripcion']),
      creditos: aEntero(d['creditos']),
      carreraId: aTexto(d['carreraId']),
      nivel: aEntero(d['nivel']),
      activo: aBool(d['activo'], porDefecto: true),
    );
  }

  Map<String, dynamic> toMap() => {
        'codigo': codigo,
        'nombre': nombre,
        'descripcion': descripcion,
        'creditos': creditos,
        'carreraId': carreraId,
        'nivel': nivel,
        'activo': activo,
      };
}

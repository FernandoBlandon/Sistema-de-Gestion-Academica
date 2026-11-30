import 'package:cloud_firestore/cloud_firestore.dart';

import 'conversion.dart';

/// Colección: carreras
class Carrera {
  final String id;
  final String codigo;
  final String nombre;
  final String descripcion;
  final int duracionAnios;
  final bool activo;

  const Carrera({
    this.id = '',
    required this.codigo,
    required this.nombre,
    required this.descripcion,
    required this.duracionAnios,
    this.activo = true,
  });

  factory Carrera.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    return Carrera(
      id: doc.id,
      codigo: aTexto(d['codigo']),
      nombre: aTexto(d['nombre']),
      descripcion: aTexto(d['descripcion']),
      duracionAnios: aEntero(d['duracionAnios']),
      activo: aBool(d['activo'], porDefecto: true),
    );
  }

  Map<String, dynamic> toMap() => {
        'codigo': codigo,
        'nombre': nombre,
        'descripcion': descripcion,
        'duracionAnios': duracionAnios,
        'activo': activo,
      };
}

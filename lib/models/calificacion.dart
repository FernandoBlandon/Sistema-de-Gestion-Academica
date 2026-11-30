import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/calculos_academicos.dart';
import '../utils/constantes.dart';
import 'conversion.dart';

/// Colección: calificaciones
/// El id del documento es el mismo id de la matrícula (relación uno a uno).
/// Un parcial null significa "pendiente"; un 0 es una nota registrada.
class Calificacion {
  final String id;
  final String matriculaId;
  final String estudianteId;
  final String seccionId;
  final double? parcial1;
  final double? parcial2;
  final double? parcial3;
  final double? notaFinal;
  final String resultado;
  final DateTime? fechaActualizacion;
  final String observaciones;

  const Calificacion({
    this.id = '',
    required this.matriculaId,
    required this.estudianteId,
    required this.seccionId,
    this.parcial1,
    this.parcial2,
    this.parcial3,
    this.notaFinal,
    required this.resultado,
    this.fechaActualizacion,
    this.observaciones = '',
  });

  bool get completa => parcial1 != null && parcial2 != null && parcial3 != null;

  bool get tieneAlgunaNota =>
      parcial1 != null || parcial2 != null || parcial3 != null;

  /// Nota final recalculada a partir de los parciales (no confía en el campo guardado).
  double? get notaFinalCalculada => calcularNotaFinal(parcial1, parcial2, parcial3);

  /// Resultado recalculado a partir de los parciales.
  String get resultadoCalculado =>
      determinarResultado(parcial1, parcial2, parcial3);

  factory Calificacion.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    return Calificacion(
      id: doc.id,
      matriculaId: aTexto(d['matriculaId']).isEmpty
          ? doc.id
          : aTexto(d['matriculaId']),
      estudianteId: aTexto(d['estudianteId']),
      seccionId: aTexto(d['seccionId']),
      parcial1: aDoble(d['parcial1']),
      parcial2: aDoble(d['parcial2']),
      parcial3: aDoble(d['parcial3']),
      notaFinal: aDoble(d['notaFinal']),
      resultado: aTexto(d['resultado']).isEmpty
          ? Resultado.pendiente
          : aTexto(d['resultado']),
      fechaActualizacion: aFecha(d['fechaActualizacion']),
      observaciones: aTexto(d['observaciones']),
    );
  }

  /// Documento inicial creado junto con la matrícula (parciales pendientes).
  static Map<String, dynamic> inicial({
    required String matriculaId,
    required String estudianteId,
    required String seccionId,
    required Timestamp fecha,
  }) =>
      {
        'matriculaId': matriculaId,
        'estudianteId': estudianteId,
        'seccionId': seccionId,
        'parcial1': null,
        'parcial2': null,
        'parcial3': null,
        'notaFinal': null,
        'resultado': Resultado.pendiente,
        'fechaActualizacion': fecha,
        'observaciones': '',
      };
}

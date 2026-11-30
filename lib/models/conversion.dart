import 'package:cloud_firestore/cloud_firestore.dart';

/// Funciones auxiliares para leer de forma segura los campos de Firestore.
String aTexto(dynamic v) => v == null ? '' : v.toString();

int aEntero(dynamic v) {
  if (v is num) return v.toInt();
  return int.tryParse('$v') ?? 0;
}

double? aDoble(dynamic v) => v is num ? v.toDouble() : null;

bool aBool(dynamic v, {bool porDefecto = false}) => v is bool ? v : porDefecto;

DateTime? aFecha(dynamic v) {
  if (v is Timestamp) return v.toDate();
  if (v is DateTime) return v;
  return null;
}

List<String> aListaTexto(dynamic v) =>
    v is List ? v.map((e) => e.toString()).toList() : <String>[];

Map<String, dynamic> aMapa(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

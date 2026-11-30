import 'package:flutter/material.dart';

String _dos(int n) => n.toString().padLeft(2, '0');

/// Número con dos decimales (promedios, índices, porcentajes).
String formatoDecimal(num? valor) => (valor ?? 0).toStringAsFixed(2);

/// Nota parcial o final. Null = pendiente.
String formatoNota(double? valor) {
  if (valor == null) return '—';
  if (valor == valor.roundToDouble()) return valor.toStringAsFixed(0);
  return valor.toStringAsFixed(2);
}

String formatoFecha(DateTime? d) =>
    d == null ? '—' : '${_dos(d.day)}/${_dos(d.month)}/${d.year}';

String formatoFechaHora(DateTime? d) =>
    d == null ? '—' : '${formatoFecha(d)} ${_dos(d.hour)}:${_dos(d.minute)}';

String horaDeTimeOfDay(TimeOfDay t) => '${_dos(t.hour)}:${_dos(t.minute)}';

TimeOfDay? timeOfDayDeTexto(String texto) {
  final p = texto.split(':');
  if (p.length != 2) return null;
  final h = int.tryParse(p[0]);
  final m = int.tryParse(p[1]);
  if (h == null || m == null) return null;
  return TimeOfDay(hour: h, minute: m);
}

String capitalizar(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

String sinAcentos(String s) {
  const con = 'áéíóúÁÉÍÓÚñÑüÜ';
  const sin = 'aeiouAEIOUnNuU';
  final b = StringBuffer();
  for (final ch in s.split('')) {
    final i = con.indexOf(ch);
    b.write(i >= 0 ? sin[i] : ch);
  }
  return b.toString();
}

/// Normaliza un texto para búsquedas (minúsculas y sin acentos).
String normalizar(String s) => sinAcentos(s.toLowerCase().trim());

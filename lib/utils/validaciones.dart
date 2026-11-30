/// Validaciones de formularios (sección 12 de los lineamientos).
class Validaciones {
  static String? requerido(String? v, [String campo = 'Este campo']) {
    if (v == null || v.trim().isEmpty) return '$campo es obligatorio.';
    return null;
  }

  static String? correo(String? v) {
    final r = requerido(v, 'El correo');
    if (r != null) return r;
    final ok = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$').hasMatch(v!.trim());
    return ok ? null : 'El formato del correo no es válido.';
  }

  static String? telefono(String? v) {
    final r = requerido(v, 'El teléfono');
    if (r != null) return r;
    final ok = RegExp(r'^[0-9+\-\s()]{7,20}$').hasMatch(v!.trim());
    return ok ? null : 'Teléfono no válido (solo dígitos, espacios, + o -).';
  }

  static String? codigo(String? v, [String campo = 'El código']) {
    final r = requerido(v, campo);
    if (r != null) return r;
    final ok = RegExp(r'^[A-Za-z0-9_-]{2,20}$').hasMatch(v!.trim());
    return ok ? null : '$campo debe tener 2 a 20 letras, números, - o _.';
  }

  static String? enteroPositivo(String? v, String campo) {
    final r = requerido(v, campo);
    if (r != null) return r;
    final n = int.tryParse(v!.trim());
    if (n == null) return '$campo debe ser un número entero.';
    if (n <= 0) return '$campo debe ser mayor que cero.';
    return null;
  }

  static String? enteroEnRango(String? v, String campo, int min, int max) {
    final r = requerido(v, campo);
    if (r != null) return r;
    final n = int.tryParse(v!.trim());
    if (n == null) return '$campo debe ser un número entero.';
    if (n < min || n > max) return '$campo debe estar entre $min y $max.';
    return null;
  }

  /// Formato de período académico: I-2026, II-2026, III-2026.
  static String? periodo(String? v) {
    final r = requerido(v, 'El período');
    if (r != null) return r;
    final ok = RegExp(r'^(I|II|III|IV)-\d{4}$').hasMatch(v!.trim());
    return ok ? null : 'Use el formato I-2026, II-2026 o III-2026.';
  }

  /// Convierte el texto de una nota parcial. Texto vacío = pendiente (null).
  /// Devuelve (valor, error).
  static (double?, String?) parsearParcial(String texto, double maximo) {
    final t = texto.trim().replaceAll(',', '.');
    if (t.isEmpty) return (null, null);
    final n = double.tryParse(t);
    if (n == null || n.isNaN || n.isInfinite) return (null, 'Valor no válido');
    if (n < 0) return (null, 'No puede ser negativa');
    if (n > maximo) return (null, 'Máximo ${maximo.toStringAsFixed(0)}');
    return (n, null);
  }
}

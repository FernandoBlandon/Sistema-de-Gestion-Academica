/// Error controlado de una regla de negocio. Su mensaje se muestra
/// directamente al usuario.
class ReglaNegocioException implements Exception {
  final String mensaje;
  const ReglaNegocioException(this.mensaje);

  @override
  String toString() => mensaje;
}

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/estudiante.dart';
import '../utils/constantes.dart';
import '../utils/excepciones.dart';

class EstudiantesService {
  final FirebaseFirestore _db;
  EstudiantesService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection(Colecciones.estudiantes);

  /// Consulta filtrada por carrera y/o estado (where). Sin filtros se ordena
  /// por apellidos (orderBy). Con filtros se ordena en memoria para evitar
  /// índices compuestos.
  Stream<List<Estudiante>> streamEstudiantes({String? carreraId, bool? activo}) {
    Query<Map<String, dynamic>> q = _col;
    if (carreraId != null) q = q.where('carreraId', isEqualTo: carreraId);
    if (activo != null) q = q.where('activo', isEqualTo: activo);
    if (carreraId == null && activo == null) q = q.orderBy('apellidos');
    return q.snapshots().map((s) {
      final l = s.docs.map(Estudiante.fromDoc).toList();
      l.sort((a, b) => a.apellidos.compareTo(b.apellidos));
      return l;
    });
  }

  Stream<Estudiante?> streamEstudiante(String id) => _col
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? Estudiante.fromDoc(d) : null);

  Future<bool> tieneHistorial(String estudianteId) async {
    final q = await _db
        .collection(Colecciones.matriculas)
        .where('estudianteId', isEqualTo: estudianteId)
        .limit(1)
        .get();
    return q.docs.isNotEmpty;
  }

  Future<void> _verificarCuentaUnica(String cuenta, {String? excluirId}) async {
    final q = await _col.where('numeroCuenta', isEqualTo: cuenta).get();
    if (q.docs.any((d) => d.id != excluirId)) {
      throw ReglaNegocioException(
          'Ya existe un estudiante con el número de cuenta $cuenta.');
    }
  }

  Future<void> _verificarCarreraActiva(String carreraId) async {
    final c = await _db.collection(Colecciones.carreras).doc(carreraId).get();
    if (!c.exists) {
      throw const ReglaNegocioException('La carrera seleccionada no existe.');
    }
    if (c.data()?['activo'] != true) {
      throw const ReglaNegocioException(
          'La carrera seleccionada está inactiva y no admite nuevos estudiantes.');
    }
  }

  Future<void> guardar(Estudiante e) async {
    final esNuevo = e.id.isEmpty;
    await _verificarCuentaUnica(e.numeroCuenta, excluirId: esNuevo ? null : e.id);

    if (esNuevo) {
      await _verificarCarreraActiva(e.carreraId);
      await _col.add({
        ...e.toMap(),
        'asignaturasAprobadas': <String>[],
        'horarioPeriodos': <String, dynamic>{},
      });
      return;
    }

    final actual = await _col.doc(e.id).get();
    if (!actual.exists) {
      throw const ReglaNegocioException('El estudiante ya no existe.');
    }
    final carreraAnterior = actual.data()?['carreraId'];
    if (carreraAnterior != e.carreraId) {
      if (await tieneHistorial(e.id)) {
        throw const ReglaNegocioException(
            'No se puede cambiar la carrera de un estudiante con historial académico.');
      }
      await _verificarCarreraActiva(e.carreraId);
    }
    await _col.doc(e.id).update(e.toMap());
  }

  Future<void> eliminar(String id) async {
    if (await tieneHistorial(id)) {
      throw const ReglaNegocioException(
          'No se puede eliminar: el estudiante tiene historial de matrículas.');
    }
    await _col.doc(id).delete();
  }

  Future<void> cambiarEstado(String id, bool activo) =>
      _col.doc(id).update({'activo': activo});
}

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/asignatura.dart';
import '../models/seccion.dart';
import '../utils/constantes.dart';
import '../utils/excepciones.dart';

class AsignaturasService {
  final FirebaseFirestore _db;
  AsignaturasService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection(Colecciones.asignaturas);

  Stream<List<Asignatura>> streamAsignaturas({
    String? carreraId,
    bool? activo,
    int? nivel,
  }) {
    Query<Map<String, dynamic>> q = _col;
    if (carreraId != null) q = q.where('carreraId', isEqualTo: carreraId);
    if (activo != null) q = q.where('activo', isEqualTo: activo);
    if (nivel != null) q = q.where('nivel', isEqualTo: nivel);
    if (carreraId == null && activo == null && nivel == null) {
      q = q.orderBy('nombre');
    }
    return q.snapshots().map((s) {
      final l = s.docs.map(Asignatura.fromDoc).toList();
      l.sort((a, b) {
        final n = a.nivel.compareTo(b.nivel);
        return n != 0 ? n : a.nombre.compareTo(b.nombre);
      });
      return l;
    });
  }

  Stream<List<Seccion>> streamSeccionesDeAsignatura(String asignaturaId) => _db
      .collection(Colecciones.secciones)
      .where('asignaturaId', isEqualTo: asignaturaId)
      .snapshots()
      .map((s) => s.docs.map(Seccion.fromDoc).toList()
        ..sort((a, b) => b.periodo.compareTo(a.periodo)));

  Future<bool> tieneMatriculas(String asignaturaId) async {
    final q = await _db
        .collection(Colecciones.matriculas)
        .where('asignaturaId', isEqualTo: asignaturaId)
        .limit(1)
        .get();
    return q.docs.isNotEmpty;
  }

  Future<bool> tieneSecciones(String asignaturaId) async {
    final q = await _db
        .collection(Colecciones.secciones)
        .where('asignaturaId', isEqualTo: asignaturaId)
        .limit(1)
        .get();
    return q.docs.isNotEmpty;
  }

  Future<void> _verificarCodigoUnico(String codigo, {String? excluirId}) async {
    final q = await _col.where('codigo', isEqualTo: codigo).get();
    if (q.docs.any((d) => d.id != excluirId)) {
      throw ReglaNegocioException(
          'Ya existe una asignatura con el código $codigo.');
    }
  }

  Future<void> guardar(Asignatura a) async {
    if (a.creditos <= 0) {
      throw const ReglaNegocioException(
          'Los créditos deben ser un entero mayor que cero.');
    }
    final esNuevo = a.id.isEmpty;
    await _verificarCodigoUnico(a.codigo, excluirId: esNuevo ? null : a.id);

    final carrera =
        await _db.collection(Colecciones.carreras).doc(a.carreraId).get();
    if (!carrera.exists) {
      throw const ReglaNegocioException('La carrera seleccionada no existe.');
    }

    if (esNuevo) {
      await _col.add(a.toMap());
      return;
    }

    final actualDoc = await _col.doc(a.id).get();
    if (!actualDoc.exists) {
      throw const ReglaNegocioException('La asignatura ya no existe.');
    }
    final actual = Asignatura.fromDoc(actualDoc);
    final cambiaCritico =
        actual.creditos != a.creditos || actual.carreraId != a.carreraId;
    if (cambiaCritico && await tieneMatriculas(a.id)) {
      throw const ReglaNegocioException(
          'No se pueden modificar los créditos ni la carrera: la asignatura tiene matrículas históricas.');
    }
    await _col.doc(a.id).update(a.toMap());
  }

  Future<void> eliminar(String id) async {
    if (await tieneSecciones(id)) {
      throw const ReglaNegocioException(
          'No se puede eliminar: la asignatura tiene secciones asociadas.');
    }
    await _col.doc(id).delete();
  }

  Future<void> cambiarEstado(String id, bool activo) =>
      _col.doc(id).update({'activo': activo});
}

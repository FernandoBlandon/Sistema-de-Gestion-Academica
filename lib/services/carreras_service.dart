import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/carrera.dart';
import '../utils/constantes.dart';
import '../utils/excepciones.dart';

class CarrerasService {
  final FirebaseFirestore _db;
  CarrerasService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection(Colecciones.carreras);

  Stream<List<Carrera>> streamCarreras({bool soloActivas = false}) {
    Query<Map<String, dynamic>> q = _col;
    if (soloActivas) {
      q = q.where('activo', isEqualTo: true);
    } else {
      q = q.orderBy('nombre');
    }
    return q.snapshots().map((s) {
      final l = s.docs.map(Carrera.fromDoc).toList();
      l.sort((a, b) => a.nombre.compareTo(b.nombre));
      return l;
    });
  }

  Future<Carrera?> obtener(String id) async {
    final d = await _col.doc(id).get();
    return d.exists ? Carrera.fromDoc(d) : null;
  }

  Future<void> _verificarCodigoUnico(String codigo, {String? excluirId}) async {
    final q = await _col.where('codigo', isEqualTo: codigo).get();
    if (q.docs.any((d) => d.id != excluirId)) {
      throw ReglaNegocioException('Ya existe una carrera con el código $codigo.');
    }
  }

  Future<void> guardar(Carrera c) async {
    if (c.duracionAnios <= 0) {
      throw const ReglaNegocioException('La duración debe ser mayor que cero.');
    }
    await _verificarCodigoUnico(c.codigo, excluirId: c.id.isEmpty ? null : c.id);
    if (c.id.isEmpty) {
      await _col.add(c.toMap());
    } else {
      await _col.doc(c.id).update(c.toMap());
    }
  }

  Future<int> contarEstudiantes(String carreraId) async {
    final r = await _db
        .collection(Colecciones.estudiantes)
        .where('carreraId', isEqualTo: carreraId)
        .count()
        .get();
    return r.count ?? 0;
  }

  Future<int> contarAsignaturas(String carreraId) async {
    final r = await _db
        .collection(Colecciones.asignaturas)
        .where('carreraId', isEqualTo: carreraId)
        .count()
        .get();
    return r.count ?? 0;
  }

  /// Solo se eliminan carreras sin estudiantes ni asignaturas asociados.
  Future<void> eliminar(String id) async {
    final est = await contarEstudiantes(id);
    final asig = await contarAsignaturas(id);
    if (est > 0 || asig > 0) {
      throw ReglaNegocioException(
          'No se puede eliminar: la carrera tiene $est estudiante(s) y $asig asignatura(s) asociados.');
    }
    await _col.doc(id).delete();
  }

  Future<void> cambiarEstado(String id, bool activo) =>
      _col.doc(id).update({'activo': activo});
}

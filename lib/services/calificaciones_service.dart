import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/calificacion.dart';
import '../models/matricula.dart';
import '../utils/calculos_academicos.dart';
import '../utils/constantes.dart';
import '../utils/excepciones.dart';

class CalificacionesService {
  final FirebaseFirestore _db;
  CalificacionesService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection(Colecciones.calificaciones);

  Stream<List<Calificacion>> streamPorSeccion(String seccionId) => _col
      .where('seccionId', isEqualTo: seccionId)
      .snapshots()
      .map((s) => s.docs.map(Calificacion.fromDoc).toList());

  Stream<List<Calificacion>> streamPorEstudiante(String estudianteId) => _col
      .where('estudianteId', isEqualTo: estudianteId)
      .snapshots()
      .map((s) => s.docs.map(Calificacion.fromDoc).toList());

  void _validarRango(double? valor, double maximo, String nombre) {
    if (valor == null) return;
    if (valor.isNaN || valor < 0 || valor > maximo) {
      throw ReglaNegocioException(
          '$nombre debe estar entre 0 y ${maximo.toStringAsFixed(0)} puntos.');
    }
  }

  /// PROCESO 3: Registro de calificaciones (transacción).
  ///
  /// Verifica en el momento de guardar que la matrícula siga activa y que la
  /// sección no esté finalizada. La nota final y el resultado se calculan
  /// automáticamente; el usuario nunca los escribe.
  Future<Calificacion> registrar({
    required String matriculaId,
    required double? parcial1,
    required double? parcial2,
    required double? parcial3,
    String? observaciones,
  }) async {
    _validarRango(parcial1, ReglasNotas.maxParcial1, 'El primer parcial');
    _validarRango(parcial2, ReglasNotas.maxParcial2, 'El segundo parcial');
    _validarRango(parcial3, ReglasNotas.maxParcial3, 'El tercer parcial');

    final matRef = _db.collection(Colecciones.matriculas).doc(matriculaId);
    final calRef = _col.doc(matriculaId);

    return _db.runTransaction<Calificacion>((tx) async {
      final mSnap = await tx.get(matRef);
      if (!mSnap.exists) {
        throw const ReglaNegocioException('La matrícula no existe.');
      }
      final m = Matricula.fromDoc(mSnap);
      if (m.estado == EstadoMatricula.retirada) {
        throw const ReglaNegocioException(
            'No se pueden registrar notas en una matrícula retirada.');
      }
      if (m.estado == EstadoMatricula.finalizada) {
        throw const ReglaNegocioException(
            'La matrícula está finalizada; sus notas son definitivas.');
      }

      final sSnap =
          await tx.get(_db.collection(Colecciones.secciones).doc(m.seccionId));
      if (!sSnap.exists) {
        throw const ReglaNegocioException('La sección no existe.');
      }
      if (sSnap.data()?['estado'] == EstadoSeccion.finalizada) {
        throw const ReglaNegocioException(
            'La sección está finalizada; no se permiten modificaciones.');
      }

      final cSnap = await tx.get(calRef);
      final anteriores = cSnap.exists ? Calificacion.fromDoc(cSnap) : null;

      final notaFinal = calcularNotaFinal(parcial1, parcial2, parcial3);
      if (notaFinal != null && notaFinal > ReglasNotas.notaMaxima) {
        throw const ReglaNegocioException('La nota final no puede superar 100.');
      }
      final resultado = determinarResultado(parcial1, parcial2, parcial3);
      final ahora = Timestamp.now();
      final obs = observaciones ?? anteriores?.observaciones ?? '';

      // El id del documento es el id de la matrícula: nunca hay duplicados.
      tx.set(calRef, {
        'matriculaId': matriculaId,
        'estudianteId': m.estudianteId,
        'seccionId': m.seccionId,
        'parcial1': parcial1,
        'parcial2': parcial2,
        'parcial3': parcial3,
        'notaFinal': notaFinal,
        'resultado': resultado,
        'fechaActualizacion': ahora,
        'observaciones': obs,
      });

      return Calificacion(
        id: matriculaId,
        matriculaId: matriculaId,
        estudianteId: m.estudianteId,
        seccionId: m.seccionId,
        parcial1: parcial1,
        parcial2: parcial2,
        parcial3: parcial3,
        notaFinal: notaFinal,
        resultado: resultado,
        fechaActualizacion: ahora.toDate(),
        observaciones: obs,
      );
    });
  }
}

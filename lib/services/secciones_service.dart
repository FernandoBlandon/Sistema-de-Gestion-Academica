import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/calificacion.dart';
import '../models/matricula.dart';
import '../models/seccion.dart';
import '../utils/constantes.dart';
import '../utils/excepciones.dart';
import '../utils/horarios.dart';

class SeccionesService {
  final FirebaseFirestore _db;
  SeccionesService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection(Colecciones.secciones);
  CollectionReference<Map<String, dynamic>> get _matriculas =>
      _db.collection(Colecciones.matriculas);
  CollectionReference<Map<String, dynamic>> get _calificaciones =>
      _db.collection(Colecciones.calificaciones);

  Stream<List<Seccion>> streamSecciones({
    String? periodo,
    String? asignaturaId,
    String? estado,
  }) {
    Query<Map<String, dynamic>> q = _col;
    if (periodo != null) q = q.where('periodo', isEqualTo: periodo);
    if (asignaturaId != null) q = q.where('asignaturaId', isEqualTo: asignaturaId);
    if (estado != null) q = q.where('estado', isEqualTo: estado);
    if (periodo == null && asignaturaId == null && estado == null) {
      q = q.orderBy('codigo');
    }
    return q.snapshots().map((s) {
      final l = s.docs.map(Seccion.fromDoc).toList();
      l.sort((a, b) => a.codigo.compareTo(b.codigo));
      return l;
    });
  }

  Stream<Seccion?> streamSeccion(String id) => _col
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? Seccion.fromDoc(d) : null);

  Future<bool> tieneMatriculas(String seccionId) async {
    final q =
        await _matriculas.where('seccionId', isEqualTo: seccionId).limit(1).get();
    return q.docs.isNotEmpty;
  }

  void _validarBasico(Seccion s) {
    if (s.cupoMaximo < ReglasSecciones.cupoMinimo ||
        s.cupoMaximo > ReglasSecciones.cupoMaximo) {
      throw const ReglaNegocioException(
          'El cupo máximo debe ser un entero entre 1 y 50.');
    }
    if (s.dias.isEmpty) {
      throw const ReglaNegocioException('Seleccione al menos un día de clase.');
    }
    if (!horaValida(s.horaInicio) || !horaValida(s.horaFin)) {
      throw const ReglaNegocioException('Las horas deben tener formato HH:mm.');
    }
    if (aMinutos(s.horaFin) <= aMinutos(s.horaInicio)) {
      throw const ReglaNegocioException(
          'La hora de finalización debe ser posterior a la de inicio.');
    }
  }

  Future<void> _verificarCodigoUnico(String codigo, {String? excluirId}) async {
    final q = await _col.where('codigo', isEqualTo: codigo).get();
    if (q.docs.any((d) => d.id != excluirId)) {
      throw ReglaNegocioException('Ya existe una sección con el código $codigo.');
    }
  }

  /// Crea una sección abierta con todos sus cupos disponibles.
  Future<void> crear(Seccion s) async {
    _validarBasico(s);
    await _verificarCodigoUnico(s.codigo);
    final asig =
        await _db.collection(Colecciones.asignaturas).doc(s.asignaturaId).get();
    if (!asig.exists) {
      throw const ReglaNegocioException('La asignatura seleccionada no existe.');
    }
    if (asig.data()?['activo'] != true) {
      throw const ReglaNegocioException('La asignatura seleccionada está inactiva.');
    }
    final data = s.toMap()
      ..['cupoDisponible'] = s.cupoMaximo
      ..['estado'] = EstadoSeccion.abierta;
    await _col.add(data);
  }

  /// Actualiza una sección. Recalcula el cupo disponible a partir de los
  /// cupos ocupados y bloquea cambios de asignatura, período u horario
  /// cuando existen matrículas asociadas.
  Future<void> actualizar(Seccion nueva) async {
    _validarBasico(nueva);
    await _verificarCodigoUnico(nueva.codigo, excluirId: nueva.id);
    final conMatriculas = await tieneMatriculas(nueva.id);
    final ref = _col.doc(nueva.id);

    await _db.runTransaction<void>((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) {
        throw const ReglaNegocioException('La sección ya no existe.');
      }
      final actual = Seccion.fromDoc(snap);
      if (actual.estado == EstadoSeccion.finalizada) {
        throw const ReglaNegocioException(
            'Una sección finalizada no puede modificarse.');
      }
      if (conMatriculas) {
        final cambiaHorario = actual.asignaturaId != nueva.asignaturaId ||
            actual.periodo != nueva.periodo ||
            actual.horaInicio != nueva.horaInicio ||
            actual.horaFin != nueva.horaFin ||
            !mismosDias(actual.dias, nueva.dias);
        if (cambiaHorario) {
          throw const ReglaNegocioException(
              'La sección tiene matrículas: no se puede cambiar asignatura, período, días ni horario.');
        }
      }
      final ocupados = actual.ocupados;
      if (nueva.cupoMaximo < ocupados) {
        throw ReglaNegocioException(
            'El cupo máximo no puede ser menor que los $ocupados estudiantes matriculados.');
      }
      tx.update(ref, {
        'codigo': nueva.codigo,
        'asignaturaId': nueva.asignaturaId,
        'docente': nueva.docente,
        'periodo': nueva.periodo,
        'dias': ordenarDias(nueva.dias),
        'horaInicio': nueva.horaInicio,
        'horaFin': nueva.horaFin,
        'aula': nueva.aula,
        'cupoMaximo': nueva.cupoMaximo,
        'cupoDisponible': nueva.cupoMaximo - ocupados,
      });
    });
  }

  Future<void> eliminar(String id) async {
    if (await tieneMatriculas(id)) {
      throw const ReglaNegocioException(
          'No se puede eliminar: la sección tiene historial de matrículas.');
    }
    await _col.doc(id).delete();
  }

  /// Abierta <-> Cerrada. La finalización usa [finalizar].
  Future<void> cambiarEstado(String id, String nuevoEstado) async {
    final ref = _col.doc(id);
    await _db.runTransaction<void>((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) {
        throw const ReglaNegocioException('La sección ya no existe.');
      }
      final actual = aEstado(snap.data()?['estado']);
      final permitido = (actual == EstadoSeccion.abierta &&
              nuevoEstado == EstadoSeccion.cerrada) ||
          (actual == EstadoSeccion.cerrada &&
              nuevoEstado == EstadoSeccion.abierta);
      if (!permitido) {
        throw ReglaNegocioException(
            'Transición no permitida: $actual → $nuevoEstado.');
      }
      tx.update(ref, {'estado': nuevoEstado});
    });
  }

  static String aEstado(dynamic v) => v?.toString() ?? '';

  /// PROCESO 4: Finalización de una sección (operación atómica).
  ///
  /// Las transacciones del SDK cliente no admiten consultas, por eso primero
  /// se obtienen los ids de las matrículas de la sección y luego, dentro de la
  /// transacción, se vuelven a leer todos los documentos para verificar que
  /// no hayan cambiado antes de confirmar el cierre.
  Future<int> finalizar(String seccionId) async {
    final consulta =
        await _matriculas.where('seccionId', isEqualTo: seccionId).get();
    final idsActivas = consulta.docs
        .where((d) => d.data()['estado'] == EstadoMatricula.matriculada)
        .map((d) => d.id)
        .toList();
    final noRetiradas = consulta.docs
        .where((d) => d.data()['estado'] != EstadoMatricula.retirada)
        .length;

    final secRef = _col.doc(seccionId);
    return _db.runTransaction<int>((tx) async {
      // ---- Lecturas ----
      final secSnap = await tx.get(secRef);
      if (!secSnap.exists) {
        throw const ReglaNegocioException('La sección ya no existe.');
      }
      final seccion = Seccion.fromDoc(secSnap);
      if (seccion.estado != EstadoSeccion.cerrada) {
        throw const ReglaNegocioException(
            'Solo se pueden finalizar secciones en estado cerrada.');
      }
      if (seccion.ocupados != noRetiradas) {
        throw const ReglaNegocioException(
            'Las matrículas de la sección cambiaron durante la operación. Intente nuevamente.');
      }

      final matriculas = <Matricula>[];
      final calificaciones = <Calificacion>[];
      int pendientes = 0;
      for (final id in idsActivas) {
        final mSnap = await tx.get(_matriculas.doc(id));
        if (!mSnap.exists ||
            mSnap.data()?['estado'] != EstadoMatricula.matriculada) {
          throw const ReglaNegocioException(
              'Una matrícula cambió durante la operación. Intente nuevamente.');
        }
        final cSnap = await tx.get(_calificaciones.doc(id));
        if (!cSnap.exists) {
          pendientes++;
          continue;
        }
        final c = Calificacion.fromDoc(cSnap);
        if (!c.completa) pendientes++;
        matriculas.add(Matricula.fromDoc(mSnap));
        calificaciones.add(c);
      }
      if (pendientes > 0) {
        throw ReglaNegocioException(
            'No se puede finalizar: $pendientes estudiante(s) tienen calificaciones pendientes.');
      }

      // ---- Escrituras ----
      final ahora = Timestamp.now();
      for (var i = 0; i < matriculas.length; i++) {
        final m = matriculas[i];
        final c = calificaciones[i];
        tx.update(_matriculas.doc(m.id), {'estado': EstadoMatricula.finalizada});
        tx.update(_calificaciones.doc(m.id), {
          'notaFinal': c.notaFinalCalculada,
          'resultado': c.resultadoCalculado,
          'fechaActualizacion': ahora,
        });
        if (c.resultadoCalculado == Resultado.aprobado) {
          tx.update(_db.collection(Colecciones.estudiantes).doc(m.estudianteId), {
            'asignaturasAprobadas': FieldValue.arrayUnion([m.asignaturaId]),
          });
        }
      }
      tx.update(secRef, {'estado': EstadoSeccion.finalizada});
      return matriculas.length;
    });
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/asignatura.dart';
import '../models/calificacion.dart';
import '../models/estudiante.dart';
import '../models/matricula.dart';
import '../models/seccion.dart';
import '../utils/constantes.dart';
import '../utils/excepciones.dart';
import '../utils/horarios.dart';

class MatriculasService {
  final FirebaseFirestore _db;
  MatriculasService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection(Colecciones.matriculas);
  CollectionReference<Map<String, dynamic>> get _calificaciones =>
      _db.collection(Colecciones.calificaciones);
  CollectionReference<Map<String, dynamic>> get _secciones =>
      _db.collection(Colecciones.secciones);
  CollectionReference<Map<String, dynamic>> get _estudiantes =>
      _db.collection(Colecciones.estudiantes);

  /// Identificador determinista: impide duplicar una asignatura en un período.
  static String idMatricula(
          String estudianteId, String asignaturaId, String periodo) =>
      '${estudianteId}_${asignaturaId}_$periodo';

  Stream<List<Matricula>> streamMatriculas({
    String? estudianteId,
    String? seccionId,
    String? periodo,
    String? estado,
  }) {
    Query<Map<String, dynamic>> q = _col;
    if (estudianteId != null) q = q.where('estudianteId', isEqualTo: estudianteId);
    if (seccionId != null) q = q.where('seccionId', isEqualTo: seccionId);
    if (periodo != null) q = q.where('periodo', isEqualTo: periodo);
    if (estado != null) q = q.where('estado', isEqualTo: estado);
    return q.snapshots().map((s) {
      final l = s.docs.map(Matricula.fromDoc).toList();
      l.sort((a, b) => b.fechaMatricula.compareTo(a.fechaMatricula));
      return l;
    });
  }

  /// PROCESO 1: Matrícula académica (transacción).
  ///
  /// Todas las verificaciones críticas (estado del estudiante y la carrera,
  /// estado y cupo de la sección, asignatura activa y de la carrera,
  /// duplicados, asignatura ya aprobada y conflictos de horario) se hacen
  /// DENTRO de la transacción. Por cada sección se crea su matrícula, su
  /// registro inicial de calificaciones, se descuenta el cupo y se actualiza
  /// el resumen de horarios del estudiante. Si algo falla, no se escribe nada.
  Future<int> matricular({
    required String estudianteId,
    required String periodo,
    required List<String> seccionIds,
  }) async {
    if (seccionIds.isEmpty) {
      throw const ReglaNegocioException('Seleccione al menos una asignatura.');
    }
    if (seccionIds.toSet().length != seccionIds.length) {
      throw const ReglaNegocioException('Hay secciones repetidas en la selección.');
    }

    return _db.runTransaction<int>((tx) async {
      // ------------------------------------------------------------ Lecturas
      final estRef = _estudiantes.doc(estudianteId);
      final estSnap = await tx.get(estRef);
      if (!estSnap.exists) {
        throw const ReglaNegocioException('El estudiante no existe.');
      }
      final est = Estudiante.fromDoc(estSnap);
      if (!est.activo) {
        throw const ReglaNegocioException(
            'El estudiante está inactivo y no puede matricularse.');
      }

      final carSnap =
          await tx.get(_db.collection(Colecciones.carreras).doc(est.carreraId));
      if (!carSnap.exists) {
        throw const ReglaNegocioException('La carrera del estudiante no existe.');
      }
      if (carSnap.data()?['activo'] != true) {
        throw const ReglaNegocioException(
            'La carrera del estudiante está inactiva.');
      }

      final secciones = <Seccion>[];
      final asignaturas = <Asignatura>[];
      for (final sid in seccionIds) {
        final sSnap = await tx.get(_secciones.doc(sid));
        if (!sSnap.exists) {
          throw const ReglaNegocioException('Una de las secciones ya no existe.');
        }
        final s = Seccion.fromDoc(sSnap);
        if (s.periodo != periodo) {
          throw ReglaNegocioException(
              'La sección ${s.codigo} no pertenece al período $periodo.');
        }
        if (s.estado != EstadoSeccion.abierta) {
          throw ReglaNegocioException(
              'La sección ${s.codigo} no está abierta para matrícula.');
        }
        if (s.cupoDisponible <= 0) {
          throw ReglaNegocioException(
              'La sección ${s.codigo} ya no tiene cupos disponibles.');
        }

        final aSnap = await tx
            .get(_db.collection(Colecciones.asignaturas).doc(s.asignaturaId));
        if (!aSnap.exists) {
          throw ReglaNegocioException(
              'La asignatura de la sección ${s.codigo} no existe.');
        }
        final a = Asignatura.fromDoc(aSnap);
        if (!a.activo) {
          throw ReglaNegocioException('La asignatura ${a.nombre} está inactiva.');
        }
        if (a.carreraId != est.carreraId) {
          throw ReglaNegocioException(
              '${a.nombre} no pertenece a la carrera del estudiante.');
        }
        if (est.asignaturasAprobadas.contains(a.id)) {
          throw ReglaNegocioException(
              '${a.nombre} ya fue aprobada definitivamente.');
        }

        final mSnap = await tx.get(_col.doc(idMatricula(est.id, a.id, periodo)));
        if (mSnap.exists) {
          final estado = mSnap.data()?['estado'];
          throw ReglaNegocioException(estado == EstadoMatricula.retirada
              ? '${a.nombre} fue retirada en $periodo y no puede volver a matricularse en el mismo período.'
              : '${a.nombre} ya está matriculada en el período $periodo.');
        }
        secciones.add(s);
        asignaturas.add(a);
      }

      final idsAsig = asignaturas.map((a) => a.id).toList();
      if (idsAsig.toSet().length != idsAsig.length) {
        throw const ReglaNegocioException(
            'No puede seleccionar dos secciones de la misma asignatura.');
      }

      // Conflictos con matrículas existentes del período.
      final existentes = est.bloquesDelPeriodo(periodo);
      for (var i = 0; i < secciones.length; i++) {
        final s = secciones[i];
        for (final b in existentes) {
          if (hayTraslape(
            dias1: s.dias,
            inicio1: s.horaInicio,
            fin1: s.horaFin,
            dias2: b.dias,
            inicio2: b.horaInicio,
            fin2: b.horaFin,
          )) {
            throw ReglaNegocioException(
                'Conflicto de horario: ${asignaturas[i].nombre} (${s.horario}) choca con ${b.asignaturaNombre} (${formatoHorario(b.dias, b.horaInicio, b.horaFin)}).');
          }
        }
        // Conflictos entre las secciones seleccionadas en esta operación.
        for (var j = i + 1; j < secciones.length; j++) {
          final o = secciones[j];
          if (hayTraslape(
            dias1: s.dias,
            inicio1: s.horaInicio,
            fin1: s.horaFin,
            dias2: o.dias,
            inicio2: o.horaInicio,
            fin2: o.horaFin,
          )) {
            throw ReglaNegocioException(
                'Conflicto de horario entre ${asignaturas[i].nombre} y ${asignaturas[j].nombre}.');
          }
        }
      }

      // ---------------------------------------------------------- Escrituras
      final ahora = Timestamp.now();
      final resumen = est.copiaHorarioPeriodos();
      final delPeriodo = Map<String, dynamic>.from(
          (resumen[periodo] as Map?) ?? <String, dynamic>{});

      for (var i = 0; i < secciones.length; i++) {
        final s = secciones[i];
        final a = asignaturas[i];
        final matId = idMatricula(est.id, a.id, periodo);

        tx.set(_col.doc(matId), {
          'estudianteId': est.id,
          'seccionId': s.id,
          'asignaturaId': a.id,
          'periodo': periodo,
          'fechaMatricula': ahora,
          'fechaRetiro': null,
          'estado': EstadoMatricula.matriculada,
          'observaciones': '',
        });
        tx.set(
          _calificaciones.doc(matId),
          Calificacion.inicial(
            matriculaId: matId,
            estudianteId: est.id,
            seccionId: s.id,
            fecha: ahora,
          ),
        );
        tx.update(_secciones.doc(s.id), {'cupoDisponible': s.cupoDisponible - 1});

        delPeriodo[matId] = BloqueHorario(
          matriculaId: matId,
          seccionId: s.id,
          seccionCodigo: s.codigo,
          asignaturaId: a.id,
          asignaturaNombre: a.nombre,
          dias: s.dias,
          horaInicio: s.horaInicio,
          horaFin: s.horaFin,
        ).toMap();
      }
      resumen[periodo] = delPeriodo;
      tx.update(estRef, {'horarioPeriodos': resumen});
      return secciones.length;
    });
  }

  /// PROCESO 2: Retiro de una asignatura (transacción).
  Future<void> retirar(String matriculaId, String motivo) async {
    if (motivo.trim().isEmpty) {
      throw const ReglaNegocioException('Indique el motivo del retiro.');
    }
    final matRef = _col.doc(matriculaId);
    final calRef = _calificaciones.doc(matriculaId);

    await _db.runTransaction<void>((tx) async {
      // ---- Lecturas ----
      final mSnap = await tx.get(matRef);
      if (!mSnap.exists) {
        throw const ReglaNegocioException('La matrícula no existe.');
      }
      final m = Matricula.fromDoc(mSnap);
      if (m.estado == EstadoMatricula.retirada) {
        throw const ReglaNegocioException('Esta matrícula ya fue retirada.');
      }
      if (m.estado == EstadoMatricula.finalizada) {
        throw const ReglaNegocioException(
            'No se puede retirar una matrícula finalizada.');
      }

      final secRef = _secciones.doc(m.seccionId);
      final sSnap = await tx.get(secRef);
      if (!sSnap.exists) {
        throw const ReglaNegocioException('La sección de la matrícula no existe.');
      }
      final s = Seccion.fromDoc(sSnap);
      if (s.estado == EstadoSeccion.finalizada) {
        throw const ReglaNegocioException(
            'La sección está finalizada; no se permiten retiros.');
      }

      final cSnap = await tx.get(calRef);
      if (cSnap.exists && Calificacion.fromDoc(cSnap).tieneAlgunaNota) {
        throw const ReglaNegocioException(
            'No se puede retirar: ya existen notas parciales registradas.');
      }

      final estRef = _estudiantes.doc(m.estudianteId);
      final eSnap = await tx.get(estRef);

      // ---- Escrituras ----
      final ahora = Timestamp.now();
      tx.update(matRef, {
        'estado': EstadoMatricula.retirada,
        'fechaRetiro': ahora,
        'observaciones': motivo.trim(),
      });
      final nuevoCupo = s.cupoDisponible + 1 > s.cupoMaximo
          ? s.cupoMaximo
          : s.cupoDisponible + 1;
      tx.update(secRef, {'cupoDisponible': nuevoCupo});
      if (cSnap.exists) {
        tx.update(calRef, {
          'observaciones': 'Matrícula retirada: ${motivo.trim()}',
          'fechaActualizacion': ahora,
        });
      }
      if (eSnap.exists) {
        final est = Estudiante.fromDoc(eSnap);
        final resumen = est.copiaHorarioPeriodos();
        final delPeriodo = Map<String, dynamic>.from(
            (resumen[m.periodo] as Map?) ?? <String, dynamic>{});
        delPeriodo.remove(matriculaId);
        resumen[m.periodo] = delPeriodo;
        tx.update(estRef, {'horarioPeriodos': resumen});
      }
    });
  }
}

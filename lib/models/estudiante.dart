import 'package:cloud_firestore/cloud_firestore.dart';

import 'conversion.dart';

/// Bloque de horario guardado como resumen dentro del documento del
/// estudiante (campo `horarioPeriodos`). Se actualiza en la misma
/// transacción que la matrícula o el retiro, lo que permite validar
/// conflictos de horario de forma atómica aun con operaciones simultáneas.
class BloqueHorario {
  final String matriculaId;
  final String seccionId;
  final String seccionCodigo;
  final String asignaturaId;
  final String asignaturaNombre;
  final List<String> dias;
  final String horaInicio;
  final String horaFin;

  const BloqueHorario({
    required this.matriculaId,
    required this.seccionId,
    required this.seccionCodigo,
    required this.asignaturaId,
    required this.asignaturaNombre,
    required this.dias,
    required this.horaInicio,
    required this.horaFin,
  });

  factory BloqueHorario.fromMap(String matriculaId, Map<String, dynamic> m) =>
      BloqueHorario(
        matriculaId: matriculaId,
        seccionId: aTexto(m['seccionId']),
        seccionCodigo: aTexto(m['seccionCodigo']),
        asignaturaId: aTexto(m['asignaturaId']),
        asignaturaNombre: aTexto(m['asignaturaNombre']),
        dias: aListaTexto(m['dias']),
        horaInicio: aTexto(m['horaInicio']),
        horaFin: aTexto(m['horaFin']),
      );

  Map<String, dynamic> toMap() => {
        'seccionId': seccionId,
        'seccionCodigo': seccionCodigo,
        'asignaturaId': asignaturaId,
        'asignaturaNombre': asignaturaNombre,
        'dias': dias,
        'horaInicio': horaInicio,
        'horaFin': horaFin,
      };
}

/// Colección: estudiantes
class Estudiante {
  final String id;
  final String numeroCuenta;
  final String nombres;
  final String apellidos;
  final String correo;
  final String telefono;
  final String carreraId;
  final DateTime fechaIngreso;
  final bool activo;

  /// Resumen: asignaturas aprobadas en secciones finalizadas.
  final List<String> asignaturasAprobadas;

  /// Resumen: { periodo: { matriculaId: BloqueHorario } } de matrículas no retiradas.
  final Map<String, dynamic> horarioPeriodos;

  const Estudiante({
    this.id = '',
    required this.numeroCuenta,
    required this.nombres,
    required this.apellidos,
    required this.correo,
    required this.telefono,
    required this.carreraId,
    required this.fechaIngreso,
    this.activo = true,
    this.asignaturasAprobadas = const [],
    this.horarioPeriodos = const {},
  });

  String get nombreCompleto => '$nombres $apellidos';

  String get iniciales {
    final n = nombres.trim().isNotEmpty ? nombres.trim()[0] : '';
    final a = apellidos.trim().isNotEmpty ? apellidos.trim()[0] : '';
    return (n + a).toUpperCase();
  }

  List<BloqueHorario> bloquesDelPeriodo(String periodo) {
    final p = aMapa(horarioPeriodos[periodo]);
    return p.entries
        .map((e) => BloqueHorario.fromMap(e.key, aMapa(e.value)))
        .toList();
  }

  /// Copia profunda del resumen de horarios para modificarlo en una transacción.
  Map<String, dynamic> copiaHorarioPeriodos() {
    final copia = <String, dynamic>{};
    horarioPeriodos.forEach((periodo, valor) {
      copia[periodo] = aMapa(valor);
    });
    return copia;
  }

  factory Estudiante.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    return Estudiante(
      id: doc.id,
      numeroCuenta: aTexto(d['numeroCuenta']),
      nombres: aTexto(d['nombres']),
      apellidos: aTexto(d['apellidos']),
      correo: aTexto(d['correo']),
      telefono: aTexto(d['telefono']),
      carreraId: aTexto(d['carreraId']),
      fechaIngreso: aFecha(d['fechaIngreso']) ?? DateTime(2000),
      activo: aBool(d['activo'], porDefecto: true),
      asignaturasAprobadas: aListaTexto(d['asignaturasAprobadas']),
      horarioPeriodos: aMapa(d['horarioPeriodos']),
    );
  }

  /// Campos editables desde el formulario (no incluye los resúmenes).
  Map<String, dynamic> toMap() => {
        'numeroCuenta': numeroCuenta,
        'nombres': nombres,
        'apellidos': apellidos,
        'correo': correo,
        'telefono': telefono,
        'carreraId': carreraId,
        'fechaIngreso': Timestamp.fromDate(fechaIngreso),
        'activo': activo,
      };
}

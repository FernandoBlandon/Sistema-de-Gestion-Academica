import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/calculos_academicos.dart';
import '../utils/horarios.dart';
import 'conversion.dart';

/// Colección: secciones
class Seccion {
  final String id;
  final String codigo;
  final String asignaturaId;
  final String docente;
  final String periodo;
  final List<String> dias;
  final String horaInicio;
  final String horaFin;
  final String aula;
  final int cupoMaximo;
  final int cupoDisponible;
  final String estado;

  const Seccion({
    this.id = '',
    required this.codigo,
    required this.asignaturaId,
    required this.docente,
    required this.periodo,
    required this.dias,
    required this.horaInicio,
    required this.horaFin,
    required this.aula,
    required this.cupoMaximo,
    required this.cupoDisponible,
    required this.estado,
  });

  int get ocupados => cupoMaximo - cupoDisponible;
  double get porcentajeOcupacion => porcentaje(ocupados, cupoMaximo);
  String get horario => formatoHorario(dias, horaInicio, horaFin);

  factory Seccion.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    return Seccion(
      id: doc.id,
      codigo: aTexto(d['codigo']),
      asignaturaId: aTexto(d['asignaturaId']),
      docente: aTexto(d['docente']),
      periodo: aTexto(d['periodo']),
      dias: aListaTexto(d['dias']),
      horaInicio: aTexto(d['horaInicio']),
      horaFin: aTexto(d['horaFin']),
      aula: aTexto(d['aula']),
      cupoMaximo: aEntero(d['cupoMaximo']),
      cupoDisponible: aEntero(d['cupoDisponible']),
      estado: aTexto(d['estado']),
    );
  }

  Map<String, dynamic> toMap() => {
        'codigo': codigo,
        'asignaturaId': asignaturaId,
        'docente': docente,
        'periodo': periodo,
        'dias': ordenarDias(dias),
        'horaInicio': horaInicio,
        'horaFin': horaFin,
        'aula': aula,
        'cupoMaximo': cupoMaximo,
        'cupoDisponible': cupoDisponible,
        'estado': estado,
      };
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/asignatura.dart';
import '../models/calificacion.dart';
import '../models/estudiante.dart';
import '../models/matricula.dart';
import '../models/seccion.dart';
import '../utils/calculos_academicos.dart';
import '../utils/constantes.dart';
import '../utils/formatos.dart';
import '../utils/streams.dart';
import '../widgets/estado_academico_badge.dart';
import '../widgets/estados_vista.dart';
import '../widgets/indicador_card.dart';
import '../widgets/seccion_card.dart';

/// Detalle de una sección: cupos y listado de estudiantes matriculados.
class SeccionDetalleScreen extends StatefulWidget {
  final String seccionId;
  const SeccionDetalleScreen({super.key, required this.seccionId});

  @override
  State<SeccionDetalleScreen> createState() => _SeccionDetalleScreenState();
}

class _SeccionDetalleScreenState extends State<SeccionDetalleScreen> {
  late final Stream<List<QuerySnapshot<Map<String, dynamic>>>> _stream = combinarConsultas([
    FirebaseFirestore.instance
        .collection(Colecciones.secciones)
        .where(FieldPath.documentId, isEqualTo: widget.seccionId),
    FirebaseFirestore.instance
        .collection(Colecciones.matriculas)
        .where('seccionId', isEqualTo: widget.seccionId),
    FirebaseFirestore.instance
        .collection(Colecciones.calificaciones)
        .where('seccionId', isEqualTo: widget.seccionId),
    FirebaseFirestore.instance.collection(Colecciones.estudiantes),
    FirebaseFirestore.instance.collection(Colecciones.asignaturas),
  ]);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detalle de sección')),
      body: StreamBuilder<List<QuerySnapshot<Map<String, dynamic>>>>(
        stream: _stream,
        builder: (context, snap) => construirAsync(snap, (s) {
          if (s[0].docs.isEmpty) {
            return const EstadoVacio(mensaje: 'La sección ya no existe.');
          }
          final seccion = Seccion.fromDoc(s[0].docs.first);
          final matriculas = s[1].docs.map(Matricula.fromDoc).toList();
          final cals = {
            for (final c in s[2].docs.map(Calificacion.fromDoc)) c.matriculaId: c
          };
          final estudiantes = {
            for (final d in s[3].docs) d.id: Estudiante.fromDoc(d)
          };
          final asignaturas = {
            for (final d in s[4].docs) d.id: Asignatura.fromDoc(d)
          };
          matriculas.sort((a, b) => (estudiantes[a.estudianteId]?.apellidos ?? '')
              .compareTo(estudiantes[b.estudianteId]?.apellidos ?? ''));
          final est = calcularEstadisticasSeccion(matriculas, cals);
          final provisional = seccion.estado != EstadoSeccion.finalizada;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SeccionCard(
                seccion: seccion,
                nombreAsignatura: asignaturas[seccion.asignaturaId]?.nombre ?? 'Asignatura',
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  IndicadorCard(
                    titulo: 'Matriculados (no retirados)',
                    valor: '${est.activos}',
                    icono: Icons.groups,
                    color: Colors.blue,
                    ancho: 200,
                  ),
                  IndicadorCard(
                    titulo: 'Retirados',
                    valor: '${est.retirados}',
                    icono: Icons.remove_circle,
                    color: Colors.grey,
                    ancho: 170,
                  ),
                  IndicadorCard(
                    titulo: 'Promedio de la sección',
                    valor: formatoDecimal(est.promedio),
                    subtitulo: provisional ? 'Provisional' : 'Definitivo',
                    icono: Icons.insights,
                    color: Colors.brown,
                    ancho: 200,
                  ),
                  IndicadorCard(
                    titulo: 'Aprobación',
                    valor: '${formatoDecimal(est.porcentajeAprobacion)}%',
                    subtitulo: '${est.aprobados} aprob. · ${est.reprobados} reprob. · ${est.pendientes} pend.',
                    icono: Icons.percent,
                    color: Colors.green.shade700,
                    ancho: 240,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TituloSeccion('Estudiantes (${matriculas.length})'),
              if (matriculas.isEmpty)
                const EstadoVacio(mensaje: 'No hay estudiantes matriculados en esta sección.'),
              for (final m in matriculas)
                Card(
                  elevation: 0,
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Text(estudiantes[m.estudianteId]?.iniciales ?? '?'),
                    ),
                    title: Text(estudiantes[m.estudianteId]?.nombreCompleto ??
                        'Estudiante no encontrado'),
                    subtitle: Text(
                      'Cuenta ${estudiantes[m.estudianteId]?.numeroCuenta ?? '—'} · '
                      'Matrícula ${formatoFecha(m.fechaMatricula)}\n'
                      'P1 ${formatoNota(cals[m.id]?.parcial1)} · P2 ${formatoNota(cals[m.id]?.parcial2)} · '
                      'P3 ${formatoNota(cals[m.id]?.parcial3)} · Final ${formatoNota(cals[m.id]?.notaFinalCalculada)}',
                    ),
                    isThreeLine: true,
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        EstadoBadge(m.estado, compacto: true),
                        const SizedBox(height: 4),
                        if (m.estado != EstadoMatricula.retirada)
                          EstadoBadge(
                            cals[m.id]?.resultadoCalculado ?? Resultado.pendiente,
                            compacto: true,
                            provisional: m.estado == EstadoMatricula.matriculada &&
                                (cals[m.id]?.completa ?? false),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        }),
      ),
    );
  }
}

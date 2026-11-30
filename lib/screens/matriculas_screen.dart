import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/asignatura.dart';
import '../models/calificacion.dart';
import '../models/estudiante.dart';
import '../models/matricula.dart';
import '../models/seccion.dart';
import '../services/matriculas_service.dart';
import '../utils/calculos_academicos.dart';
import '../utils/constantes.dart';
import '../utils/formatos.dart';
import '../utils/streams.dart';
import '../utils/ui.dart';
import '../widgets/estado_academico_badge.dart';
import '../widgets/estados_vista.dart';
import '../widgets/filtro_dropdown.dart';

/// Pantalla 9: Gestión de matrículas (consulta, retiros y estados).
class MatriculasScreen extends StatefulWidget {
  const MatriculasScreen({super.key});

  @override
  State<MatriculasScreen> createState() => _MatriculasScreenState();
}

class _MatriculasScreenState extends State<MatriculasScreen> {
  final _db = FirebaseFirestore.instance;
  late Stream<List<QuerySnapshot<Map<String, dynamic>>>> _stream;
  final Stream<QuerySnapshot<Map<String, dynamic>>> _seccionesTodas =
      FirebaseFirestore.instance.collection(Colecciones.secciones).snapshots();
  String? _periodo;
  String? _estado;
  String _busqueda = '';

  @override
  void initState() {
    super.initState();
    _actualizarConsulta();
  }

  /// Filtros de período y estado aplicados en Firestore (where).
  void _actualizarConsulta() {
    Query<Map<String, dynamic>> q = _db.collection(Colecciones.matriculas);
    if (_periodo != null) q = q.where('periodo', isEqualTo: _periodo);
    if (_estado != null) q = q.where('estado', isEqualTo: _estado);
    _stream = combinarConsultas([
      q,
      _db.collection(Colecciones.estudiantes),
      _db.collection(Colecciones.secciones),
      _db.collection(Colecciones.asignaturas),
      _db.collection(Colecciones.calificaciones),
    ]);
  }

  Future<void> _retirar(
      Matricula m, String nombre, String asignatura, Calificacion? c) async {
    if (c != null && c.tieneAlgunaNota) {
      mostrarError(context,
          'No se puede retirar: ya existen notas parciales registradas.');
      return;
    }
    final motivo = await pedirTexto(
      context,
      titulo: 'Retirar asignatura',
      mensaje: '¿Confirma el retiro de $asignatura para $nombre? '
          'El cupo se liberará y la asignatura no podrá matricularse de nuevo en ${m.periodo}.',
      etiqueta: 'Motivo del retiro *',
      textoConfirmar: 'Retirar',
    );
    if (motivo == null) return;
    try {
      await MatriculasService().retirar(m.id, motivo);
      if (mounted) mostrarExito(context, 'Asignatura retirada. Cupo liberado.');
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _seccionesTodas,
            builder: (context, snapS) {
              final periodos = ordenarPeriodosDesc(
                  (snapS.data?.docs ?? const [])
                      .map((d) => '${d.data()['periodo'] ?? ''}'));
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: 300,
                    child: TextField(
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search),
                        hintText: 'Estudiante, cuenta o asignatura',
                        isDense: true,
                      ),
                      onChanged: (v) =>
                          setState(() => _busqueda = normalizar(v)),
                    ),
                  ),
                  FiltroDropdown<String>(
                    etiqueta: 'Período',
                    valor: _periodo,
                    opciones: periodos,
                    texto: (p) => p,
                    ancho: 160,
                    onChanged: (v) => setState(() {
                      _periodo = v;
                      _actualizarConsulta();
                    }),
                  ),
                  FiltroDropdown<String>(
                    etiqueta: 'Estado',
                    valor: _estado,
                    opciones: EstadoMatricula.todos,
                    texto: capitalizar,
                    ancho: 170,
                    onChanged: (v) => setState(() {
                      _estado = v;
                      _actualizarConsulta();
                    }),
                  ),
                ],
              );
            },
          ),
        ),
        Expanded(
          child: StreamBuilder<List<QuerySnapshot<Map<String, dynamic>>>>(
            stream: _stream,
            builder: (context, snap) => construirAsync(snap, (s) {
              final estudiantes = {
                for (final d in s[1].docs) d.id: Estudiante.fromDoc(d)
              };
              final secciones = {
                for (final d in s[2].docs) d.id: Seccion.fromDoc(d)
              };
              final asignaturas = {
                for (final d in s[3].docs) d.id: Asignatura.fromDoc(d)
              };
              final cals = {
                for (final c in s[4].docs.map(Calificacion.fromDoc))
                  c.matriculaId: c
              };
              final lista = s[0].docs.map(Matricula.fromDoc).where((m) {
                if (_busqueda.isEmpty) return true;
                final e = estudiantes[m.estudianteId];
                final a = asignaturas[m.asignaturaId];
                return normalizar(e?.nombreCompleto ?? '')
                        .contains(_busqueda) ||
                    (e?.numeroCuenta ?? '').contains(_busqueda) ||
                    normalizar(a?.nombre ?? '').contains(_busqueda);
              }).toList()
                ..sort((a, b) => b.fechaMatricula.compareTo(a.fechaMatricula));

              final activas = lista
                  .where((m) => m.estado == EstadoMatricula.matriculada)
                  .length;
              final retiradas = lista
                  .where((m) => m.estado == EstadoMatricula.retirada)
                  .length;
              final finalizadas = lista.length - activas - retiradas;

              if (lista.isEmpty) {
                return const EstadoVacio(
                    mensaje:
                        'No hay matrículas que coincidan con los filtros.');
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                itemCount: lista.length + 1,
                itemBuilder: (_, i) {
                  if (i == 0) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Wrap(spacing: 8, runSpacing: 4, children: [
                        Chip(label: Text('Total: ${lista.length}')),
                        Chip(label: Text('Activas: $activas')),
                        Chip(label: Text('Retiradas: $retiradas')),
                        Chip(label: Text('Finalizadas: $finalizadas')),
                      ]),
                    );
                  }
                  final m = lista[i - 1];
                  final e = estudiantes[m.estudianteId];
                  final a = asignaturas[m.asignaturaId];
                  final sec = secciones[m.seccionId];
                  final c = cals[m.id];
                  final nombre =
                      e?.nombreCompleto ?? 'Estudiante no encontrado';
                  final asig = a?.nombre ?? 'Asignatura no encontrada';
                  final (color, _) = EstadoBadge.estilo(m.estado);
                  return Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: color.withAlpha(90)),
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: color.withAlpha(30),
                        child: Icon(Icons.book, color: color),
                      ),
                      title: Text('$asig · ${m.periodo}'),
                      subtitle: Text(
                        '$nombre (${e?.numeroCuenta ?? '—'})\n'
                        '${sec?.codigo ?? '—'} · ${sec?.horario ?? ''} · ${sec?.docente ?? ''}\n'
                        'Matrícula: ${formatoFechaHora(m.fechaMatricula)}'
                        '${m.fechaRetiro != null ? ' · Retiro: ${formatoFecha(m.fechaRetiro)}' : ''}'
                        '${m.observaciones.isNotEmpty ? '\nObs.: ${m.observaciones}' : ''}',
                      ),
                      isThreeLine: true,
                      trailing: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          EstadoBadge(m.estado, compacto: true),
                          if (m.estado == EstadoMatricula.matriculada)
                            TextButton(
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                foregroundColor: Colors.red.shade700,
                                padding: EdgeInsets.zero,
                                minimumSize: const Size(0, 28),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: () => _retirar(m, nombre, asig, c),
                              child: const Text('Retirar'),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              );
            }),
          ),
        ),
      ],
    );
  }
}

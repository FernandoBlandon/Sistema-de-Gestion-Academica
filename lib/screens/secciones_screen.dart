import 'package:flutter/material.dart';

import '../models/asignatura.dart';
import '../models/seccion.dart';
import '../services/asignaturas_service.dart';
import '../services/secciones_service.dart';
import '../utils/calculos_academicos.dart';
import '../utils/constantes.dart';
import '../utils/formatos.dart';
import '../utils/ui.dart';
import '../widgets/estados_vista.dart';
import '../widgets/filtro_dropdown.dart';
import '../widgets/seccion_card.dart';
import 'seccion_detalle_screen.dart';
import 'seccion_form_screen.dart';

/// Pantalla 7: Gestión de secciones (horarios, docentes, aulas y cupos).
class SeccionesScreen extends StatefulWidget {
  const SeccionesScreen({super.key});

  @override
  State<SeccionesScreen> createState() => _SeccionesScreenState();
}

class _SeccionesScreenState extends State<SeccionesScreen> {
  final _service = SeccionesService();
  final Stream<List<Asignatura>> _asignaturas = AsignaturasService().streamAsignaturas();
  final Stream<List<Seccion>> _todas = SeccionesService().streamSecciones();
  late Stream<List<Seccion>> _secciones;
  String? _periodo;
  String? _asignaturaId;
  String? _estado;

  @override
  void initState() {
    super.initState();
    _actualizarConsulta();
  }

  void _actualizarConsulta() {
    _secciones = _service.streamSecciones(
        periodo: _periodo, asignaturaId: _asignaturaId, estado: _estado);
  }

  Future<void> _abrirFormulario([Seccion? s]) async {
    final ok = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => SeccionFormScreen(seccion: s),
    ));
    if (ok == true && mounted) {
      mostrarExito(context, s == null ? 'Sección creada.' : 'Sección actualizada.');
    }
  }

  Future<void> _cambiarEstado(Seccion s, String nuevo) async {
    try {
      await _service.cambiarEstado(s.id, nuevo);
      if (mounted) {
        mostrarExito(context,
            nuevo == EstadoSeccion.abierta ? 'Matrícula abierta.' : 'Matrícula cerrada.');
      }
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  Future<void> _finalizar(Seccion s) async {
    final ok = await confirmar(
      context,
      titulo: 'Finalizar sección',
      mensaje:
          'Se marcarán como finalizadas todas las matrículas activas de ${s.codigo} y las calificaciones quedarán bloqueadas. Esta acción no se puede revertir. ¿Continuar?',
      textoConfirmar: 'Finalizar',
      peligroso: true,
    );
    if (!ok) return;
    try {
      final n = await _service.finalizar(s.id);
      if (mounted) mostrarExito(context, 'Sección finalizada. $n matrícula(s) finalizadas.');
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  Future<void> _eliminar(Seccion s) async {
    final ok = await confirmar(
      context,
      titulo: 'Eliminar sección',
      mensaje: '¿Eliminar la sección ${s.codigo}? Solo es posible si no tiene historial de matrículas.',
      textoConfirmar: 'Eliminar',
      peligroso: true,
    );
    if (!ok) return;
    try {
      await _service.eliminar(s.id);
      if (mounted) mostrarExito(context, 'Sección eliminada.');
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrirFormulario(),
        icon: const Icon(Icons.add),
        label: const Text('Nueva sección'),
      ),
      body: StreamBuilder<List<Asignatura>>(
        stream: _asignaturas,
        builder: (context, snapA) {
          final asignaturas = snapA.data ?? const <Asignatura>[];
          final nombreAsig = {for (final a in asignaturas) a.id: a.nombre};
          return StreamBuilder<List<Seccion>>(
            stream: _todas,
            builder: (context, snapT) {
              final periodos =
                  ordenarPeriodosDesc((snapT.data ?? const <Seccion>[]).map((s) => s.periodo));
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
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
                          etiqueta: 'Asignatura',
                          valor: _asignaturaId,
                          opciones: asignaturas.map((a) => a.id).toList(),
                          texto: (id) => nombreAsig[id] ?? id,
                          textoTodos: 'Todas',
                          ancho: 260,
                          onChanged: (v) => setState(() {
                            _asignaturaId = v;
                            _actualizarConsulta();
                          }),
                        ),
                        FiltroDropdown<String>(
                          etiqueta: 'Estado',
                          valor: _estado,
                          opciones: EstadoSeccion.todos,
                          texto: capitalizar,
                          ancho: 160,
                          onChanged: (v) => setState(() {
                            _estado = v;
                            _actualizarConsulta();
                          }),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: StreamBuilder<List<Seccion>>(
                      stream: _secciones,
                      builder: (context, snap) => construirAsync(snap, (lista) {
                        if (lista.isEmpty) {
                          return const EstadoVacio(
                              mensaje: 'No hay secciones que coincidan con los filtros.');
                        }
                        return ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                          itemCount: lista.length,
                          itemBuilder: (_, i) {
                            final s = lista[i];
                            return SeccionCard(
                              seccion: s,
                              nombreAsignatura: nombreAsig[s.asignaturaId] ?? 'Asignatura no encontrada',
                              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) => SeccionDetalleScreen(seccionId: s.id),
                              )),
                              acciones: PopupMenuButton<String>(
                                onSelected: (op) {
                                  switch (op) {
                                    case 'detalle':
                                      Navigator.of(context).push(MaterialPageRoute(
                                        builder: (_) => SeccionDetalleScreen(seccionId: s.id),
                                      ));
                                      break;
                                    case 'editar':
                                      _abrirFormulario(s);
                                      break;
                                    case 'cerrar':
                                      _cambiarEstado(s, EstadoSeccion.cerrada);
                                      break;
                                    case 'abrir':
                                      _cambiarEstado(s, EstadoSeccion.abierta);
                                      break;
                                    case 'finalizar':
                                      _finalizar(s);
                                      break;
                                    case 'eliminar':
                                      _eliminar(s);
                                      break;
                                  }
                                },
                                itemBuilder: (_) => [
                                  const PopupMenuItem(
                                      value: 'detalle', child: Text('Ver estudiantes matriculados')),
                                  if (s.estado != EstadoSeccion.finalizada)
                                    const PopupMenuItem(value: 'editar', child: Text('Editar')),
                                  if (s.estado == EstadoSeccion.abierta)
                                    const PopupMenuItem(
                                        value: 'cerrar', child: Text('Cerrar matrícula')),
                                  if (s.estado == EstadoSeccion.cerrada)
                                    const PopupMenuItem(
                                        value: 'abrir', child: Text('Abrir matrícula')),
                                  if (s.estado == EstadoSeccion.cerrada)
                                    const PopupMenuItem(
                                        value: 'finalizar', child: Text('Finalizar sección')),
                                  const PopupMenuItem(value: 'eliminar', child: Text('Eliminar')),
                                ],
                              ),
                            );
                          },
                        );
                      }),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

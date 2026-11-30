import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/carrera.dart';
import '../services/carreras_service.dart';
import '../utils/constantes.dart';
import '../utils/formatos.dart';
import '../utils/streams.dart';
import '../utils/ui.dart';
import '../utils/validaciones.dart';
import '../widgets/boton_carga.dart';
import '../widgets/estado_academico_badge.dart';
import '../widgets/estados_vista.dart';

/// Pantalla 2: Gestión de carreras.
class CarrerasScreen extends StatefulWidget {
  const CarrerasScreen({super.key});

  @override
  State<CarrerasScreen> createState() => _CarrerasScreenState();
}

class _CarrerasScreenState extends State<CarrerasScreen> {
  final _service = CarrerasService();
  late final Stream<List<QuerySnapshot<Map<String, dynamic>>>> _stream =
      combinarConsultas([
    FirebaseFirestore.instance.collection(Colecciones.carreras).orderBy('nombre'),
    FirebaseFirestore.instance.collection(Colecciones.estudiantes),
    FirebaseFirestore.instance.collection(Colecciones.asignaturas),
  ]);
  String _busqueda = '';

  Future<void> _abrirFormulario([Carrera? carrera]) async {
    final guardado = await showDialog<bool>(
      context: context,
      builder: (_) => CarreraFormDialog(carrera: carrera),
    );
    if (guardado == true && mounted) {
      mostrarExito(context,
          carrera == null ? 'Carrera registrada correctamente.' : 'Carrera actualizada.');
    }
  }

  Future<void> _eliminar(Carrera c) async {
    final ok = await confirmar(
      context,
      titulo: 'Eliminar carrera',
      mensaje: '¿Desea eliminar la carrera "${c.nombre}"? Esta acción no se puede deshacer.',
      textoConfirmar: 'Eliminar',
      peligroso: true,
    );
    if (!ok) return;
    try {
      await _service.eliminar(c.id);
      if (mounted) mostrarExito(context, 'Carrera eliminada.');
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  Future<void> _cambiarEstado(Carrera c) async {
    try {
      await _service.cambiarEstado(c.id, !c.activo);
      if (mounted) {
        mostrarExito(context, c.activo ? 'Carrera desactivada.' : 'Carrera activada.');
      }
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
        label: const Text('Nueva carrera'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Buscar por nombre o código',
              ),
              onChanged: (v) => setState(() => _busqueda = normalizar(v)),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<QuerySnapshot<Map<String, dynamic>>>>(
              stream: _stream,
              builder: (context, snap) => construirAsync(snap, (s) {
                final carreras = s[0].docs.map(Carrera.fromDoc).where((c) =>
                    _busqueda.isEmpty ||
                    normalizar(c.nombre).contains(_busqueda) ||
                    normalizar(c.codigo).contains(_busqueda)).toList();
                final estPorCarrera = <String, int>{};
                for (final d in s[1].docs) {
                  final id = '${d.data()['carreraId']}';
                  estPorCarrera[id] = (estPorCarrera[id] ?? 0) + 1;
                }
                final asigPorCarrera = <String, int>{};
                for (final d in s[2].docs) {
                  final id = '${d.data()['carreraId']}';
                  asigPorCarrera[id] = (asigPorCarrera[id] ?? 0) + 1;
                }
                if (carreras.isEmpty) {
                  return const EstadoVacio(mensaje: 'No hay carreras registradas.');
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                  itemCount: carreras.length,
                  itemBuilder: (_, i) {
                    final c = carreras[i];
                    final nEst = estPorCarrera[c.id] ?? 0;
                    final nAsig = asigPorCarrera[c.id] ?? 0;
                    return Card(
                      elevation: 0,
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: c.activo
                              ? Theme.of(context).colorScheme.primaryContainer
                              : Colors.grey.shade300,
                          child: Text(
                            c.codigo.length > 3 ? c.codigo.substring(0, 3) : c.codigo,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        title: Text(c.nombre),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${c.codigo} · ${c.duracionAnios} años · ${c.descripcion}',
                                maxLines: 2, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 4),
                            Wrap(spacing: 8, runSpacing: 4, children: [
                              Chip(
                                visualDensity: VisualDensity.compact,
                                avatar: const Icon(Icons.groups, size: 16),
                                label: Text('$nEst estudiantes'),
                              ),
                              Chip(
                                visualDensity: VisualDensity.compact,
                                avatar: const Icon(Icons.menu_book, size: 16),
                                label: Text('$nAsig asignaturas'),
                              ),
                              EstadoBadge(c.activo ? 'activo' : 'inactivo'),
                            ]),
                          ],
                        ),
                        isThreeLine: true,
                        trailing: PopupMenuButton<String>(
                          onSelected: (op) {
                            if (op == 'editar') _abrirFormulario(c);
                            if (op == 'estado') _cambiarEstado(c);
                            if (op == 'eliminar') _eliminar(c);
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(value: 'editar', child: Text('Editar')),
                            PopupMenuItem(
                              value: 'estado',
                              child: Text(c.activo ? 'Desactivar' : 'Activar'),
                            ),
                            PopupMenuItem(
                              value: 'eliminar',
                              enabled: nEst == 0 && nAsig == 0,
                              child: const Text('Eliminar'),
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
      ),
    );
  }
}

/// Formulario de carrera en ventana de diálogo.
class CarreraFormDialog extends StatefulWidget {
  final Carrera? carrera;
  const CarreraFormDialog({super.key, this.carrera});

  @override
  State<CarreraFormDialog> createState() => _CarreraFormDialogState();
}

class _CarreraFormDialogState extends State<CarreraFormDialog> {
  final _form = GlobalKey<FormState>();
  late final _codigo = TextEditingController(text: widget.carrera?.codigo);
  late final _nombre = TextEditingController(text: widget.carrera?.nombre);
  late final _descripcion = TextEditingController(text: widget.carrera?.descripcion);
  late final _duracion =
      TextEditingController(text: widget.carrera?.duracionAnios.toString());
  late bool _activo = widget.carrera?.activo ?? true;

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    try {
      await CarrerasService().guardar(Carrera(
        id: widget.carrera?.id ?? '',
        codigo: _codigo.text.trim().toUpperCase(),
        nombre: _nombre.text.trim(),
        descripcion: _descripcion.text.trim(),
        duracionAnios: int.parse(_duracion.text.trim()),
        activo: _activo,
      ));
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.carrera == null ? 'Nueva carrera' : 'Editar carrera'),
      content: SizedBox(
        width: 460,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _codigo,
                  decoration: const InputDecoration(labelText: 'Código *'),
                  validator: (v) => Validaciones.codigo(v),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nombre,
                  decoration: const InputDecoration(labelText: 'Nombre *'),
                  validator: (v) => Validaciones.requerido(v, 'El nombre'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descripcion,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Descripción *'),
                  validator: (v) => Validaciones.requerido(v, 'La descripción'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _duracion,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Duración (años) *'),
                  validator: (v) => Validaciones.enteroPositivo(v, 'La duración'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Carrera activa'),
                  value: _activo,
                  onChanged: (v) => setState(() => _activo = v),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        BotonCarga(texto: 'Guardar', icono: Icons.save, onPressed: _guardar),
      ],
    );
  }
}

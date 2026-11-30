import 'package:flutter/material.dart';

import '../models/asignatura.dart';
import '../models/carrera.dart';
import '../models/seccion.dart';
import '../services/asignaturas_service.dart';
import '../services/carreras_service.dart';
import '../utils/formatos.dart';
import '../utils/ui.dart';
import '../utils/validaciones.dart';
import '../widgets/boton_carga.dart';
import '../widgets/estado_academico_badge.dart';
import '../widgets/estados_vista.dart';
import '../widgets/filtro_dropdown.dart';

/// Pantalla 6: Gestión del catálogo de asignaturas.
class AsignaturasScreen extends StatefulWidget {
  const AsignaturasScreen({super.key});

  @override
  State<AsignaturasScreen> createState() => _AsignaturasScreenState();
}

class _AsignaturasScreenState extends State<AsignaturasScreen> {
  final _service = AsignaturasService();
  final Stream<List<Carrera>> _carreras = CarrerasService().streamCarreras();
  late Stream<List<Asignatura>> _asignaturas;
  String? _carreraId;
  int? _nivel;
  bool? _activo;
  String _busqueda = '';

  @override
  void initState() {
    super.initState();
    _actualizarConsulta();
  }

  void _actualizarConsulta() {
    _asignaturas = _service.streamAsignaturas(
        carreraId: _carreraId, nivel: _nivel, activo: _activo);
  }

  Future<void> _abrirFormulario(List<Carrera> carreras, [Asignatura? a]) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AsignaturaFormDialog(asignatura: a, carreras: carreras),
    );
    if (ok == true && mounted) {
      mostrarExito(context, a == null ? 'Asignatura registrada.' : 'Asignatura actualizada.');
    }
  }

  Future<void> _eliminar(Asignatura a) async {
    final ok = await confirmar(
      context,
      titulo: 'Eliminar asignatura',
      mensaje: '¿Eliminar "${a.nombre}"? Solo es posible si no tiene secciones asociadas.',
      textoConfirmar: 'Eliminar',
      peligroso: true,
    );
    if (!ok) return;
    try {
      await _service.eliminar(a.id);
      if (mounted) mostrarExito(context, 'Asignatura eliminada.');
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  Future<void> _cambiarEstado(Asignatura a) async {
    try {
      await _service.cambiarEstado(a.id, !a.activo);
      if (mounted) {
        mostrarExito(context, a.activo ? 'Asignatura desactivada.' : 'Asignatura activada.');
      }
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  void _verSecciones(Asignatura a) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.6,
        child: StreamBuilder<List<Seccion>>(
          stream: _service.streamSeccionesDeAsignatura(a.id),
          builder: (context, snap) => construirAsync(snap, (secciones) {
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('Secciones de ${a.nombre}',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                if (secciones.isEmpty)
                  const EstadoVacio(mensaje: 'Esta asignatura no tiene secciones.'),
                for (final s in secciones)
                  ListTile(
                    leading: const Icon(Icons.class_outlined),
                    title: Text('${s.codigo} · ${s.periodo}'),
                    subtitle: Text('${s.docente} · ${s.horario} · ${s.aula}\n'
                        'Cupos: ${s.ocupados}/${s.cupoMaximo} ocupados'),
                    isThreeLine: true,
                    trailing: EstadoBadge(s.estado, compacto: true),
                  ),
              ],
            );
          }),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Carrera>>(
      stream: _carreras,
      builder: (context, snapCar) {
        final carreras = snapCar.data ?? const <Carrera>[];
        final nombreCarrera = {for (final c in carreras) c.id: c.nombre};
        return Scaffold(
          floatingActionButton: FloatingActionButton.extended(
            onPressed: carreras.isEmpty ? null : () => _abrirFormulario(carreras),
            icon: const Icon(Icons.add),
            label: const Text('Nueva asignatura'),
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: 280,
                      child: TextField(
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.search),
                          hintText: 'Buscar por nombre o código',
                          isDense: true,
                        ),
                        onChanged: (v) => setState(() => _busqueda = normalizar(v)),
                      ),
                    ),
                    FiltroDropdown<String>(
                      etiqueta: 'Carrera',
                      valor: _carreraId,
                      opciones: carreras.map((c) => c.id).toList(),
                      texto: (id) => nombreCarrera[id] ?? id,
                      textoTodos: 'Todas',
                      ancho: 240,
                      onChanged: (v) => setState(() {
                        _carreraId = v;
                        _actualizarConsulta();
                      }),
                    ),
                    FiltroDropdown<int>(
                      etiqueta: 'Nivel',
                      valor: _nivel,
                      opciones: List.generate(10, (i) => i + 1),
                      texto: (n) => 'Nivel $n',
                      ancho: 130,
                      onChanged: (v) => setState(() {
                        _nivel = v;
                        _actualizarConsulta();
                      }),
                    ),
                    FiltroDropdown<bool>(
                      etiqueta: 'Estado',
                      valor: _activo,
                      opciones: const [true, false],
                      texto: (b) => b ? 'Activas' : 'Inactivas',
                      ancho: 150,
                      onChanged: (v) => setState(() {
                        _activo = v;
                        _actualizarConsulta();
                      }),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: StreamBuilder<List<Asignatura>>(
                  stream: _asignaturas,
                  builder: (context, snap) => construirAsync(snap, (lista) {
                    final f = lista.where((a) =>
                        _busqueda.isEmpty ||
                        normalizar(a.nombre).contains(_busqueda) ||
                        normalizar(a.codigo).contains(_busqueda)).toList();
                    if (f.isEmpty) {
                      return const EstadoVacio(mensaje: 'No hay asignaturas que coincidan.');
                    }
                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                      itemCount: f.length,
                      itemBuilder: (_, i) {
                        final a = f[i];
                        return Card(
                          elevation: 0,
                          child: ListTile(
                            onTap: () => _verSecciones(a),
                            leading: CircleAvatar(child: Text('${a.creditos}')),
                            title: Text('${a.nombre} (${a.codigo})'),
                            subtitle: Text(
                              '${nombreCarrera[a.carreraId] ?? 'Carrera no encontrada'} · Nivel ${a.nivel} · ${a.creditos} créditos\n${a.descripcion}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            isThreeLine: true,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                EstadoBadge(a.activo ? 'activo' : 'inactivo', compacto: true),
                                PopupMenuButton<String>(
                                  onSelected: (op) {
                                    if (op == 'secciones') _verSecciones(a);
                                    if (op == 'editar') _abrirFormulario(carreras, a);
                                    if (op == 'estado') _cambiarEstado(a);
                                    if (op == 'eliminar') _eliminar(a);
                                  },
                                  itemBuilder: (_) => [
                                    const PopupMenuItem(value: 'secciones', child: Text('Ver secciones')),
                                    const PopupMenuItem(value: 'editar', child: Text('Editar')),
                                    PopupMenuItem(
                                      value: 'estado',
                                      child: Text(a.activo ? 'Desactivar' : 'Activar'),
                                    ),
                                    const PopupMenuItem(value: 'eliminar', child: Text('Eliminar')),
                                  ],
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
      },
    );
  }
}

class AsignaturaFormDialog extends StatefulWidget {
  final Asignatura? asignatura;
  final List<Carrera> carreras;
  const AsignaturaFormDialog({super.key, this.asignatura, required this.carreras});

  @override
  State<AsignaturaFormDialog> createState() => _AsignaturaFormDialogState();
}

class _AsignaturaFormDialogState extends State<AsignaturaFormDialog> {
  final _form = GlobalKey<FormState>();
  final _service = AsignaturasService();
  late final _codigo = TextEditingController(text: widget.asignatura?.codigo);
  late final _nombre = TextEditingController(text: widget.asignatura?.nombre);
  late final _descripcion = TextEditingController(text: widget.asignatura?.descripcion);
  late final _creditos = TextEditingController(text: widget.asignatura?.creditos.toString());
  late final _nivel = TextEditingController(text: widget.asignatura?.nivel.toString());
  late String? _carreraId = widget.asignatura?.carreraId;
  late bool _activo = widget.asignatura?.activo ?? true;
  bool _bloqueado = false; // créditos y carrera con matrículas históricas

  @override
  void initState() {
    super.initState();
    if (widget.asignatura != null) _verificar();
  }

  Future<void> _verificar() async {
    try {
      final v = await _service.tieneMatriculas(widget.asignatura!.id);
      if (mounted) setState(() => _bloqueado = v);
    } catch (_) {}
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    try {
      await _service.guardar(Asignatura(
        id: widget.asignatura?.id ?? '',
        codigo: _codigo.text.trim().toUpperCase(),
        nombre: _nombre.text.trim(),
        descripcion: _descripcion.text.trim(),
        creditos: int.parse(_creditos.text.trim()),
        carreraId: _carreraId!,
        nivel: int.parse(_nivel.text.trim()),
        activo: _activo,
      ));
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final opciones = widget.carreras
        .where((c) => c.activo || c.id == widget.asignatura?.carreraId)
        .toList();
    return AlertDialog(
      title: Text(widget.asignatura == null ? 'Nueva asignatura' : 'Editar asignatura'),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_bloqueado)
                  Container(
                    padding: const EdgeInsets.all(10),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                        'Tiene matrículas históricas: los créditos y la carrera no pueden modificarse.'),
                  ),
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
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _creditos,
                        enabled: !_bloqueado,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Créditos *'),
                        validator: (v) => Validaciones.enteroPositivo(v, 'Los créditos'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _nivel,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Nivel *'),
                        validator: (v) => Validaciones.enteroPositivo(v, 'El nivel'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: opciones.any((c) => c.id == _carreraId) ? _carreraId : null,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Carrera *'),
                  items: opciones
                      .map((c) => DropdownMenuItem(value: c.id, child: Text(c.nombre)))
                      .toList(),
                  onChanged: _bloqueado ? null : (v) => setState(() => _carreraId = v),
                  validator: (v) => v == null ? 'Seleccione una carrera.' : null,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Asignatura activa'),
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

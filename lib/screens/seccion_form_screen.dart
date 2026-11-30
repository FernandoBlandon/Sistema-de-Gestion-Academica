import 'package:flutter/material.dart';

import '../models/asignatura.dart';
import '../models/seccion.dart';
import '../services/asignaturas_service.dart';
import '../services/secciones_service.dart';
import '../utils/constantes.dart';
import '../utils/formatos.dart';
import '../utils/horarios.dart';
import '../utils/ui.dart';
import '../utils/validaciones.dart';
import '../widgets/boton_carga.dart';
import '../widgets/estados_vista.dart';

/// Formulario de creación y edición de secciones (pantalla adicional).
class SeccionFormScreen extends StatefulWidget {
  final Seccion? seccion;
  const SeccionFormScreen({super.key, this.seccion});

  @override
  State<SeccionFormScreen> createState() => _SeccionFormScreenState();
}

class _SeccionFormScreenState extends State<SeccionFormScreen> {
  final _form = GlobalKey<FormState>();
  final _service = SeccionesService();
  final Stream<List<Asignatura>> _asignaturas = AsignaturasService().streamAsignaturas();

  late final _codigo = TextEditingController(text: widget.seccion?.codigo);
  late final _docente = TextEditingController(text: widget.seccion?.docente);
  late final _periodo = TextEditingController(text: widget.seccion?.periodo ?? 'III-2026');
  late final _aula = TextEditingController(text: widget.seccion?.aula);
  late final _cupo = TextEditingController(text: widget.seccion?.cupoMaximo.toString() ?? '30');
  late String? _asignaturaId = widget.seccion?.asignaturaId;
  late Set<String> _dias = {...?widget.seccion?.dias};
  late String _horaInicio = widget.seccion?.horaInicio ?? '07:00';
  late String _horaFin = widget.seccion?.horaFin ?? '08:30';

  bool _conMatriculas = false;
  bool get _esEdicion => widget.seccion != null;

  @override
  void initState() {
    super.initState();
    if (_esEdicion) _verificar();
  }

  Future<void> _verificar() async {
    try {
      final v = await _service.tieneMatriculas(widget.seccion!.id);
      if (mounted) setState(() => _conMatriculas = v);
    } catch (_) {}
  }

  Future<void> _elegirHora(bool inicio) async {
    final actual = timeOfDayDeTexto(inicio ? _horaInicio : _horaFin) ??
        const TimeOfDay(hour: 7, minute: 0);
    final t = await showTimePicker(
      context: context,
      initialTime: actual,
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (t == null) return;
    setState(() {
      if (inicio) {
        _horaInicio = horaDeTimeOfDay(t);
      } else {
        _horaFin = horaDeTimeOfDay(t);
      }
    });
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    if (_dias.isEmpty) {
      mostrarError(context, 'Seleccione al menos un día de clase.');
      return;
    }
    if (aMinutos(_horaFin) <= aMinutos(_horaInicio)) {
      mostrarError(context, 'La hora de finalización debe ser posterior a la de inicio.');
      return;
    }
    final s = Seccion(
      id: widget.seccion?.id ?? '',
      codigo: _codigo.text.trim().toUpperCase(),
      asignaturaId: _asignaturaId!,
      docente: _docente.text.trim(),
      periodo: _periodo.text.trim().toUpperCase(),
      dias: ordenarDias(_dias.toList()),
      horaInicio: _horaInicio,
      horaFin: _horaFin,
      aula: _aula.text.trim(),
      cupoMaximo: int.parse(_cupo.text.trim()),
      cupoDisponible: widget.seccion?.cupoDisponible ?? int.parse(_cupo.text.trim()),
      estado: widget.seccion?.estado ?? EstadoSeccion.abierta,
    );
    try {
      if (_esEdicion) {
        await _service.actualizar(s);
      } else {
        await _service.crear(s);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bloqueado = _conMatriculas;
    return Scaffold(
      appBar: AppBar(title: Text(_esEdicion ? 'Editar sección' : 'Nueva sección')),
      body: StreamBuilder<List<Asignatura>>(
        stream: _asignaturas,
        builder: (context, snap) => construirAsync(snap, (asignaturas) {
          final opciones = asignaturas
              .where((a) => a.activo || a.id == widget.seccion?.asignaturaId)
              .toList();
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Form(
                key: _form,
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    if (bloqueado)
                      Card(
                        color: Colors.amber.shade50,
                        elevation: 0,
                        child: const ListTile(
                          leading: Icon(Icons.info_outline),
                          title: Text(
                              'La sección tiene matrículas: no se puede cambiar asignatura, período, días ni horario. '
                              'El cupo máximo no puede ser menor que los estudiantes matriculados.'),
                        ),
                      ),
                    if (_esEdicion)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          'Cupos ocupados actualmente: ${widget.seccion!.ocupados}. '
                          'El cupo disponible se recalcula automáticamente.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    TextFormField(
                      controller: _codigo,
                      decoration: const InputDecoration(labelText: 'Código de la sección *'),
                      validator: (v) => Validaciones.codigo(v),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: opciones.any((a) => a.id == _asignaturaId) ? _asignaturaId : null,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Asignatura *'),
                      items: opciones
                          .map((a) => DropdownMenuItem(
                                value: a.id,
                                child: Text('${a.codigo} · ${a.nombre}'),
                              ))
                          .toList(),
                      onChanged: bloqueado ? null : (v) => setState(() => _asignaturaId = v),
                      validator: (v) => v == null ? 'Seleccione una asignatura.' : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _docente,
                      decoration: const InputDecoration(labelText: 'Docente asignado *'),
                      validator: (v) => Validaciones.requerido(v, 'El docente'),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _periodo,
                            enabled: !bloqueado,
                            decoration: const InputDecoration(
                                labelText: 'Período *', hintText: 'III-2026'),
                            validator: Validaciones.periodo,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _aula,
                            decoration: const InputDecoration(labelText: 'Aula o laboratorio *'),
                            validator: (v) => Validaciones.requerido(v, 'El aula'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text('Días de clase *', style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: diasSemana
                          .map((d) => FilterChip(
                                label: Text(d),
                                selected: _dias.contains(d),
                                onSelected: bloqueado
                                    ? null
                                    : (sel) => setState(() {
                                          if (sel) {
                                            _dias.add(d);
                                          } else {
                                            _dias.remove(d);
                                          }
                                        }),
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: bloqueado ? null : () => _elegirHora(true),
                            child: InputDecorator(
                              decoration: InputDecoration(
                                labelText: 'Hora de inicio *',
                                prefixIcon: const Icon(Icons.schedule),
                                enabled: !bloqueado,
                              ),
                              child: Text(_horaInicio),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: InkWell(
                            onTap: bloqueado ? null : () => _elegirHora(false),
                            child: InputDecorator(
                              decoration: InputDecoration(
                                labelText: 'Hora de finalización *',
                                prefixIcon: const Icon(Icons.schedule),
                                enabled: !bloqueado,
                                errorText: aMinutos(_horaFin) <= aMinutos(_horaInicio)
                                    ? 'Debe ser posterior al inicio'
                                    : null,
                              ),
                              child: Text(_horaFin),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _cupo,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Cupo máximo *',
                        helperText: 'Entero entre 1 y 50 estudiantes.',
                      ),
                      validator: (v) {
                        final r = Validaciones.enteroEnRango(
                            v, 'El cupo máximo', ReglasSecciones.cupoMinimo, ReglasSecciones.cupoMaximo);
                        if (r != null) return r;
                        if (_esEdicion && int.parse(v!.trim()) < widget.seccion!.ocupados) {
                          return 'No puede ser menor que ${widget.seccion!.ocupados} (matriculados).';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Cancelar'),
                        ),
                        const SizedBox(width: 12),
                        BotonCarga(texto: 'Guardar sección', icono: Icons.save, onPressed: _guardar),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

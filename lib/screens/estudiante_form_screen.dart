import 'package:flutter/material.dart';

import '../models/carrera.dart';
import '../models/estudiante.dart';
import '../services/carreras_service.dart';
import '../services/estudiantes_service.dart';
import '../utils/formatos.dart';
import '../utils/ui.dart';
import '../utils/validaciones.dart';
import '../widgets/boton_carga.dart';
import '../widgets/estados_vista.dart';

/// Pantalla 4: Formulario de registro y edición de estudiantes.
class EstudianteFormScreen extends StatefulWidget {
  final Estudiante? estudiante;
  const EstudianteFormScreen({super.key, this.estudiante});

  @override
  State<EstudianteFormScreen> createState() => _EstudianteFormScreenState();
}

class _EstudianteFormScreenState extends State<EstudianteFormScreen> {
  final _form = GlobalKey<FormState>();
  final _service = EstudiantesService();
  final Stream<List<Carrera>> _carreras = CarrerasService().streamCarreras();

  late final _cuenta = TextEditingController(text: widget.estudiante?.numeroCuenta);
  late final _nombres = TextEditingController(text: widget.estudiante?.nombres);
  late final _apellidos = TextEditingController(text: widget.estudiante?.apellidos);
  late final _correo = TextEditingController(text: widget.estudiante?.correo);
  late final _telefono = TextEditingController(text: widget.estudiante?.telefono);
  late String? _carreraId = widget.estudiante?.carreraId;
  late DateTime _fechaIngreso = widget.estudiante?.fechaIngreso ?? DateTime.now();
  late bool _activo = widget.estudiante?.activo ?? true;

  bool _verificandoHistorial = false;
  bool _tieneHistorial = false;

  bool get _esEdicion => widget.estudiante != null;

  @override
  void initState() {
    super.initState();
    if (_esEdicion) {
      _verificandoHistorial = true;
      _verificarHistorial();
    }
  }

  Future<void> _verificarHistorial() async {
    try {
      final v = await _service.tieneHistorial(widget.estudiante!.id);
      if (mounted) setState(() => _tieneHistorial = v);
    } catch (_) {
      // Si falla, el servicio vuelve a validar al guardar.
    } finally {
      if (mounted) setState(() => _verificandoHistorial = false);
    }
  }

  Future<void> _elegirFecha() async {
    final f = await showDatePicker(
      context: context,
      initialDate: _fechaIngreso,
      firstDate: DateTime(1990),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (f != null) setState(() => _fechaIngreso = f);
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    try {
      await _service.guardar(Estudiante(
        id: widget.estudiante?.id ?? '',
        numeroCuenta: _cuenta.text.trim(),
        nombres: _nombres.text.trim(),
        apellidos: _apellidos.text.trim(),
        correo: _correo.text.trim().toLowerCase(),
        telefono: _telefono.text.trim(),
        carreraId: _carreraId!,
        fechaIngreso: _fechaIngreso,
        activo: _activo,
      ));
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_esEdicion ? 'Editar estudiante' : 'Nuevo estudiante'),
      ),
      body: StreamBuilder<List<Carrera>>(
        stream: _carreras,
        builder: (context, snap) => construirAsync(snap, (carreras) {
          // Para un registro nuevo solo se muestran carreras activas.
          final opciones = carreras
              .where((c) => c.activo || c.id == widget.estudiante?.carreraId)
              .toList();
          final bloqueaCarrera = _esEdicion && (_tieneHistorial || _verificandoHistorial);
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Form(
                key: _form,
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    TextFormField(
                      controller: _cuenta,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Número de cuenta *',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                      validator: (v) {
                        final r = Validaciones.requerido(v, 'El número de cuenta');
                        if (r != null) return r;
                        if (!RegExp(r'^\d{6,15}$').hasMatch(v!.trim())) {
                          return 'Debe contener de 6 a 15 dígitos.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _nombres,
                            decoration: const InputDecoration(labelText: 'Nombres *'),
                            validator: (v) => Validaciones.requerido(v, 'Los nombres'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _apellidos,
                            decoration: const InputDecoration(labelText: 'Apellidos *'),
                            validator: (v) => Validaciones.requerido(v, 'Los apellidos'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _correo,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Correo electrónico *',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      validator: Validaciones.correo,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _telefono,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Teléfono *',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                      validator: Validaciones.telefono,
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: opciones.any((c) => c.id == _carreraId) ? _carreraId : null,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'Carrera *',
                        prefixIcon: const Icon(Icons.account_balance_outlined),
                        helperText: bloqueaCarrera
                            ? (_verificandoHistorial
                                ? 'Verificando historial académico...'
                                : 'No se puede cambiar: el estudiante tiene historial académico.')
                            : 'Solo se muestran carreras activas.',
                      ),
                      items: opciones
                          .map((c) => DropdownMenuItem(
                                value: c.id,
                                child: Text('${c.nombre}${c.activo ? '' : ' (inactiva)'}'),
                              ))
                          .toList(),
                      onChanged: bloqueaCarrera ? null : (v) => setState(() => _carreraId = v),
                      validator: (v) => v == null ? 'Seleccione una carrera.' : null,
                    ),
                    const SizedBox(height: 14),
                    InkWell(
                      onTap: _elegirFecha,
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Fecha de ingreso *',
                          prefixIcon: Icon(Icons.calendar_today_outlined),
                        ),
                        child: Text(formatoFecha(_fechaIngreso)),
                      ),
                    ),
                    SwitchListTile(
                      title: const Text('Estudiante activo'),
                      subtitle: const Text('Los estudiantes inactivos no pueden matricularse.'),
                      value: _activo,
                      onChanged: (v) => setState(() => _activo = v),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Cancelar'),
                        ),
                        const SizedBox(width: 12),
                        BotonCarga(
                          texto: 'Guardar estudiante',
                          icono: Icons.save,
                          onPressed: _verificandoHistorial ? null : _guardar,
                        ),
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

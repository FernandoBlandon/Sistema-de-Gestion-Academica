import 'package:flutter/material.dart';

import '../models/carrera.dart';
import '../models/estudiante.dart';
import '../services/carreras_service.dart';
import '../services/estudiantes_service.dart';
import '../utils/formatos.dart';
import '../utils/ui.dart';
import '../widgets/estados_vista.dart';
import '../widgets/estudiante_card.dart';
import '../widgets/filtro_dropdown.dart';
import 'estudiante_form_screen.dart';
import 'perfil_academico_screen.dart';

/// Pantalla 3: Gestión de estudiantes (listado, búsqueda, filtros y acciones).
class EstudiantesScreen extends StatefulWidget {
  const EstudiantesScreen({super.key});

  @override
  State<EstudiantesScreen> createState() => _EstudiantesScreenState();
}

class _EstudiantesScreenState extends State<EstudiantesScreen> {
  final _service = EstudiantesService();
  final Stream<List<Carrera>> _carreras = CarrerasService().streamCarreras();
  late Stream<List<Estudiante>> _estudiantes;
  String? _carreraId;
  bool? _activo;
  String _busqueda = '';

  @override
  void initState() {
    super.initState();
    _actualizarConsulta();
  }

  /// Los filtros de carrera y estado se aplican en Firestore (where).
  void _actualizarConsulta() {
    _estudiantes =
        _service.streamEstudiantes(carreraId: _carreraId, activo: _activo);
  }

  Future<void> _abrirFormulario([Estudiante? e]) async {
    final ok = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => EstudianteFormScreen(estudiante: e),
    ));
    if (ok == true && mounted) {
      mostrarExito(
          context,
          e == null
              ? 'Estudiante registrado correctamente.'
              : 'Estudiante actualizado.');
    }
  }

  Future<void> _cambiarEstado(Estudiante e) async {
    try {
      await _service.cambiarEstado(e.id, !e.activo);
      if (mounted) {
        mostrarExito(context,
            e.activo ? 'Estudiante desactivado.' : 'Estudiante activado.');
      }
    } catch (err) {
      if (mounted) mostrarError(context, err);
    }
  }

  Future<void> _eliminar(Estudiante e) async {
    final ok = await confirmar(
      context,
      titulo: 'Eliminar estudiante',
      mensaje:
          '¿Eliminar a ${e.nombreCompleto}? Solo es posible si no tiene historial académico.',
      textoConfirmar: 'Eliminar',
      peligroso: true,
    );
    if (!ok) return;
    try {
      await _service.eliminar(e.id);
      if (mounted) mostrarExito(context, 'Estudiante eliminado.');
    } catch (err) {
      if (mounted) mostrarError(context, err);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrirFormulario(),
        icon: const Icon(Icons.person_add),
        label: const Text('Nuevo estudiante'),
      ),
      body: StreamBuilder<List<Carrera>>(
        stream: _carreras,
        builder: (context, snapCar) {
          final carreras = snapCar.data ?? const <Carrera>[];
          final nombreCarrera = {for (final c in carreras) c.id: c.nombre};
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 320,
                      child: TextField(
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.search),
                          hintText: 'Nombre, apellido o número de cuenta',
                          isDense: true,
                        ),
                        onChanged: (v) =>
                            setState(() => _busqueda = normalizar(v)),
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
                    FiltroDropdown<bool>(
                      etiqueta: 'Estado',
                      valor: _activo,
                      opciones: const [true, false],
                      texto: (b) => b ? 'Activos' : 'Inactivos',
                      ancho: 160,
                      onChanged: (v) => setState(() {
                        _activo = v;
                        _actualizarConsulta();
                      }),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: StreamBuilder<List<Estudiante>>(
                  stream: _estudiantes,
                  builder: (context, snap) => construirAsync(snap, (lista) {
                    final f = lista
                        .where((e) =>
                            _busqueda.isEmpty ||
                            normalizar(e.nombres).contains(_busqueda) ||
                            normalizar(e.apellidos).contains(_busqueda) ||
                            normalizar(e.nombreCompleto).contains(_busqueda) ||
                            e.numeroCuenta.contains(_busqueda))
                        .toList();
                    if (f.isEmpty) {
                      return const EstadoVacio(
                          mensaje:
                              'No hay estudiantes que coincidan con los filtros.');
                    }
                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                      itemCount: f.length + 1,
                      itemBuilder: (_, i) {
                        if (i == 0) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text('${f.length} estudiante(s)',
                                style: Theme.of(context).textTheme.labelMedium),
                          );
                        }
                        final e = f[i - 1];
                        return EstudianteCard(
                          estudiante: e,
                          nombreCarrera: nombreCarrera[e.carreraId] ??
                              'Carrera no encontrada',
                          onTap: () =>
                              Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) =>
                                PerfilAcademicoScreen(estudianteId: e.id),
                          )),
                          trailing: PopupMenuButton<String>(
                            onSelected: (op) {
                              if (op == 'perfil') {
                                Navigator.of(context).push(MaterialPageRoute(
                                  builder: (_) =>
                                      PerfilAcademicoScreen(estudianteId: e.id),
                                ));
                              }
                              if (op == 'editar') _abrirFormulario(e);
                              if (op == 'estado') _cambiarEstado(e);
                              if (op == 'eliminar') _eliminar(e);
                            },
                            itemBuilder: (_) => [
                              const PopupMenuItem(
                                  value: 'perfil',
                                  child: Text('Ver perfil académico')),
                              const PopupMenuItem(
                                  value: 'editar', child: Text('Editar')),
                              PopupMenuItem(
                                value: 'estado',
                                child:
                                    Text(e.activo ? 'Desactivar' : 'Activar'),
                              ),
                              const PopupMenuItem(
                                  value: 'eliminar', child: Text('Eliminar')),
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
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../models/estudiante.dart';
import '../services/estudiantes_service.dart';
import '../utils/formatos.dart';
import 'estados_vista.dart';

/// Campo que abre un buscador de estudiantes alimentado desde Firestore.
/// Nunca se escribe manualmente el identificador del estudiante.
class SelectorEstudiante extends StatelessWidget {
  final Estudiante? seleccionado;
  final ValueChanged<Estudiante> onSeleccionado;
  final bool soloActivos;
  final String etiqueta;

  const SelectorEstudiante({
    super.key,
    required this.seleccionado,
    required this.onSeleccionado,
    this.soloActivos = false,
    this.etiqueta = 'Estudiante',
  });

  Future<void> _abrir(BuildContext context) async {
    final r = await showDialog<Estudiante>(
      context: context,
      builder: (_) => _DialogoBusqueda(soloActivos: soloActivos),
    );
    if (r != null) onSeleccionado(r);
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _abrir(context),
      borderRadius: BorderRadius.circular(8),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: etiqueta,
          prefixIcon: const Icon(Icons.person_search),
          suffixIcon: const Icon(Icons.arrow_drop_down),
        ),
        child: Text(
          seleccionado == null
              ? 'Toque para buscar por nombre o número de cuenta'
              : '${seleccionado!.nombreCompleto} (${seleccionado!.numeroCuenta})',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

class _DialogoBusqueda extends StatefulWidget {
  final bool soloActivos;
  const _DialogoBusqueda({required this.soloActivos});

  @override
  State<_DialogoBusqueda> createState() => _DialogoBusquedaState();
}

class _DialogoBusquedaState extends State<_DialogoBusqueda> {
  late final Stream<List<Estudiante>> _stream = EstudiantesService()
      .streamEstudiantes(activo: widget.soloActivos ? true : null);
  String _filtro = '';

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.soloActivos
          ? 'Seleccionar estudiante activo'
          : 'Seleccionar estudiante'),
      content: SizedBox(
        width: 480,
        height: 460,
        child: Column(
          children: [
            TextField(
              autofocus: true,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Nombre, apellido o número de cuenta',
              ),
              onChanged: (v) => setState(() => _filtro = normalizar(v)),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: StreamBuilder<List<Estudiante>>(
                stream: _stream,
                builder: (context, snap) => construirAsync(snap, (lista) {
                  final f = lista.where((e) {
                    if (_filtro.isEmpty) return true;
                    return normalizar(e.nombreCompleto).contains(_filtro) ||
                        e.numeroCuenta.contains(_filtro);
                  }).toList();
                  if (f.isEmpty) {
                    return const EstadoVacio(mensaje: 'No hay estudiantes que coincidan.');
                  }
                  return ListView.builder(
                    itemCount: f.length,
                    itemBuilder: (_, i) => ListTile(
                      leading: CircleAvatar(child: Text(f[i].iniciales)),
                      title: Text(f[i].nombreCompleto),
                      subtitle: Text('Cuenta ${f[i].numeroCuenta}'
                          '${f[i].activo ? '' : ' · INACTIVO'}'),
                      onTap: () => Navigator.pop(context, f[i]),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
      ],
    );
  }
}

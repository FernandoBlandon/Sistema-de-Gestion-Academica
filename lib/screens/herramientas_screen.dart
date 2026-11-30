import 'package:flutter/material.dart';

import '../services/datos_prueba_service.dart';
import '../utils/constantes.dart';
import '../utils/ui.dart';
import '../widgets/boton_carga.dart';
import '../widgets/estados_vista.dart';

/// Herramientas del sistema: estado de la base de datos y datos de prueba.
class HerramientasScreen extends StatefulWidget {
  const HerramientasScreen({super.key});

  @override
  State<HerramientasScreen> createState() => _HerramientasScreenState();
}

class _HerramientasScreenState extends State<HerramientasScreen> {
  final _service = DatosPruebaService();
  late Future<Map<String, int>> _conteo = _service.contarDocumentos();

  void _refrescar() => setState(() => _conteo = _service.contarDocumentos());

  Future<void> _cargar() async {
    try {
      final conteo = await _service.contarDocumentos();
      final total = conteo.values.fold<int>(0, (a, b) => a + b);
      if (!mounted) return;
      if (total > 0) {
        mostrarError(context,
            'La base de datos ya contiene $total documentos. Bórrelos primero para cargar los datos de prueba.');
        return;
      }
      final ok = await confirmar(
        context,
        titulo: 'Cargar datos de prueba',
        mensaje: 'Se crearán 5 carreras, 22 estudiantes, 14 asignaturas, 11 secciones, '
            '46 matrículas y 46 calificaciones ficticias y coherentes entre sí.',
        textoConfirmar: 'Cargar',
      );
      if (!ok) return;
      await _service.cargar();
      if (!mounted) return;
      mostrarExito(context, 'Datos de prueba cargados correctamente.');
      _refrescar();
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  Future<void> _borrar() async {
    final ok = await confirmar(
      context,
      titulo: 'Borrar todos los datos',
      mensaje: 'Se eliminarán TODOS los documentos de las seis colecciones. '
          'Esta acción no se puede deshacer. ¿Desea continuar?',
      textoConfirmar: 'Borrar todo',
      peligroso: true,
    );
    if (!ok) return;
    try {
      await _service.borrarTodo();
      if (!mounted) return;
      mostrarExito(context, 'Colecciones vaciadas.');
      _refrescar();
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TituloSeccion(
                  'Documentos en Cloud Firestore',
                  accion: IconButton(
                    tooltip: 'Actualizar',
                    onPressed: _refrescar,
                    icon: const Icon(Icons.refresh),
                  ),
                ),
                FutureBuilder<Map<String, int>>(
                  future: _conteo,
                  builder: (context, snap) => construirAsync(snap, (conteo) {
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: Colecciones.todas
                          .map((c) => Chip(
                                avatar: const Icon(Icons.folder_outlined, size: 16),
                                label: Text('$c: ${conteo[c] ?? 0}'),
                              ))
                          .toList(),
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const TituloSeccion('Datos de prueba (sección 15)'),
                const Text(
                  'Carga un conjunto de datos ficticios que cumple los mínimos solicitados: '
                  '2 períodos (II-2026 y III-2026), una sección abierta sin cupos, una cerrada, '
                  'tres finalizadas, 3 matrículas retiradas, 10 aprobadas y 4 reprobadas finalizadas, '
                  '2 estudiantes inactivos y calificaciones pendientes en matrículas activas. '
                  'Los cupos disponibles se calculan a partir de las matrículas no retiradas.',
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    BotonCarga(
                      texto: 'Cargar datos de prueba',
                      icono: Icons.cloud_upload,
                      onPressed: _cargar,
                    ),
                    BotonCarga(
                      texto: 'Borrar todos los datos',
                      icono: Icons.delete_forever,
                      peligroso: true,
                      onPressed: _borrar,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Card(
          elevation: 0,
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TituloSeccion('Acerca del sistema'),
                Text('${AppInfo.nombreSistema} · ${AppInfo.nombreInstitucion} (${AppInfo.siglas})'),
                SizedBox(height: 4),
                Text('Flutter + Dart + Cloud Firestore. Todos los datos son ficticios '
                    'y se utilizan únicamente con fines académicos.'),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../models/estudiante.dart';
import '../models/historial_academico.dart';
import '../services/reportes_service.dart';
import '../widgets/estados_vista.dart';
import '../widgets/historial_view.dart';
import '../widgets/selector_estudiante.dart';

/// Pantalla 11: Historial académico (Proceso 5).
class HistorialAcademicoScreen extends StatefulWidget {
  final String? estudianteIdInicial;
  const HistorialAcademicoScreen({super.key, this.estudianteIdInicial});

  @override
  State<HistorialAcademicoScreen> createState() => _HistorialAcademicoScreenState();
}

class _HistorialAcademicoScreenState extends State<HistorialAcademicoScreen> {
  final _service = ReportesService();
  Estudiante? _estudiante;
  String? _estudianteId;
  Stream<HistorialAcademico?>? _stream;

  @override
  void initState() {
    super.initState();
    if (widget.estudianteIdInicial != null) _seleccionarId(widget.estudianteIdInicial!);
  }

  void _seleccionarId(String id) {
    _estudianteId = id;
    _stream = _service.streamHistorial(id);
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SelectorEstudiante(
              seleccionado: _estudiante,
              onSeleccionado: (e) => setState(() {
                _estudiante = e;
                _seleccionarId(e.id);
              }),
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (_stream == null)
          const EstadoVacio(
            icono: Icons.person_search,
            mensaje: 'Seleccione un estudiante para consultar su historial académico.',
          )
        else
          StreamBuilder<HistorialAcademico?>(
            key: ValueKey(_estudianteId),
            stream: _stream,
            builder: (context, snap) => construirAsync(snap, (h) {
              if (h == null) {
                return const EstadoVacio(mensaje: 'El estudiante no existe.');
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  EncabezadoEstudiante(historial: h),
                  const SizedBox(height: 12),
                  ResumenHistorialView(historial: h),
                  const SizedBox(height: 8),
                  Text(
                    'Índice = Σ(nota final × créditos) / Σ créditos de matrículas finalizadas '
                    '(aprobadas y reprobadas). No incluye retiradas ni en curso.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 16),
                  HistorialPorPeriodoView(historial: h),
                ],
              );
            }),
          ),
      ],
    );
  }
}

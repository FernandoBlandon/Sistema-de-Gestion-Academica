import 'package:flutter/material.dart';

import '../models/historial_academico.dart';
import '../utils/constantes.dart';
import '../utils/formatos.dart';
import 'estado_academico_badge.dart';
import 'estados_vista.dart';
import 'indicador_card.dart';

/// Tarjetas de resumen: índice, créditos y conteos.
class ResumenHistorialView extends StatelessWidget {
  final HistorialAcademico historial;
  const ResumenHistorialView({super.key, required this.historial});

  @override
  Widget build(BuildContext context) {
    final r = historial.resumen;
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        IndicadorCard(
          titulo: 'Índice académico',
          valor: r.tieneIndice ? '${formatoDecimal(r.indice)}%' : '0.00',
          subtitulo: r.tieneIndice
              ? 'Sobre ${r.creditosCursados} créditos finalizados'
              : 'No existen resultados definitivos',
          icono: Icons.workspace_premium,
          color: Colors.indigo,
          ancho: 210,
        ),
        IndicadorCard(
          titulo: 'Créditos aprobados',
          valor: '${r.creditosAprobados}',
          icono: Icons.school,
          color: Colors.teal,
          ancho: 210,
        ),
        IndicadorCard(
          titulo: 'Aprobadas',
          valor: '${r.aprobadas}',
          icono: Icons.check_circle,
          color: Colors.green.shade700,
          ancho: 170,
        ),
        IndicadorCard(
          titulo: 'Reprobadas',
          valor: '${r.reprobadas}',
          icono: Icons.cancel,
          color: Colors.red.shade700,
          ancho: 170,
        ),
        IndicadorCard(
          titulo: 'Retiradas',
          valor: '${r.retiradas}',
          icono: Icons.remove_circle,
          color: Colors.grey.shade700,
          ancho: 170,
        ),
        IndicadorCard(
          titulo: 'En curso',
          valor: '${r.enCurso}',
          icono: Icons.pending_actions,
          color: Colors.blue.shade700,
          ancho: 170,
        ),
      ],
    );
  }
}

/// Encabezado con los datos del estudiante y su carrera.
class EncabezadoEstudiante extends StatelessWidget {
  final HistorialAcademico historial;
  final List<Widget> acciones;
  const EncabezadoEstudiante({
    super.key,
    required this.historial,
    this.acciones = const [],
  });

  @override
  Widget build(BuildContext context) {
    final e = historial.estudiante;
    final tema = Theme.of(context);
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 20,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: tema.colorScheme.primary,
              child: Text(e.iniciales,
                  style: const TextStyle(color: Colors.white, fontSize: 22)),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(e.nombreCompleto,
                            style: tema.textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 8),
                      EstadoBadge(e.activo ? 'activo' : 'inactivo', compacto: true),
                    ],
                  ),
                  Text('Cuenta ${e.numeroCuenta}'),
                  Text(
                    '${historial.carrera?.nombre ?? 'Carrera no encontrada'}'
                    '${historial.carrera != null && !historial.carrera!.activo ? ' (inactiva)' : ''}',
                  ),
                  Text('${e.correo} · ${e.telefono}', style: tema.textTheme.bodySmall),
                  Text('Ingreso: ${formatoFecha(e.fechaIngreso)}',
                      style: tema.textTheme.bodySmall),
                ],
              ),
            ),
            ...acciones,
          ],
        ),
      ),
    );
  }
}

/// Historial organizado por período académico.
class HistorialPorPeriodoView extends StatelessWidget {
  final HistorialAcademico historial;
  const HistorialPorPeriodoView({super.key, required this.historial});

  @override
  Widget build(BuildContext context) {
    final periodos = historial.periodos;
    if (periodos.isEmpty) {
      return const EstadoVacio(
        mensaje: 'El estudiante no tiene matrículas registradas.',
        icono: Icons.history_toggle_off,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final p in periodos) _TablaPeriodo(periodo: p, registros: historial.delPeriodo(p)),
      ],
    );
  }
}

class _TablaPeriodo extends StatelessWidget {
  final String periodo;
  final List<RegistroHistorial> registros;
  const _TablaPeriodo({required this.periodo, required this.registros});

  @override
  Widget build(BuildContext context) {
    final enCurso = registros.any((r) => r.matricula.estado == EstadoMatricula.matriculada);
    final creditos = registros
        .where((r) => r.matricula.estado != EstadoMatricula.retirada)
        .fold<int>(0, (a, r) => a + r.creditos);
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Icon(Icons.calendar_month, color: Theme.of(context).colorScheme.primary),
                Text('Período $periodo',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold)),
                Text('· $creditos créditos'),
                if (enCurso)
                  const Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text('En curso · resultados provisionales'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowHeight: 40,
                dataRowMinHeight: 44,
                dataRowMaxHeight: 60,
                columnSpacing: 18,
                columns: const [
                  DataColumn(label: Text('Asignatura')),
                  DataColumn(label: Text('Sección')),
                  DataColumn(label: Text('Créd.'), numeric: true),
                  DataColumn(label: Text('P1 /30'), numeric: true),
                  DataColumn(label: Text('P2 /30'), numeric: true),
                  DataColumn(label: Text('P3 /40'), numeric: true),
                  DataColumn(label: Text('Final'), numeric: true),
                  DataColumn(label: Text('Resultado')),
                  DataColumn(label: Text('Matrícula')),
                ],
                rows: registros.map((r) {
                  final c = r.calificacion;
                  final retirada = r.matricula.estado == EstadoMatricula.retirada;
                  return DataRow(cells: [
                    DataCell(Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r.nombreAsignatura),
                        Text(r.asignatura?.codigo ?? '',
                            style: Theme.of(context).textTheme.bodySmall),
                      ],
                    )),
                    DataCell(Text(r.seccion?.codigo ?? '—')),
                    DataCell(Text('${r.creditos}')),
                    DataCell(Text(retirada ? '—' : formatoNota(c?.parcial1))),
                    DataCell(Text(retirada ? '—' : formatoNota(c?.parcial2))),
                    DataCell(Text(retirada ? '—' : formatoNota(c?.parcial3))),
                    DataCell(Text(
                      retirada ? '—' : formatoNota(c?.notaFinalCalculada),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    )),
                    DataCell(EstadoBadge(
                      r.resultado,
                      compacto: true,
                      provisional: !r.esDefinitivo &&
                          !retirada &&
                          r.resultado != Resultado.pendiente,
                    )),
                    DataCell(EstadoBadge(r.matricula.estado, compacto: true)),
                  ]);
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../models/datos_academicos.dart';
import '../models/estudiante.dart';
import '../services/reportes_service.dart';
import '../utils/calculos_academicos.dart';
import '../utils/formatos.dart';
import '../widgets/estado_academico_badge.dart';
import '../widgets/estados_vista.dart';
import '../widgets/filtro_dropdown.dart';
import '../widgets/historial_view.dart';
import '../widgets/selector_estudiante.dart';

/// Pantalla 12: Reportes académicos generados desde Cloud Firestore.
class ReportesScreen extends StatefulWidget {
  const ReportesScreen({super.key});

  @override
  State<ReportesScreen> createState() => _ReportesScreenState();
}

class _ReportesScreenState extends State<ReportesScreen> {
  final Stream<DatosAcademicos> _stream = ReportesService().streamDatos();
  String? _periodo;
  bool _soloDefinitivos = true;
  Estudiante? _estudiante;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 6,
      child: Column(
        children: [
          Material(
            color: Theme.of(context).colorScheme.surface,
            child: const TabBar(
              isScrollable: true,
              tabs: [
                Tab(icon: Icon(Icons.groups), text: 'Estudiantes por carrera'),
                Tab(icon: Icon(Icons.fact_check), text: 'Matrículas por período'),
                Tab(icon: Icon(Icons.event_seat), text: 'Ocupación de secciones'),
                Tab(icon: Icon(Icons.menu_book), text: 'Rendimiento por asignatura'),
                Tab(icon: Icon(Icons.workspace_premium), text: 'Índice académico'),
                Tab(icon: Icon(Icons.person), text: 'Historial individual'),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<DatosAcademicos>(
              stream: _stream,
              builder: (context, snap) => construirAsync(snap, (datos) {
                final periodos = datos.periodos;
                final periodo = periodos.contains(_periodo) ? _periodo : null;
                Widget filtroPeriodo() => FiltroDropdown<String>(
                      etiqueta: 'Período',
                      valor: periodo,
                      opciones: periodos,
                      texto: (p) => p,
                      ancho: 170,
                      onChanged: (v) => setState(() => _periodo = v),
                    );
                return TabBarView(
                  children: [
                    _estudiantesPorCarrera(datos),
                    _matriculasPorPeriodo(datos),
                    _ocupacion(datos, periodo, filtroPeriodo()),
                    _rendimiento(datos, periodo, filtroPeriodo()),
                    _indices(datos),
                    _historial(datos),
                  ],
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _contenedor(String titulo, String descripcion, List<Widget> hijos, {Widget? filtros}) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(titulo,
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.bold)),
        Text(descripcion, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 12),
        if (filtros != null) ...[filtros, const SizedBox(height: 12)],
        ...hijos,
      ],
    );
  }

  Widget _tabla(List<DataColumn> columnas, List<DataRow> filas) => Card(
        elevation: 0,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(columns: columnas, rows: filas, columnSpacing: 24),
        ),
      );

  // 1. Estudiantes por carrera
  Widget _estudiantesPorCarrera(DatosAcademicos d) {
    final filas = d.estudiantesPorCarrera();
    final maximo = filas.fold<int>(1, (a, f) => f.total > a ? f.total : a);
    return _contenedor(
      'Estudiantes por carrera',
      'Cantidad de estudiantes activos e inactivos en cada carrera.',
      [
        _tabla(
          const [
            DataColumn(label: Text('Carrera')),
            DataColumn(label: Text('Estado')),
            DataColumn(label: Text('Activos'), numeric: true),
            DataColumn(label: Text('Inactivos'), numeric: true),
            DataColumn(label: Text('Total'), numeric: true),
          ],
          filas
              .map((f) => DataRow(cells: [
                    DataCell(Text('${f.carrera.nombre} (${f.carrera.codigo})')),
                    DataCell(EstadoBadge(f.carrera.activo ? 'activo' : 'inactivo', compacto: true)),
                    DataCell(Text('${f.activos}')),
                    DataCell(Text('${f.inactivos}')),
                    DataCell(Text('${f.total}',
                        style: const TextStyle(fontWeight: FontWeight.bold))),
                  ]))
              .toList(),
        ),
        const SizedBox(height: 16),
        for (final f in filas)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                SizedBox(width: 150, child: Text(f.carrera.codigo)),
                Expanded(
                  child: BarraProgreso(
                    porcentaje: porcentaje(f.total, maximo),
                    color: Colors.indigo,
                  ),
                ),
                SizedBox(width: 40, child: Text(' ${f.total}')),
              ],
            ),
          ),
      ],
    );
  }

  // 2. Matrículas por período
  Widget _matriculasPorPeriodo(DatosAcademicos d) {
    final filas = d.matriculasPorPeriodo();
    return _contenedor(
      'Matrículas por período',
      'Cantidad de matrículas activas, retiradas y finalizadas.',
      [
        if (filas.isEmpty) const EstadoVacio(mensaje: 'No existen matrículas registradas.'),
        if (filas.isNotEmpty)
          _tabla(
            const [
              DataColumn(label: Text('Período')),
              DataColumn(label: Text('Activas'), numeric: true),
              DataColumn(label: Text('Retiradas'), numeric: true),
              DataColumn(label: Text('Finalizadas'), numeric: true),
              DataColumn(label: Text('Total'), numeric: true),
            ],
            filas
                .map((f) => DataRow(cells: [
                      DataCell(Text(f.periodo)),
                      DataCell(Text('${f.activas}')),
                      DataCell(Text('${f.retiradas}')),
                      DataCell(Text('${f.finalizadas}')),
                      DataCell(Text('${f.total}',
                          style: const TextStyle(fontWeight: FontWeight.bold))),
                    ]))
                .toList(),
          ),
      ],
    );
  }

  // 3. Ocupación de secciones
  Widget _ocupacion(DatosAcademicos d, String? periodo, Widget filtro) {
    final secciones = d.seccionesDelPeriodo(periodo)
      ..sort((a, b) => b.porcentajeOcupacion.compareTo(a.porcentajeOcupacion));
    final totalMax = secciones.fold<int>(0, (a, s) => a + s.cupoMaximo);
    final totalOc = secciones.fold<int>(0, (a, s) => a + s.ocupados);
    return _contenedor(
      'Ocupación de secciones',
      'Cupos máximos, ocupados, disponibles y porcentaje de ocupación. '
          'Ocupación general: $totalOc/$totalMax (${formatoDecimal(porcentaje(totalOc, totalMax))}%).',
      [
        if (secciones.isEmpty) const EstadoVacio(mensaje: 'No hay secciones para el filtro seleccionado.'),
        if (secciones.isNotEmpty)
          _tabla(
            const [
              DataColumn(label: Text('Sección')),
              DataColumn(label: Text('Asignatura')),
              DataColumn(label: Text('Período')),
              DataColumn(label: Text('Estado')),
              DataColumn(label: Text('Máximo'), numeric: true),
              DataColumn(label: Text('Ocupados'), numeric: true),
              DataColumn(label: Text('Disponibles'), numeric: true),
              DataColumn(label: Text('% Ocupación')),
            ],
            secciones
                .map((s) => DataRow(cells: [
                      DataCell(Text(s.codigo)),
                      DataCell(Text(d.asignaturasPorId[s.asignaturaId]?.nombre ?? '—')),
                      DataCell(Text(s.periodo)),
                      DataCell(EstadoBadge(s.estado, compacto: true)),
                      DataCell(Text('${s.cupoMaximo}')),
                      DataCell(Text('${s.ocupados}')),
                      DataCell(Text('${s.cupoDisponible}')),
                      DataCell(SizedBox(
                        width: 150,
                        child: Row(children: [
                          Expanded(child: BarraProgreso(porcentaje: s.porcentajeOcupacion)),
                          const SizedBox(width: 6),
                          Text('${formatoDecimal(s.porcentajeOcupacion)}%'),
                        ]),
                      )),
                    ]))
                .toList(),
          ),
      ],
      filtros: filtro,
    );
  }

  // 4. Rendimiento por asignatura
  Widget _rendimiento(DatosAcademicos d, String? periodo, Widget filtro) {
    final filas = d.rendimientoPorAsignatura(periodo, soloDefinitivos: _soloDefinitivos);
    return _contenedor(
      'Rendimiento por asignatura',
      _soloDefinitivos
          ? 'Resultados DEFINITIVOS: solo matrículas finalizadas.'
          : 'Incluye resultados PROVISIONALES de secciones en curso (marcados como provisionales).',
      [
        if (filas.isEmpty) const EstadoVacio(mensaje: 'No existen resultados disponibles.'),
        if (filas.isNotEmpty)
          _tabla(
            const [
              DataColumn(label: Text('Asignatura')),
              DataColumn(label: Text('Promedio'), numeric: true),
              DataColumn(label: Text('Con nota'), numeric: true),
              DataColumn(label: Text('Aprobados'), numeric: true),
              DataColumn(label: Text('Reprobados'), numeric: true),
              DataColumn(label: Text('Pendientes'), numeric: true),
              DataColumn(label: Text('% Aprobación'), numeric: true),
              DataColumn(label: Text('Tipo')),
            ],
            filas
                .map((f) => DataRow(cells: [
                      DataCell(Text(f.asignatura.nombre)),
                      DataCell(Text(formatoDecimal(f.promedio),
                          style: const TextStyle(fontWeight: FontWeight.bold))),
                      DataCell(Text('${f.conNota}')),
                      DataCell(Text('${f.aprobados}')),
                      DataCell(Text('${f.reprobados}')),
                      DataCell(Text('${f.pendientes}')),
                      DataCell(Text('${formatoDecimal(f.porcentajeAprobacion)}%')),
                      DataCell(Text(f.incluyeProvisionales ? 'Provisional' : 'Definitivo',
                          style: TextStyle(
                              color: f.incluyeProvisionales
                                  ? Colors.orange.shade800
                                  : Colors.green.shade800))),
                    ]))
                .toList(),
          ),
      ],
      filtros: Wrap(
        spacing: 16,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          filtro,
          FilterChip(
            label: const Text('Solo resultados definitivos'),
            selected: _soloDefinitivos,
            onSelected: (v) => setState(() => _soloDefinitivos = v),
          ),
        ],
      ),
    );
  }

  // 5. Clasificación por índice académico
  Widget _indices(DatosAcademicos d) {
    final filas = d.clasificacionPorIndice();
    final porCategoria = <String, int>{for (final c in categoriasIndice) c: 0};
    for (final f in filas) {
      final c = clasificarIndice(f.resumen.indice);
      porCategoria[c] = (porCategoria[c] ?? 0) + 1;
    }
    return _contenedor(
      'Rendimiento académico por índice',
      'Clasificación de estudiantes según su índice académico definitivo '
          '(solo matrículas finalizadas). ${filas.length} estudiante(s) con índice.',
      [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: porCategoria.entries
              .map((e) => Chip(label: Text('${e.key}: ${e.value}')))
              .toList(),
        ),
        const SizedBox(height: 12),
        if (filas.isEmpty) const EstadoVacio(mensaje: 'No existen resultados definitivos.'),
        if (filas.isNotEmpty)
          _tabla(
            const [
              DataColumn(label: Text('#'), numeric: true),
              DataColumn(label: Text('Estudiante')),
              DataColumn(label: Text('Carrera')),
              DataColumn(label: Text('Índice'), numeric: true),
              DataColumn(label: Text('Créd. aprobados'), numeric: true),
              DataColumn(label: Text('Clasificación')),
            ],
            [
              for (var i = 0; i < filas.length; i++)
                DataRow(cells: [
                  DataCell(Text('${i + 1}')),
                  DataCell(Text('${filas[i].estudiante.nombreCompleto} (${filas[i].estudiante.numeroCuenta})')),
                  DataCell(Text(filas[i].carrera?.codigo ?? '—')),
                  DataCell(Text('${formatoDecimal(filas[i].resumen.indice)}%',
                      style: const TextStyle(fontWeight: FontWeight.bold))),
                  DataCell(Text('${filas[i].resumen.creditosAprobados}')),
                  DataCell(Text(clasificarIndice(filas[i].resumen.indice))),
                ]),
            ],
          ),
      ],
    );
  }

  // 6. Historial individual
  Widget _historial(DatosAcademicos d) {
    final h = _estudiante == null ? null : d.historialDe(_estudiante!.id);
    return _contenedor(
      'Historial individual',
      'Asignaturas cursadas, notas, resultados, créditos aprobados e índice académico.',
      [
        Align(
          alignment: Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SelectorEstudiante(
              seleccionado: _estudiante,
              onSeleccionado: (e) => setState(() => _estudiante = e),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (h == null)
          const EstadoVacio(
              icono: Icons.person_search, mensaje: 'Seleccione un estudiante.')
        else ...[
          EncabezadoEstudiante(historial: h),
          const SizedBox(height: 12),
          ResumenHistorialView(historial: h),
          const SizedBox(height: 12),
          HistorialPorPeriodoView(historial: h),
        ],
      ],
    );
  }
}

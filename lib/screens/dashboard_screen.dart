import 'package:flutter/material.dart';

import '../models/datos_academicos.dart';
import '../services/reportes_service.dart';
import '../utils/constantes.dart';
import '../utils/formatos.dart';
import '../widgets/app_shell.dart';
import '../widgets/estados_vista.dart';
import '../widgets/indicador_card.dart';

/// Pantalla 1: Dashboard académico con indicadores en tiempo real.
class DashboardScreen extends StatefulWidget {
  final ValueChanged<int>? onIrAModulo;
  const DashboardScreen({super.key, this.onIrAModulo});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final Stream<DatosAcademicos> _stream = ReportesService().streamDatos();
  String? _periodo;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<DatosAcademicos>(
        stream: _stream,
        builder: (context, snap) => construirAsync(snap, (datos) {
          if (datos.vacio) {
            return EstadoVacio(
              icono: Icons.dataset_outlined,
              mensaje:
                  'La base de datos está vacía.\nRegistre información o cargue los datos de prueba desde Herramientas.',
            );
          }
          final periodos = datos.periodos;
          final periodo = periodos.contains(_periodo)
              ? _periodo
              : (periodos.isNotEmpty ? periodos.first : null);
          final ind = datos.indicadores(periodo);
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _Encabezado(
                periodos: periodos,
                periodo: periodo,
                onPeriodo: (p) => setState(() => _periodo = p),
              ),
              const SizedBox(height: 16),
              const TituloSeccion('Institución'),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  IndicadorCard(
                    titulo: 'Carreras activas',
                    valor: '${ind.carrerasActivas}',
                    icono: Icons.account_balance,
                    color: Colors.indigo,
                  ),
                  IndicadorCard(
                    titulo: 'Estudiantes activos',
                    valor: '${ind.estudiantesActivos}',
                    icono: Icons.groups,
                    color: Colors.teal,
                  ),
                  IndicadorCard(
                    titulo: 'Asignaturas activas',
                    valor: '${ind.asignaturasActivas}',
                    icono: Icons.menu_book,
                    color: Colors.deepPurple,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TituloSeccion('Período ${periodo ?? '—'}'),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  IndicadorCard(
                    titulo: 'Secciones abiertas',
                    valor: '${ind.seccionesAbiertas}',
                    icono: Icons.lock_open,
                    color: Colors.green,
                  ),
                  IndicadorCard(
                    titulo: 'Matrículas activas',
                    valor: '${ind.matriculasActivas}',
                    icono: Icons.how_to_reg,
                    color: Colors.blue,
                  ),
                  IndicadorCard(
                    titulo: 'Estudiantes matriculados (sin duplicados)',
                    valor: '${ind.estudiantesMatriculados}',
                    icono: Icons.person_pin,
                    color: Colors.cyan.shade700,
                  ),
                  IndicadorCard(
                    titulo: 'Cupos disponibles en secciones abiertas',
                    valor: '${ind.cuposDisponibles}',
                    icono: Icons.event_seat,
                    color: Colors.orange.shade800,
                  ),
                  IndicadorCard(
                    titulo: 'Asignaturas aprobadas (finalizadas)',
                    valor: '${ind.aprobadasFinalizadas}',
                    icono: Icons.check_circle,
                    color: Colors.green.shade700,
                  ),
                  IndicadorCard(
                    titulo: 'Asignaturas reprobadas (finalizadas)',
                    valor: '${ind.reprobadasFinalizadas}',
                    icono: Icons.cancel,
                    color: Colors.red.shade700,
                  ),
                  IndicadorCard(
                    titulo: 'Promedio general de notas finales',
                    valor: ind.notasDefinitivas == 0
                        ? '0.00'
                        : formatoDecimal(ind.promedioDefinitivo),
                    subtitulo: ind.notasDefinitivas == 0
                        ? (ind.notasProvisionales == 0
                            ? 'Sin resultados disponibles'
                            : 'Provisional: ${formatoDecimal(ind.promedioProvisional)} (${ind.notasProvisionales} notas en curso)')
                        : 'Definitivo · ${ind.notasDefinitivas} notas finalizadas',
                    icono: Icons.insights,
                    color: Colors.brown,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _OcupacionPeriodo(datos: datos, periodo: periodo),
              const SizedBox(height: 16),
              if (widget.onIrAModulo != null)
                _AccesosRapidos(onIr: widget.onIrAModulo!),
            ],
          );
        }),
      ),
    );
  }
}

class _Encabezado extends StatelessWidget {
  final List<String> periodos;
  final String? periodo;
  final ValueChanged<String?> onPeriodo;
  const _Encabezado({
    required this.periodos,
    required this.periodo,
    required this.onPeriodo,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0B2A45), Color(0xFF0B3C5D), Color(0xFF155E75)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 16,
        spacing: 16,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: const LogoInstitucion(),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Período académico',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: 280, // ancho del selector
                child: DropdownButtonFormField<String>(
                  key: ValueKey('periodo-$periodo-${periodos.length}'),
                  value: periodos.contains(periodo) ? periodo : null,
                  isExpanded: true,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0B2A45),
                  ),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.calendar_month),
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  ),
                  items: periodos
                      .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                      .toList(),
                  onChanged: onPeriodo,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OcupacionPeriodo extends StatelessWidget {
  final DatosAcademicos datos;
  final String? periodo;
  const _OcupacionPeriodo({required this.datos, required this.periodo});

  @override
  Widget build(BuildContext context) {
    final secciones = datos
        .seccionesDelPeriodo(periodo)
        .where((s) => s.estado != EstadoSeccion.finalizada)
        .toList()
      ..sort((a, b) => b.porcentajeOcupacion.compareTo(a.porcentajeOcupacion));
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TituloSeccion('Ocupación de secciones en curso'),
            if (secciones.isEmpty)
              const Padding(
                padding: EdgeInsets.all(8),
                child: Text('No hay secciones en curso en este período.'),
              ),
            for (final s in secciones.take(8))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Text(
                        '${datos.asignaturasPorId[s.asignaturaId]?.nombre ?? s.codigo}\n${s.codigo} · ${s.estado}',
                        style: const TextStyle(fontSize: 12),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                        flex: 4,
                        child:
                            BarraProgreso(porcentaje: s.porcentajeOcupacion)),
                    SizedBox(
                      width: 56,
                      child: Text(
                        '${s.ocupados}/${s.cupoMaximo}',
                        textAlign: TextAlign.right,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AccesosRapidos extends StatelessWidget {
  final ValueChanged<int> onIr;
  const _AccesosRapidos({required this.onIr});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        FilledButton.icon(
          onPressed: () => onIr(5),
          icon: const Icon(Icons.app_registration),
          label: const Text('Nueva matrícula'),
        ),
        FilledButton.tonalIcon(
          onPressed: () => onIr(7),
          icon: const Icon(Icons.grading),
          label: const Text('Registrar calificaciones'),
        ),
        FilledButton.tonalIcon(
          onPressed: () => onIr(9),
          icon: const Icon(Icons.bar_chart),
          label: const Text('Ver reportes'),
        ),
      ],
    );
  }
}

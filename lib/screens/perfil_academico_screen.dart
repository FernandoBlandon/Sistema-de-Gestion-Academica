import 'package:flutter/material.dart';

import '../models/historial_academico.dart';
import '../services/estudiantes_service.dart';
import '../services/reportes_service.dart';
import '../utils/constantes.dart';
import '../utils/formatos.dart';
import '../utils/ui.dart';
import '../widgets/estado_academico_badge.dart';
import '../widgets/estados_vista.dart';
import '../widgets/historial_view.dart';
import 'estudiante_form_screen.dart';
import 'historial_academico_screen.dart';

/// Pantalla 5: Perfil académico individual (datos, matrículas, notas e índice).
class PerfilAcademicoScreen extends StatefulWidget {
  final String estudianteId;
  const PerfilAcademicoScreen({super.key, required this.estudianteId});

  @override
  State<PerfilAcademicoScreen> createState() => _PerfilAcademicoScreenState();
}

class _PerfilAcademicoScreenState extends State<PerfilAcademicoScreen> {
  late final Stream<HistorialAcademico?> _stream =
      ReportesService().streamHistorial(widget.estudianteId);

  Future<void> _cambiarEstado(HistorialAcademico h) async {
    try {
      await EstudiantesService().cambiarEstado(h.estudiante.id, !h.estudiante.activo);
      if (mounted) mostrarExito(context, 'Estado actualizado.');
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Perfil académico')),
      body: StreamBuilder<HistorialAcademico?>(
        stream: _stream,
        builder: (context, snap) => construirAsync(snap, (h) {
          if (h == null) {
            return const EstadoVacio(mensaje: 'El estudiante ya no existe.');
          }
          final enCurso = h.registros
              .where((r) => r.matricula.estado == EstadoMatricula.matriculada)
              .toList();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              EncabezadoEstudiante(
                historial: h,
                acciones: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => EstudianteFormScreen(estudiante: h.estudiante),
                        )),
                        icon: const Icon(Icons.edit),
                        label: const Text('Editar'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _cambiarEstado(h),
                        icon: Icon(h.estudiante.activo ? Icons.toggle_off : Icons.toggle_on),
                        label: Text(h.estudiante.activo ? 'Desactivar' : 'Activar'),
                      ),
                      FilledButton.icon(
                        onPressed: () => abrirPantalla(
                          context,
                          'Historial académico',
                          HistorialAcademicoScreen(estudianteIdInicial: h.estudiante.id),
                        ),
                        icon: const Icon(Icons.history_edu),
                        label: const Text('Historial completo'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ResumenHistorialView(historial: h),
              const SizedBox(height: 20),
              TituloSeccion('Asignaturas matriculadas actualmente (${enCurso.length})'),
              if (enCurso.isEmpty)
                const Card(
                  elevation: 0,
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No tiene asignaturas en curso.'),
                  ),
                ),
              for (final r in enCurso)
                Card(
                  elevation: 0,
                  child: ListTile(
                    leading: const Icon(Icons.book_outlined),
                    title: Text('${r.nombreAsignatura} · ${r.creditos} créditos'),
                    subtitle: Text(
                      '${r.seccion?.codigo ?? ''} · ${r.matricula.periodo} · ${r.seccion?.horario ?? ''} · ${r.seccion?.docente ?? ''}\n'
                      'P1: ${formatoNota(r.calificacion?.parcial1)}  P2: ${formatoNota(r.calificacion?.parcial2)}  '
                      'P3: ${formatoNota(r.calificacion?.parcial3)}  Final: ${formatoNota(r.calificacion?.notaFinalCalculada)}',
                    ),
                    isThreeLine: true,
                    trailing: EstadoBadge(r.resultado,
                        provisional: r.resultado != Resultado.pendiente, compacto: true),
                  ),
                ),
              const SizedBox(height: 16),
              _ListaPorResultado(
                titulo: 'Asignaturas aprobadas',
                icono: Icons.check_circle,
                color: Colors.green.shade700,
                registros: h.registros
                    .where((r) => r.esDefinitivo && r.resultado == Resultado.aprobado)
                    .toList(),
              ),
              _ListaPorResultado(
                titulo: 'Asignaturas reprobadas',
                icono: Icons.cancel,
                color: Colors.red.shade700,
                registros: h.registros
                    .where((r) => r.esDefinitivo && r.resultado == Resultado.reprobado)
                    .toList(),
              ),
              _ListaPorResultado(
                titulo: 'Asignaturas retiradas',
                icono: Icons.remove_circle,
                color: Colors.grey.shade700,
                registros: h.porResultado(Resultado.retirada),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _ListaPorResultado extends StatelessWidget {
  final String titulo;
  final IconData icono;
  final Color color;
  final List<RegistroHistorial> registros;
  const _ListaPorResultado({
    required this.titulo,
    required this.icono,
    required this.color,
    required this.registros,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      child: ExpansionTile(
        leading: Icon(icono, color: color),
        title: Text('$titulo (${registros.length})'),
        children: registros.isEmpty
            ? [const ListTile(title: Text('Sin registros.'))]
            : registros
                .map((r) => ListTile(
                      dense: true,
                      title: Text(r.nombreAsignatura),
                      subtitle: Text(
                          '${r.matricula.periodo} · ${r.seccion?.codigo ?? ''} · ${r.creditos} créditos'
                          '${r.matricula.observaciones.isNotEmpty ? ' · ${r.matricula.observaciones}' : ''}'),
                      trailing: Text(
                        r.resultado == Resultado.retirada
                            ? formatoFecha(r.matricula.fechaRetiro)
                            : formatoNota(r.calificacion?.notaFinalCalculada),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ))
                .toList(),
      ),
    );
  }
}

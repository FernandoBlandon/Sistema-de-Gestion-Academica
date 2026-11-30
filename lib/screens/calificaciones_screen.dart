import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/asignatura.dart';
import '../models/calificacion.dart';
import '../models/estudiante.dart';
import '../models/matricula.dart';
import '../models/seccion.dart';
import '../services/asignaturas_service.dart';
import '../services/calificaciones_service.dart';
import '../services/secciones_service.dart';
import '../utils/calculos_academicos.dart';
import '../utils/constantes.dart';
import '../utils/formatos.dart';
import '../utils/streams.dart';
import '../utils/ui.dart';
import '../utils/validaciones.dart';
import '../widgets/boton_carga.dart';
import '../widgets/estado_academico_badge.dart';
import '../widgets/estados_vista.dart';
import '../widgets/filtro_dropdown.dart';
import '../widgets/indicador_card.dart';

/// Pantalla 10: Registro de calificaciones por sección (Proceso 3).
class CalificacionesScreen extends StatefulWidget {
  const CalificacionesScreen({super.key});

  @override
  State<CalificacionesScreen> createState() => _CalificacionesScreenState();
}

class _CalificacionesScreenState extends State<CalificacionesScreen> {
  final _db = FirebaseFirestore.instance;
  final Stream<List<Seccion>> _secciones = SeccionesService().streamSecciones();
  final Stream<List<Asignatura>> _asignaturas = AsignaturasService().streamAsignaturas();

  String? _periodo;
  String? _asignaturaId;
  String? _seccionId;
  Stream<List<QuerySnapshot<Map<String, dynamic>>>>? _stream;

  void _seleccionarSeccion(String? id) {
    _seccionId = id;
    _stream = id == null
        ? null
        : combinarConsultas([
            _db.collection(Colecciones.secciones).where(FieldPath.documentId, isEqualTo: id),
            _db.collection(Colecciones.matriculas).where('seccionId', isEqualTo: id),
            _db.collection(Colecciones.calificaciones).where('seccionId', isEqualTo: id),
            _db.collection(Colecciones.estudiantes),
          ]);
  }

  Future<void> _finalizar(Seccion s) async {
    final ok = await confirmar(
      context,
      titulo: 'Finalizar sección',
      mensaje: 'Las matrículas activas de ${s.codigo} pasarán a finalizadas y las notas quedarán bloqueadas. ¿Continuar?',
      textoConfirmar: 'Finalizar',
      peligroso: true,
    );
    if (!ok) return;
    try {
      final n = await SeccionesService().finalizar(s.id);
      if (mounted) mostrarExito(context, 'Sección finalizada ($n matrículas).');
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Asignatura>>(
      stream: _asignaturas,
      builder: (context, snapA) {
        final nombreAsig = {for (final a in snapA.data ?? const <Asignatura>[]) a.id: a.nombre};
        return StreamBuilder<List<Seccion>>(
          stream: _secciones,
          builder: (context, snapS) {
            final todas = snapS.data ?? const <Seccion>[];
            final periodos = ordenarPeriodosDesc(todas.map((s) => s.periodo));
            final delPeriodo = todas.where((s) => s.periodo == _periodo).toList();
            final asigIds = delPeriodo.map((s) => s.asignaturaId).toSet().toList()
              ..sort((a, b) => (nombreAsig[a] ?? a).compareTo(nombreAsig[b] ?? b));
            final seccionesAsig =
                delPeriodo.where((s) => s.asignaturaId == _asignaturaId).toList();
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      FiltroDropdown<String>(
                        etiqueta: '1. Período',
                        valor: _periodo,
                        opciones: periodos,
                        texto: (p) => p,
                        permitirTodos: false,
                        ancho: 160,
                        onChanged: (v) => setState(() {
                          _periodo = v;
                          _asignaturaId = null;
                          _seleccionarSeccion(null);
                        }),
                      ),
                      FiltroDropdown<String>(
                        etiqueta: '2. Asignatura',
                        valor: _asignaturaId,
                        opciones: asigIds,
                        texto: (id) => nombreAsig[id] ?? id,
                        permitirTodos: false,
                        ancho: 260,
                        onChanged: (v) => setState(() {
                          _asignaturaId = v;
                          final secs = delPeriodo.where((s) => s.asignaturaId == v).toList();
                          _seleccionarSeccion(secs.length == 1 ? secs.first.id : null);
                        }),
                      ),
                      FiltroDropdown<String>(
                        etiqueta: '3. Sección',
                        valor: _seccionId,
                        opciones: seccionesAsig.map((s) => s.id).toList(),
                        texto: (id) {
                          final s = seccionesAsig.firstWhere((x) => x.id == id);
                          return '${s.codigo} (${s.estado})';
                        },
                        permitirTodos: false,
                        ancho: 260,
                        onChanged: (v) => setState(() => _seleccionarSeccion(v)),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _stream == null
                      ? const EstadoVacio(
                          icono: Icons.grading,
                          mensaje: 'Seleccione el período, la asignatura y la sección\npara registrar calificaciones.',
                        )
                      : StreamBuilder<List<QuerySnapshot<Map<String, dynamic>>>>(
                          key: ValueKey(_seccionId),
                          stream: _stream,
                          builder: (context, snap) => construirAsync(
                            snap,
                            (s) => _construirTabla(s, nombreAsig),
                          ),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _construirTabla(
      List<QuerySnapshot<Map<String, dynamic>>> s, Map<String, String> nombreAsig) {
    if (s[0].docs.isEmpty) return const EstadoVacio(mensaje: 'La sección ya no existe.');
    final seccion = Seccion.fromDoc(s[0].docs.first);
    final matriculas = s[1].docs.map(Matricula.fromDoc).toList();
    final cals = {for (final c in s[2].docs.map(Calificacion.fromDoc)) c.matriculaId: c};
    final estudiantes = {for (final d in s[3].docs) d.id: Estudiante.fromDoc(d)};
    matriculas.sort((a, b) {
      final ra = a.estado == EstadoMatricula.retirada ? 1 : 0;
      final rb = b.estado == EstadoMatricula.retirada ? 1 : 0;
      if (ra != rb) return ra.compareTo(rb);
      return (estudiantes[a.estudianteId]?.apellidos ?? '')
          .compareTo(estudiantes[b.estudianteId]?.apellidos ?? '');
    });
    final est = calcularEstadisticasSeccion(matriculas, cals);
    final finalizada = seccion.estado == EstadoSeccion.finalizada;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        Card(
          elevation: 0,
          child: ListTile(
            title: Text('${nombreAsig[seccion.asignaturaId] ?? ''} · ${seccion.codigo}'),
            subtitle: Text('${seccion.docente} · ${seccion.horario} · ${seccion.aula}'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                EstadoBadge(seccion.estado),
                if (seccion.estado == EstadoSeccion.cerrada) ...[
                  const SizedBox(width: 8),
                  BotonCarga(
                    texto: 'Finalizar',
                    icono: Icons.verified,
                    tonal: true,
                    onPressed: () => _finalizar(seccion),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (finalizada)
          Card(
            color: Colors.blueGrey.shade50,
            elevation: 0,
            child: const ListTile(
              leading: Icon(Icons.lock),
              title: Text('Sección finalizada: las calificaciones son definitivas y no admiten modificaciones.'),
            ),
          ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            IndicadorCard(
              titulo: 'Promedio de la sección${finalizada ? '' : ' (provisional)'}',
              valor: formatoDecimal(est.promedio),
              icono: Icons.insights,
              color: Colors.brown,
              ancho: 210,
            ),
            IndicadorCard(
              titulo: 'Aprobados',
              valor: '${est.aprobados}',
              icono: Icons.check_circle,
              color: Colors.green.shade700,
              ancho: 160,
            ),
            IndicadorCard(
              titulo: 'Reprobados',
              valor: '${est.reprobados}',
              icono: Icons.cancel,
              color: Colors.red.shade700,
              ancho: 160,
            ),
            IndicadorCard(
              titulo: 'Pendientes',
              valor: '${est.pendientes}',
              icono: Icons.hourglass_bottom,
              color: Colors.amber.shade800,
              ancho: 160,
            ),
            IndicadorCard(
              titulo: 'Porcentaje de aprobación',
              valor: '${formatoDecimal(est.porcentajeAprobacion)}%',
              icono: Icons.percent,
              color: Colors.teal,
              ancho: 210,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'P1 máx. 30 · P2 máx. 30 · P3 máx. 40. Deje vacío un parcial pendiente; el 0 es una nota registrada. '
          'La nota final y el resultado se calculan automáticamente.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        if (matriculas.isEmpty)
          const EstadoVacio(mensaje: 'No hay estudiantes matriculados en esta sección.'),
        for (final m in matriculas)
          FilaCalificacion(
            key: ValueKey(m.id),
            matricula: m,
            estudiante: estudiantes[m.estudianteId],
            calificacion: cals[m.id],
            seccionFinalizada: finalizada,
          ),
      ],
    );
  }
}

/// Fila editable de calificaciones de un estudiante.
class FilaCalificacion extends StatefulWidget {
  final Matricula matricula;
  final Estudiante? estudiante;
  final Calificacion? calificacion;
  final bool seccionFinalizada;

  const FilaCalificacion({
    super.key,
    required this.matricula,
    required this.estudiante,
    required this.calificacion,
    required this.seccionFinalizada,
  });

  @override
  State<FilaCalificacion> createState() => _FilaCalificacionState();
}

class _FilaCalificacionState extends State<FilaCalificacion> {
  final _p1 = TextEditingController();
  final _p2 = TextEditingController();
  final _p3 = TextEditingController();
  bool _modificado = false;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void didUpdateWidget(covariant FilaCalificacion old) {
    super.didUpdateWidget(old);
    // Refleja cambios hechos desde otro dispositivo si no hay edición local.
    if (!_modificado) _cargar();
  }

  void _cargar() {
    final c = widget.calificacion;
    _asignar(_p1, _texto(c?.parcial1));
    _asignar(_p2, _texto(c?.parcial2));
    _asignar(_p3, _texto(c?.parcial3));
  }

  void _asignar(TextEditingController ctrl, String valor) {
    if (ctrl.text != valor) ctrl.text = valor;
  }

  String _texto(double? v) => v == null ? '' : formatoNota(v);

  @override
  void dispose() {
    _p1.dispose();
    _p2.dispose();
    _p3.dispose();
    super.dispose();
  }

  bool get _editable =>
      !widget.seccionFinalizada && widget.matricula.estado == EstadoMatricula.matriculada;

  Future<void> _guardar() async {
    final (v1, e1) = Validaciones.parsearParcial(_p1.text, ReglasNotas.maxParcial1);
    final (v2, e2) = Validaciones.parsearParcial(_p2.text, ReglasNotas.maxParcial2);
    final (v3, e3) = Validaciones.parsearParcial(_p3.text, ReglasNotas.maxParcial3);
    final error = e1 ?? e2 ?? e3;
    if (error != null) {
      mostrarError(context, 'Revise las notas: $error.');
      return;
    }
    try {
      await CalificacionesService().registrar(
        matriculaId: widget.matricula.id,
        parcial1: v1,
        parcial2: v2,
        parcial3: v3,
      );
      if (!mounted) return;
      setState(() => _modificado = false);
      mostrarExito(context,
          'Notas guardadas para ${widget.estudiante?.nombreCompleto ?? 'el estudiante'}.');
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  Widget _campo(TextEditingController c, String etiqueta, double maximo) {
    final (_, error) = Validaciones.parsearParcial(c.text, maximo);
    return SizedBox(
      width: 92,
      child: TextField(
        controller: c,
        enabled: _editable,
        textAlign: TextAlign.center,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: etiqueta,
          hintText: '—',
          isDense: true,
          errorText: error,
          errorMaxLines: 2,
        ),
        onChanged: (_) => setState(() => _modificado = true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.matricula;
    final e = widget.estudiante;
    final retirada = m.estado == EstadoMatricula.retirada;

    // Vista previa calculada con lo que está escrito (no se guarda hasta confirmar).
    final (v1, _) = Validaciones.parsearParcial(_p1.text, ReglasNotas.maxParcial1);
    final (v2, _) = Validaciones.parsearParcial(_p2.text, ReglasNotas.maxParcial2);
    final (v3, _) = Validaciones.parsearParcial(_p3.text, ReglasNotas.maxParcial3);
    final notaFinal = calcularNotaFinal(v1, v2, v3);
    final resultado = retirada ? Resultado.retirada : determinarResultado(v1, v2, v3);

    return Card(
      elevation: 0,
      color: retirada ? Colors.grey.shade100 : null,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 240,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e?.nombreCompleto ?? 'Estudiante no encontrado',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text('Cuenta ${e?.numeroCuenta ?? '—'}',
                      style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 4),
                  EstadoBadge(m.estado, compacto: true),
                ],
              ),
            ),
            if (retirada)
              const Text('Matrícula retirada: no admite calificaciones.',
                  style: TextStyle(color: Colors.grey))
            else ...[
              _campo(_p1, 'P1 /30', ReglasNotas.maxParcial1),
              _campo(_p2, 'P2 /30', ReglasNotas.maxParcial2),
              _campo(_p3, 'P3 /40', ReglasNotas.maxParcial3),
              SizedBox(
                width: 90,
                child: Column(
                  children: [
                    const Text('Final', style: TextStyle(fontSize: 12)),
                    Text(
                      formatoNota(notaFinal),
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              EstadoBadge(
                resultado,
                provisional: !widget.seccionFinalizada && resultado != Resultado.pendiente,
              ),
              if (_editable)
                BotonCarga(
                  texto: _modificado ? 'Guardar' : 'Guardado',
                  icono: Icons.save,
                  onPressed: _modificado ? _guardar : null,
                ),
            ],
          ],
        ),
      ),
    );
  }
}

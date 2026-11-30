import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/asignatura.dart';
import '../models/carrera.dart';
import '../models/estudiante.dart';
import '../models/matricula.dart';
import '../models/seccion.dart';
import '../services/matriculas_service.dart';
import '../services/secciones_service.dart';
import '../utils/calculos_academicos.dart';
import '../utils/constantes.dart';
import '../utils/horarios.dart';
import '../utils/streams.dart';
import '../utils/ui.dart';
import '../widgets/boton_carga.dart';
import '../widgets/estado_academico_badge.dart';
import '../widgets/estados_vista.dart';
import '../widgets/filtro_dropdown.dart';
import '../widgets/selector_estudiante.dart';

/// Pantalla 8: Proceso de matrícula (Proceso 1).
class NuevaMatriculaScreen extends StatefulWidget {
  const NuevaMatriculaScreen({super.key});

  @override
  State<NuevaMatriculaScreen> createState() => _NuevaMatriculaScreenState();
}

class _NuevaMatriculaScreenState extends State<NuevaMatriculaScreen> {
  final _db = FirebaseFirestore.instance;
  final Stream<List<Seccion>> _todasSecciones = SeccionesService().streamSecciones();

  Estudiante? _estudiante;
  String? _periodo;
  Stream<List<QuerySnapshot<Map<String, dynamic>>>>? _stream;

  /// asignaturaId -> seccionId seleccionada
  final Map<String, String> _seleccion = {};

  void _actualizarConsulta() {
    _seleccion.clear();
    final e = _estudiante;
    final p = _periodo;
    if (e == null || p == null) {
      _stream = null;
      return;
    }
    _stream = combinarConsultas([
      _db.collection(Colecciones.estudiantes).where(FieldPath.documentId, isEqualTo: e.id),
      _db.collection(Colecciones.carreras).where(FieldPath.documentId, isEqualTo: e.carreraId),
      _db.collection(Colecciones.asignaturas).where('carreraId', isEqualTo: e.carreraId),
      _db.collection(Colecciones.secciones).where('periodo', isEqualTo: p),
      _db.collection(Colecciones.matriculas).where('estudianteId', isEqualTo: e.id),
    ]);
  }

  Future<void> _confirmar(
      Estudiante est, List<(Asignatura, Seccion)> elegidas, int creditos) async {
    final ok = await confirmar(
      context,
      titulo: 'Confirmar matrícula',
      mensaje: 'Se matricularán ${elegidas.length} asignatura(s) ($creditos créditos) '
          'para ${est.nombreCompleto} en el período $_periodo:\n\n'
          '${elegidas.map((x) => '• ${x.$1.nombre} — ${x.$2.codigo} (${x.$2.horario})').join('\n')}',
      textoConfirmar: 'Matricular',
    );
    if (!ok) return;
    try {
      final n = await MatriculasService().matricular(
        estudianteId: est.id,
        periodo: _periodo!,
        seccionIds: elegidas.map((x) => x.$2.id).toList(),
      );
      if (!mounted) return;
      setState(() => _seleccion.clear());
      mostrarExito(context, 'Matrícula registrada: $n asignatura(s).');
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: StreamBuilder<List<Seccion>>(
            stream: _todasSecciones,
            builder: (context, snap) {
              final todas = snap.data ?? const <Seccion>[];
              final periodos = ordenarPeriodosDesc(todas
                  .where((s) => s.estado == EstadoSeccion.abierta)
                  .map((s) => s.periodo));
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: SelectorEstudiante(
                      soloActivos: true,
                      etiqueta: 'Estudiante activo',
                      seleccionado: _estudiante,
                      onSeleccionado: (e) => setState(() {
                        _estudiante = e;
                        _periodo ??= periodos.isNotEmpty ? periodos.first : null;
                        _actualizarConsulta();
                      }),
                    ),
                  ),
                  FiltroDropdown<String>(
                    etiqueta: 'Período académico',
                    valor: _periodo,
                    opciones: periodos,
                    texto: (p) => p,
                    permitirTodos: false,
                    ancho: 200,
                    onChanged: (v) => setState(() {
                      _periodo = v;
                      _actualizarConsulta();
                    }),
                  ),
                  if (snap.hasData && periodos.isEmpty)
                    const Text('No hay secciones abiertas en ningún período.'),
                ],
              );
            },
          ),
        ),
        Expanded(
          child: _stream == null
              ? const EstadoVacio(
                  icono: Icons.app_registration,
                  mensaje: 'Seleccione un estudiante activo y el período académico\npara ver la oferta disponible de su carrera.',
                )
              : StreamBuilder<List<QuerySnapshot<Map<String, dynamic>>>>(
                  key: ValueKey('${_estudiante?.id}-$_periodo'),
                  stream: _stream,
                  builder: (context, snap) => construirAsync(snap, _construirOferta),
                ),
        ),
      ],
    );
  }

  Widget _construirOferta(List<QuerySnapshot<Map<String, dynamic>>> s) {
    if (s[0].docs.isEmpty) {
      return const EstadoVacio(mensaje: 'El estudiante ya no existe.');
    }
    final periodo = _periodo!;
    final est = Estudiante.fromDoc(s[0].docs.first);
    final carrera = s[1].docs.isEmpty ? null : Carrera.fromDoc(s[1].docs.first);
    final asignaturas = s[2].docs.map(Asignatura.fromDoc).toList()
      ..sort((a, b) {
        final n = a.nivel.compareTo(b.nivel);
        return n != 0 ? n : a.nombre.compareTo(b.nombre);
      });
    final secciones = s[3].docs.map(Seccion.fromDoc).toList()
      ..sort((a, b) => a.codigo.compareTo(b.codigo));
    final matriculas = s[4].docs.map(Matricula.fromDoc).toList();

    final seccionesPorId = {for (final x in secciones) x.id: x};
    final asignaturasPorId = {for (final a in asignaturas) a.id: a};

    // Limpia selecciones que ya no son válidas (p. ej. sección cerrada por otro usuario).
    _seleccion.removeWhere((asigId, secId) {
      final sec = seccionesPorId[secId];
      return sec == null || sec.estado != EstadoSeccion.abierta || sec.cupoDisponible <= 0;
    });

    final bloqueEstudiante = !est.activo
        ? 'El estudiante está inactivo y no puede matricularse.'
        : carrera == null
            ? 'La carrera del estudiante no existe.'
            : !carrera.activo
                ? 'La carrera ${carrera.nombre} está inactiva.'
                : null;

    final delPeriodo = {
      for (final m in matriculas.where((m) => m.periodo == periodo)) m.asignaturaId: m
    };
    final existentes = est.bloquesDelPeriodo(periodo);

    final elegidas = <(Asignatura, Seccion)>[
      for (final e in _seleccion.entries)
        if (asignaturasPorId[e.key] != null && seccionesPorId[e.value] != null)
          (asignaturasPorId[e.key]!, seccionesPorId[e.value]!),
    ];
    final creditos = elegidas.fold<int>(0, (a, x) => a + x.$1.creditos);

    String? motivoAsignatura(Asignatura a) {
      if (!a.activo) return 'Asignatura inactiva';
      if (est.asignaturasAprobadas.contains(a.id)) return 'Ya aprobada definitivamente';
      final m = delPeriodo[a.id];
      if (m != null) {
        if (m.estado == EstadoMatricula.retirada) return 'Retirada en este período';
        return 'Ya matriculada en este período';
      }
      return null;
    }

    String? motivoSeccion(Asignatura a, Seccion sec) {
      if (sec.estado != EstadoSeccion.abierta) return 'Sección ${sec.estado}';
      if (sec.cupoDisponible <= 0) return 'Sin cupos disponibles';
      for (final b in existentes) {
        if (hayTraslape(
            dias1: sec.dias,
            inicio1: sec.horaInicio,
            fin1: sec.horaFin,
            dias2: b.dias,
            inicio2: b.horaInicio,
            fin2: b.horaFin)) {
          return 'Choca con ${b.asignaturaNombre}';
        }
      }
      for (final x in elegidas) {
        if (x.$1.id == a.id) continue;
        if (hayTraslape(
            dias1: sec.dias,
            inicio1: sec.horaInicio,
            fin1: sec.horaFin,
            dias2: x.$2.dias,
            inicio2: x.$2.horaInicio,
            fin2: x.$2.horaFin)) {
          return 'Choca con ${x.$1.nombre} (seleccionada)';
        }
      }
      return null;
    }

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            children: [
              Card(
                elevation: 0,
                child: ListTile(
                  leading: const Icon(Icons.account_balance),
                  title: Text(carrera?.nombre ?? 'Carrera no encontrada'),
                  subtitle: Text(
                    '${est.nombreCompleto} · Cuenta ${est.numeroCuenta}\n'
                    'Matrículas activas en $periodo: ${existentes.length}',
                  ),
                  isThreeLine: true,
                  trailing: EstadoBadge(
                      (carrera?.activo ?? false) ? 'activo' : 'inactivo', compacto: true),
                ),
              ),
              if (bloqueEstudiante != null)
                Card(
                  color: Colors.red.shade50,
                  elevation: 0,
                  child: ListTile(
                    leading: Icon(Icons.block, color: Colors.red.shade700),
                    title: Text(bloqueEstudiante),
                  ),
                ),
              if (existentes.isNotEmpty) ...[
                const TituloSeccion('Horario actual del período'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: existentes
                      .map((b) => Chip(
                            avatar: const Icon(Icons.event, size: 16),
                            label: Text(
                                '${b.asignaturaNombre} · ${formatoHorario(b.dias, b.horaInicio, b.horaFin)}'),
                          ))
                      .toList(),
                ),
              ],
              const TituloSeccion('Asignaturas de la carrera y secciones disponibles'),
              if (asignaturas.isEmpty)
                const EstadoVacio(mensaje: 'La carrera no tiene asignaturas registradas.'),
              for (final a in asignaturas.where((a) => a.activo))
                _TarjetaAsignatura(
                  asignatura: a,
                  motivo: motivoAsignatura(a),
                  secciones: secciones.where((x) => x.asignaturaId == a.id).toList(),
                  seleccionada: _seleccion[a.id],
                  motivoSeccion: (sec) => motivoSeccion(a, sec),
                  habilitado: bloqueEstudiante == null,
                  onSeleccion: (secId) => setState(() {
                    if (secId == null || _seleccion[a.id] == secId) {
                      _seleccion.remove(a.id);
                    } else {
                      _seleccion[a.id] = secId;
                    }
                  }),
                ),
            ],
          ),
        ),
        Material(
          elevation: 8,
          color: Theme.of(context).colorScheme.surface,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      elegidas.isEmpty
                          ? 'Ninguna asignatura seleccionada'
                          : '${elegidas.length} asignatura(s) seleccionada(s) · $creditos créditos',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (elegidas.isNotEmpty)
                    TextButton(
                      onPressed: () => setState(() => _seleccion.clear()),
                      child: const Text('Limpiar'),
                    ),
                  const SizedBox(width: 8),
                  BotonCarga(
                    texto: 'Matricular',
                    icono: Icons.check,
                    onPressed: elegidas.isEmpty || bloqueEstudiante != null
                        ? null
                        : () => _confirmar(est, elegidas, creditos),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TarjetaAsignatura extends StatelessWidget {
  final Asignatura asignatura;
  final String? motivo;
  final List<Seccion> secciones;
  final String? seleccionada;
  final String? Function(Seccion) motivoSeccion;
  final bool habilitado;
  final ValueChanged<String?> onSeleccion;

  const _TarjetaAsignatura({
    required this.asignatura,
    required this.motivo,
    required this.secciones,
    required this.seleccionada,
    required this.motivoSeccion,
    required this.habilitado,
    required this.onSeleccion,
  });

  @override
  Widget build(BuildContext context) {
    final a = asignatura;
    final bloqueada = motivo != null;
    final esquema = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: seleccionada != null ? esquema.primary : esquema.outlineVariant,
          width: seleccionada != null ? 2 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${a.nombre} (${a.codigo})',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      color: bloqueada ? Colors.grey : null,
                    ),
                  ),
                ),
                Text('Nivel ${a.nivel} · ${a.creditos} créditos',
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
            if (bloqueada)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(children: [
                  Icon(Icons.info_outline, size: 16, color: Colors.grey.shade700),
                  const SizedBox(width: 6),
                  Text(motivo!, style: TextStyle(color: Colors.grey.shade700)),
                ]),
              )
            else if (secciones.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text('Sin secciones en este período.',
                    style: TextStyle(color: Colors.grey)),
              )
            else
              ...secciones.map((sec) {
                final m = motivoSeccion(sec);
                final elegida = seleccionada == sec.id;
                final disponible = m == null && habilitado;
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  enabled: disponible || elegida,
                  onTap: (disponible || elegida) ? () => onSeleccion(sec.id) : null,
                  leading: Icon(
                    elegida ? Icons.check_circle : Icons.radio_button_unchecked,
                    color: elegida ? esquema.primary : null,
                  ),
                  title: Text('${sec.codigo} · ${sec.horario}'),
                  subtitle: Text(
                    '${sec.docente} · ${sec.aula} · ${sec.cupoDisponible}/${sec.cupoMaximo} cupos'
                    '${m != null ? '\n⚠ $m' : ''}',
                  ),
                  trailing: EstadoBadge(sec.estado, compacto: true),
                );
              }),
          ],
        ),
      ),
    );
  }
}

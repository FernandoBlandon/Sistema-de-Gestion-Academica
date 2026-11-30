import 'package:flutter/material.dart';

import '../models/seccion.dart';
import '../utils/formatos.dart';
import 'estado_academico_badge.dart';
import 'estados_vista.dart';

class SeccionCard extends StatelessWidget {
  final Seccion seccion;
  final String nombreAsignatura;
  final VoidCallback? onTap;
  final Widget? acciones;

  const SeccionCard({
    super.key,
    required this.seccion,
    required this.nombreAsignatura,
    this.onTap,
    this.acciones,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final s = seccion;
    final (colorEstado, _) = EstadoBadge.estilo(s.estado);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colorEstado.withAlpha(120)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nombreAsignatura,
                          style: tema.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text('${s.codigo} · ${s.periodo}',
                            style: tema.textTheme.bodySmall),
                      ],
                    ),
                  ),
                  EstadoBadge(s.estado),
                  if (acciones != null) acciones!,
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 16,
                runSpacing: 4,
                children: [
                  _dato(Icons.person_outline, s.docente),
                  _dato(Icons.schedule, s.horario),
                  _dato(Icons.meeting_room_outlined, s.aula),
                ],
              ),
              const SizedBox(height: 10),
              BarraProgreso(porcentaje: s.porcentajeOcupacion),
              const SizedBox(height: 4),
              Text(
                '${s.ocupados}/${s.cupoMaximo} ocupados · ${s.cupoDisponible} disponibles · ${formatoDecimal(s.porcentajeOcupacion)}% de ocupación',
                style: tema.textTheme.labelSmall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dato(IconData icono, String texto) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 16, color: Colors.grey.shade700),
          const SizedBox(width: 4),
          Text(texto, style: const TextStyle(fontSize: 13)),
        ],
      );
}

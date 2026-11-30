import 'package:flutter/material.dart';

import '../utils/constantes.dart';
import '../utils/formatos.dart';

/// Etiqueta de color para estados de secciones, matrículas y resultados.
class EstadoBadge extends StatelessWidget {
  final String estado;
  final bool provisional;
  final bool compacto;

  const EstadoBadge(
    this.estado, {
    super.key,
    this.provisional = false,
    this.compacto = false,
  });

  static (Color, IconData) estilo(String estado) {
    switch (estado) {
      case EstadoSeccion.abierta:
        return (Colors.green.shade700, Icons.lock_open);
      case EstadoSeccion.cerrada:
        return (Colors.orange.shade800, Icons.lock_outline);
      case EstadoSeccion.finalizada: // también EstadoMatricula.finalizada
        return (Colors.blueGrey.shade700, Icons.verified_outlined);
      case EstadoMatricula.matriculada:
        return (Colors.blue.shade700, Icons.how_to_reg);
      case EstadoMatricula.retirada:
        return (Colors.grey.shade600, Icons.remove_circle_outline);
      case Resultado.aprobado:
        return (Colors.green.shade700, Icons.check_circle_outline);
      case Resultado.reprobado:
        return (Colors.red.shade700, Icons.cancel_outlined);
      case Resultado.pendiente:
        return (Colors.amber.shade800, Icons.hourglass_bottom);
      case 'activo':
        return (Colors.green.shade700, Icons.toggle_on_outlined);
      case 'inactivo':
        return (Colors.grey.shade600, Icons.toggle_off_outlined);
      default:
        return (Colors.grey.shade700, Icons.circle_outlined);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (color, icono) = estilo(estado);
    final texto = capitalizar(estado) + (provisional ? ' (prov.)' : '');
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: compacto ? 6 : 10, vertical: compacto ? 2 : 4),
      decoration: BoxDecoration(
        color: color.withAlpha(28),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withAlpha(110)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: compacto ? 12 : 14, color: color),
          const SizedBox(width: 4),
          Text(
            texto,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: compacto ? 11 : 12,
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../models/estudiante.dart';
import 'estado_academico_badge.dart';

class EstudianteCard extends StatelessWidget {
  final Estudiante estudiante;
  final String nombreCarrera;
  final VoidCallback? onTap;
  final Widget? trailing;

  const EstudianteCard({
    super.key,
    required this.estudiante,
    required this.nombreCarrera,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: esquema.outlineVariant),
      ),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor:
              estudiante.activo ? esquema.primaryContainer : Colors.grey.shade300,
          child: Text(estudiante.iniciales),
        ),
        title: Text(
          estudiante.nombreCompleto,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          'Cuenta ${estudiante.numeroCuenta} · $nombreCarrera',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            EstadoBadge(estudiante.activo ? 'activo' : 'inactivo', compacto: true),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}

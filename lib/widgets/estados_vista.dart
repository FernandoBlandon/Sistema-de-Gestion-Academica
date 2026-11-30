import 'package:flutter/material.dart';

import '../utils/ui.dart';

class Cargando extends StatelessWidget {
  final String mensaje;
  const Cargando({super.key, this.mensaje = 'Cargando información...'});

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 12),
            Text(mensaje),
          ],
        ),
      );
}

class EstadoVacio extends StatelessWidget {
  final String mensaje;
  final IconData icono;
  const EstadoVacio({
    super.key,
    required this.mensaje,
    this.icono = Icons.inbox_outlined,
  });

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icono, size: 56, color: Theme.of(context).colorScheme.outline),
              const SizedBox(height: 12),
              Text(mensaje, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
}

class VistaError extends StatelessWidget {
  final Object error;
  const VistaError(this.error, {super.key});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off, size: 56, color: Colors.red.shade400),
              const SizedBox(height: 12),
              Text(
                'No se pudo cargar la información',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(mensajeError(error), textAlign: TextAlign.center),
            ],
          ),
        ),
      );
}

/// Construye la vista estándar de un AsyncSnapshot (error / cargando / datos).
Widget construirAsync<T>(
  AsyncSnapshot<T> snap,
  Widget Function(T datos) builder, {
  String mensajeCarga = 'Cargando información...',
}) {
  if (snap.hasError) return VistaError(snap.error!);
  if (!snap.hasData) return Cargando(mensaje: mensajeCarga);
  return builder(snap.data as T);
}

/// Encabezado de sección dentro de una pantalla.
class TituloSeccion extends StatelessWidget {
  final String texto;
  final Widget? accion;
  const TituloSeccion(this.texto, {super.key, this.accion});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                texto,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            if (accion != null) accion!,
          ],
        ),
      );
}

/// Barra de progreso horizontal con etiqueta (para reportes de ocupación).
class BarraProgreso extends StatelessWidget {
  final double porcentaje; // 0..100
  final Color? color;
  const BarraProgreso({super.key, required this.porcentaje, this.color});

  @override
  Widget build(BuildContext context) {
    final p = (porcentaje / 100).clamp(0.0, 1.0);
    final c = color ??
        (porcentaje >= 100
            ? Colors.red.shade600
            : porcentaje >= 80
                ? Colors.orange.shade700
                : Colors.green.shade600);
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: LinearProgressIndicator(
        value: p,
        minHeight: 8,
        color: c,
        backgroundColor: c.withAlpha(35),
      ),
    );
  }
}

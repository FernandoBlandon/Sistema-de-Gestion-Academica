import 'package:flutter/material.dart';

/// Botón que se deshabilita y muestra un indicador mientras la operación
/// asíncrona está en curso. Evita operaciones duplicadas por clics repetidos.
class BotonCarga extends StatefulWidget {
  final String texto;
  final IconData? icono;
  final Future<void> Function()? onPressed;
  final bool tonal;
  final bool peligroso;

  const BotonCarga({
    super.key,
    required this.texto,
    required this.onPressed,
    this.icono,
    this.tonal = false,
    this.peligroso = false,
  });

  @override
  State<BotonCarga> createState() => _BotonCargaState();
}

class _BotonCargaState extends State<BotonCarga> {
  bool _cargando = false;

  Future<void> _ejecutar() async {
    if (_cargando || widget.onPressed == null) return;
    setState(() => _cargando = true);
    try {
      await widget.onPressed!();
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final contenido = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_cargando)
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        else if (widget.icono != null)
          Icon(widget.icono, size: 18),
        if (_cargando || widget.icono != null) const SizedBox(width: 8),
        Flexible(child: Text(widget.texto, overflow: TextOverflow.ellipsis)),
      ],
    );
    final accion = (_cargando || widget.onPressed == null) ? null : _ejecutar;
    if (widget.tonal) {
      return FilledButton.tonal(onPressed: accion, child: contenido);
    }
    return FilledButton(
      style: widget.peligroso
          ? FilledButton.styleFrom(backgroundColor: Colors.red.shade700)
          : null,
      onPressed: accion,
      child: contenido,
    );
  }
}

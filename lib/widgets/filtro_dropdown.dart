import 'package:flutter/material.dart';

/// Dropdown compacto para filtros. El valor null representa "Todos".
class FiltroDropdown<T> extends StatelessWidget {
  final String etiqueta;
  final T? valor;
  final List<T> opciones;
  final String Function(T) texto;
  final ValueChanged<T?> onChanged;
  final String textoTodos;
  final double ancho;
  final bool permitirTodos;

  const FiltroDropdown({
    super.key,
    required this.etiqueta,
    required this.valor,
    required this.opciones,
    required this.texto,
    required this.onChanged,
    this.textoTodos = 'Todos',
    this.ancho = 200,
    this.permitirTodos = true,
  });

  @override
  Widget build(BuildContext context) {
    final valorValido = opciones.contains(valor) ? valor : null;
    return SizedBox(
      width: ancho,
      child: DropdownButtonFormField<T?>(
        key: ValueKey('$etiqueta-$valorValido-${opciones.length}'),
        value: valorValido,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: etiqueta,
          isDense: true,
        ),
        items: [
          if (permitirTodos)
            DropdownMenuItem<T?>(value: null, child: Text(textoTodos)),
          ...opciones.map((o) => DropdownMenuItem<T?>(
                value: o,
                child: Text(texto(o), overflow: TextOverflow.ellipsis),
              )),
        ],
        onChanged: onChanged,
      ),
    );
  }
}

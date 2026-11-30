import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:flutter/material.dart';

import 'excepciones.dart';

/// Traduce cualquier error a un mensaje comprensible para el usuario.
String mensajeError(Object e) {
  if (e is ReglaNegocioException) return e.mensaje;
  if (e is FirebaseException) {
    switch (e.code) {
      case 'permission-denied':
        return 'Permiso denegado por las reglas de Firestore. Verifique las reglas de seguridad y su fecha de vencimiento.';
      case 'unavailable':
        return 'No hay conexión con Firebase. Revise su conexión a internet e intente de nuevo.';
      case 'aborted':
        return 'La operación entró en conflicto con otro cambio simultáneo. Intente nuevamente.';
      case 'deadline-exceeded':
        return 'Firebase tardó demasiado en responder. Intente nuevamente.';
      case 'not-found':
        return 'El documento solicitado ya no existe.';
      case 'failed-precondition':
        return 'La consulta requiere una configuración adicional en Firestore: ${e.message ?? ''}';
    }
    final msg = e.message ?? '';
    return msg.isNotEmpty ? msg : 'Error de Firebase (${e.code}).';
  }
  final t = e.toString();
  return t.startsWith('Exception: ') ? t.substring(11) : t;
}

void mostrarExito(BuildContext context, String mensaje) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Row(children: [
        const Icon(Icons.check_circle, color: Colors.white),
        const SizedBox(width: 12),
        Expanded(child: Text(mensaje)),
      ]),
      backgroundColor: Colors.green.shade700,
      behavior: SnackBarBehavior.floating,
    ));
}

void mostrarError(BuildContext context, Object error) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Row(children: [
        const Icon(Icons.error_outline, color: Colors.white),
        const SizedBox(width: 12),
        Expanded(child: Text(mensajeError(error))),
      ]),
      backgroundColor: Colors.red.shade700,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 6),
    ));
}

Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required String mensaje,
  String textoConfirmar = 'Confirmar',
  bool peligroso = false,
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(titulo),
      content: Text(mensaje),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: peligroso
              ? FilledButton.styleFrom(backgroundColor: Colors.red.shade700)
              : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(textoConfirmar),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// Diálogo que solicita un texto obligatorio (por ejemplo, motivo de retiro).
Future<String?> pedirTexto(
  BuildContext context, {
  required String titulo,
  required String mensaje,
  required String etiqueta,
  String textoConfirmar = 'Aceptar',
}) {
  final ctrl = TextEditingController();
  final formKey = GlobalKey<FormState>();
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(titulo),
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(mensaje),
            const SizedBox(height: 16),
            TextFormField(
              controller: ctrl,
              autofocus: true,
              maxLines: 2,
              decoration: InputDecoration(labelText: etiqueta),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Este campo es obligatorio.'
                  : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            if (formKey.currentState!.validate()) {
              Navigator.pop(ctx, ctrl.text.trim());
            }
          },
          child: Text(textoConfirmar),
        ),
      ],
    ),
  );
}

/// Abre una pantalla de módulo como ruta independiente con su propia AppBar.
Future<T?> abrirPantalla<T>(BuildContext context, String titulo, Widget cuerpo) {
  return Navigator.of(context).push<T>(MaterialPageRoute(
    builder: (_) => Scaffold(
      appBar: AppBar(title: Text(titulo)),
      body: cuerpo,
    ),
  ));
}

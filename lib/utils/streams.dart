import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

/// Combina varias consultas de Firestore en tiempo real. Emite la lista de
/// los últimos snapshots (en el mismo orden) cada vez que cualquiera cambia.
Stream<List<QuerySnapshot<Map<String, dynamic>>>> combinarConsultas(
  List<Query<Map<String, dynamic>>> consultas,
) {
  late StreamController<List<QuerySnapshot<Map<String, dynamic>>>> controller;
  final subs = <StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>[];
  final ultimos =
      List<QuerySnapshot<Map<String, dynamic>>?>.filled(consultas.length, null);

  controller = StreamController<List<QuerySnapshot<Map<String, dynamic>>>>(
    onListen: () {
      for (var i = 0; i < consultas.length; i++) {
        final indice = i;
        subs.add(consultas[indice].snapshots().listen(
          (snap) {
            ultimos[indice] = snap;
            if (ultimos.every((s) => s != null)) {
              controller.add(ultimos.map((s) => s!).toList());
            }
          },
          onError: controller.addError,
        ));
      }
    },
    onCancel: () async {
      for (final s in subs) {
        await s.cancel();
      }
      subs.clear();
    },
  );
  return controller.stream;
}

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'firebase_options.dart';
import 'utils/constantes.dart';
import 'widgets/app_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Object? errorInicio;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    errorInicio = e;
  }
  runApp(SgaApp(errorInicio: errorInicio));
}

class SgaApp extends StatelessWidget {
  final Object? errorInicio;
  const SgaApp({super.key, this.errorInicio});

  static const azul = Color(0xFF0B3C5D);
  static const dorado = Color(0xFFD9A441);

  @override
  Widget build(BuildContext context) {
    final esquema = ColorScheme.fromSeed(
      seedColor: azul,
      primary: azul,
      secondary: dorado,
    );
    return MaterialApp(
      title: '${AppInfo.siglas} · ${AppInfo.nombreSistema}',
      debugShowCheckedModeBanner: false,
      locale: const Locale('es'),
      supportedLocales: const [Locale('es'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: esquema,
        scaffoldBackgroundColor: const Color(0xFFF5F7FA),
        appBarTheme: const AppBarTheme(
          backgroundColor: azul,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          filled: true,
          fillColor: Colors.white,
        ),
      ),
      home: errorInicio == null
          ? const AppShell()
          : _ErrorConfiguracion(error: errorInicio!),
    );
  }
}

class _ErrorConfiguracion extends StatelessWidget {
  final Object error;
  const _ErrorConfiguracion({required this.error});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off, size: 64, color: Colors.redAccent),
                const SizedBox(height: 16),
                Text('No se pudo conectar con Firebase',
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 12),
                const Text(
                  'Ejecute "flutterfire configure" en la carpeta del proyecto para '
                  'generar lib/firebase_options.dart con la configuración de su '
                  'proyecto de Firebase y vuelva a iniciar la aplicación.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                SelectableText('$error',
                    style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

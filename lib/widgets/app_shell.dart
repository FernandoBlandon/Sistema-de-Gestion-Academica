import 'package:flutter/material.dart';

import '../screens/asignaturas_screen.dart';
import '../screens/calificaciones_screen.dart';
import '../screens/carreras_screen.dart';
import '../screens/dashboard_screen.dart';
import '../screens/estudiantes_screen.dart';
import '../screens/herramientas_screen.dart';
import '../screens/historial_academico_screen.dart';
import '../screens/matriculas_screen.dart';
import '../screens/nueva_matricula_screen.dart';
import '../screens/reportes_screen.dart';
import '../screens/secciones_screen.dart';
import '../utils/constantes.dart';

class _Modulo {
  final String titulo;
  final IconData icono;
  final String? grupo;
  const _Modulo(this.titulo, this.icono, [this.grupo]);
}

const _modulos = <_Modulo>[
  _Modulo('Dashboard', Icons.space_dashboard_outlined, 'General'),
  _Modulo('Carreras', Icons.account_balance_outlined, 'Administración'),
  _Modulo('Estudiantes', Icons.groups_outlined),
  _Modulo('Asignaturas', Icons.menu_book_outlined),
  _Modulo('Secciones', Icons.class_outlined),
  _Modulo('Nueva matrícula', Icons.app_registration, 'Procesos académicos'),
  _Modulo('Matrículas', Icons.fact_check_outlined),
  _Modulo('Calificaciones', Icons.grading_outlined),
  _Modulo('Historial académico', Icons.history_edu_outlined, 'Consultas'),
  _Modulo('Reportes', Icons.bar_chart_outlined),
  _Modulo('Herramientas', Icons.build_outlined, 'Sistema'),
];

/// Estructura principal: menú lateral en pantallas anchas y menú
/// desplegable (Drawer) en pantallas angostas.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _indice = 0;

  Widget _pantalla() {
    switch (_indice) {
      case 0:
        return DashboardScreen(onIrAModulo: _seleccionar);
      case 1:
        return const CarrerasScreen();
      case 2:
        return const EstudiantesScreen();
      case 3:
        return const AsignaturasScreen();
      case 4:
        return const SeccionesScreen();
      case 5:
        return const NuevaMatriculaScreen();
      case 6:
        return const MatriculasScreen();
      case 7:
        return const CalificacionesScreen();
      case 8:
        return const HistorialAcademicoScreen();
      case 9:
        return const ReportesScreen();
      default:
        return const HerramientasScreen();
    }
  }

  void _seleccionar(int i) => setState(() => _indice = i);

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.of(context).size.width;
    final esAncho = ancho >= 1000;
    return Scaffold(
      appBar: AppBar(
        title: Text(_modulos[_indice].titulo),
        actions: [
          if (ancho >= 600)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  AppInfo.nombreInstitucion,
                  style: TextStyle(
                    color:
                        Theme.of(context).colorScheme.onPrimary.withAlpha(200),
                  ),
                ),
              ),
            ),
        ],
      ),
      drawer: esAncho
          ? null
          : Drawer(
              child: _MenuLateral(
                indice: _indice,
                onSeleccion: (i) {
                  Navigator.pop(context);
                  _seleccionar(i);
                },
              ),
            ),
      body: Row(
        children: [
          if (esAncho)
            SizedBox(
              width: 260,
              child: _MenuLateral(indice: _indice, onSeleccion: _seleccionar),
            ),
          Expanded(
            child: KeyedSubtree(
              key: ValueKey(_indice),
              child: _pantalla(),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuLateral extends StatelessWidget {
  final int indice;
  final ValueChanged<int> onSeleccion;
  const _MenuLateral({required this.indice, required this.onSeleccion});

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Container(
      color: const Color(0xFF0B2A45),
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 24, 20, 16),
              child: LogoInstitucion(),
            ),
            const Divider(color: Colors.white24, height: 1),
            for (var i = 0; i < _modulos.length; i++) ...[
              if (_modulos[i].grupo != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
                  child: Text(
                    _modulos[i].grupo!.toUpperCase(),
                    style: const TextStyle(
                      color: Color(0xFFD9A441),
                      fontSize: 11,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 1),
                child: ListTile(
                  dense: true,
                  selected: i == indice,
                  selectedTileColor: Colors.white.withAlpha(30),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  leading: Icon(
                    _modulos[i].icono,
                    color:
                        i == indice ? const Color(0xFFD9A441) : Colors.white70,
                  ),
                  title: Text(
                    _modulos[i].titulo,
                    style: TextStyle(
                      color: i == indice ? Colors.white : Colors.white70,
                      fontWeight:
                          i == indice ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                  onTap: () => onSeleccion(i),
                ),
              ),
            ],
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                '${AppInfo.nombreSistema}\nDatos ficticios con fines académicos.',
                style: TextStyle(
                    color: esquema.onPrimary.withAlpha(120), fontSize: 11),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Logotipo de la institución ficticia.
class LogoInstitucion extends StatelessWidget {
  final bool claro;
  const LogoInstitucion({super.key, this.claro = true});

  @override
  Widget build(BuildContext context) {
    final colorTexto = claro ? Colors.white : const Color(0xFF0B2A45);
    return Row(
      children: [
        Container(
          width: 80,
          height: 60,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF0B2A45), width: 13),
          ),
          child: ClipOval(
            child: Image.asset(
              'assets/logo.png',
              fit: BoxFit.cover,
              // Si la imagen no se encuentra, se muestra un ícono de respaldo.
              errorBuilder: (_, __, ___) => Container(
                color: const Color(0xFF0B2A45),
                child: const Icon(Icons.park, color: Colors.white, size: 28),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppInfo.siglas,
                style: TextStyle(
                  color: colorTexto,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2,
                ),
              ),
              Text(
                AppInfo.nombreInstitucion,
                style:
                    TextStyle(color: colorTexto.withAlpha(200), fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

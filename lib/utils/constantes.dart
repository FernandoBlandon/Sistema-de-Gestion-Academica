/// Constantes globales del sistema académico.
class AppInfo {
  static const nombreInstitucion = 'Universidad Valle de Cedros';
  static const siglas = 'UVC';
  static const lema = 'Conocimiento que transforma';
  static const nombreSistema = 'Sistema Integral de Gestión Académica';
}

/// Nombres de las colecciones de Cloud Firestore.
class Colecciones {
  static const carreras = 'carreras';
  static const estudiantes = 'estudiantes';
  static const asignaturas = 'asignaturas';
  static const secciones = 'secciones';
  static const matriculas = 'matriculas';
  static const calificaciones = 'calificaciones';

  static const todas = [
    carreras,
    estudiantes,
    asignaturas,
    secciones,
    matriculas,
    calificaciones,
  ];
}

class EstadoSeccion {
  static const abierta = 'abierta';
  static const cerrada = 'cerrada';
  static const finalizada = 'finalizada';
  static const todos = [abierta, cerrada, finalizada];
}

class EstadoMatricula {
  static const matriculada = 'matriculada';
  static const retirada = 'retirada';
  static const finalizada = 'finalizada';
  static const todos = [matriculada, retirada, finalizada];
}

class Resultado {
  static const pendiente = 'pendiente';
  static const aprobado = 'aprobado';
  static const reprobado = 'reprobado';

  /// Solo para presentación (no se guarda en Firestore).
  static const retirada = 'retirada';
}

/// Reglas del sistema de evaluación (sección 8 de los lineamientos).
class ReglasNotas {
  static const double maxParcial1 = 30;
  static const double maxParcial2 = 30;
  static const double maxParcial3 = 40;
  static const double notaMaxima = 100;
  static const double notaAprobacion = 70;
}

class ReglasSecciones {
  static const int cupoMinimo = 1;
  static const int cupoMaximo = 50;
}

const List<String> diasSemana = [
  'Lunes',
  'Martes',
  'Miércoles',
  'Jueves',
  'Viernes',
  'Sábado',
];

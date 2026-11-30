import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/calculos_academicos.dart';
import '../utils/constantes.dart';
import '../utils/formatos.dart';
import 'matriculas_service.dart';

/// Carga un conjunto de datos ficticios y coherentes que cumple los mínimos
/// de la sección 15 de los lineamientos:
///  - 5 carreras (1 inactiva), 22 estudiantes (2 inactivos), 14 asignaturas
///  - 11 secciones en 2 períodos: 3 finalizadas, 1 cerrada, 1 abierta sin cupos
///  - 46 matrículas con 46 calificaciones (3 retiradas, 10 aprobadas y
///    4 reprobadas finalizadas, más de 5 pendientes en matrículas activas)
/// Los cupos disponibles y los resúmenes del estudiante se calculan a partir
/// de las matrículas, por lo que todo queda consistente.
class DatosPruebaService {
  final FirebaseFirestore _db;
  DatosPruebaService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  Future<Map<String, int>> contarDocumentos() async {
    final r = <String, int>{};
    for (final c in Colecciones.todas) {
      final a = await _db.collection(c).count().get();
      r[c] = a.count ?? 0;
    }
    return r;
  }

  /// Elimina todos los documentos de las seis colecciones.
  Future<void> borrarTodo() async {
    for (final c in Colecciones.todas) {
      final docs = await _db.collection(c).get();
      var batch = _db.batch();
      var n = 0;
      for (final d in docs.docs) {
        batch.delete(d.reference);
        n++;
        if (n == 400) {
          await batch.commit();
          batch = _db.batch();
          n = 0;
        }
      }
      if (n > 0) await batch.commit();
    }
  }

  Future<void> cargar() async {
    // ------------------------------------------------------------ Carreras
    final carreras = <String, Map<String, dynamic>>{
      'car_isi': {
        'codigo': 'ISI',
        'nombre': 'Ingeniería en Sistemas',
        'descripcion': 'Formación en desarrollo de software, redes y bases de datos.',
        'duracionAnios': 5,
        'activo': true,
      },
      'car_ade': {
        'codigo': 'ADE',
        'nombre': 'Administración de Empresas',
        'descripcion': 'Gestión, finanzas y mercadeo para organizaciones.',
        'duracionAnios': 4,
        'activo': true,
      },
      'car_der': {
        'codigo': 'DER',
        'nombre': 'Derecho',
        'descripcion': 'Ciencias jurídicas y sociales.',
        'duracionAnios': 5,
        'activo': true,
      },
      'car_psi': {
        'codigo': 'PSI',
        'nombre': 'Psicología',
        'descripcion': 'Estudio del comportamiento y los procesos mentales.',
        'duracionAnios': 5,
        'activo': true,
      },
      'car_arq': {
        'codigo': 'ARQ',
        'nombre': 'Arquitectura',
        'descripcion': 'Carrera en revisión curricular (inactiva).',
        'duracionAnios': 5,
        'activo': false,
      },
    };

    // --------------------------------------------------------- Asignaturas
    // id: [codigo, nombre, creditos, carreraId, nivel]
    final asigDef = <String, List<Object>>{
      'asg_prg1': ['ISI-101', 'Programación I', 4, 'car_isi', 1],
      'asg_mat': ['ISI-102', 'Matemática Discreta', 3, 'car_isi', 1],
      'asg_ing': ['ISI-103', 'Inglés Técnico', 2, 'car_isi', 1],
      'asg_bd': ['ISI-201', 'Bases de Datos', 4, 'car_isi', 2],
      'asg_red': ['ISI-202', 'Redes de Computadoras', 3, 'car_isi', 2],
      'asg_pmp': ['ISI-301', 'Programación Multiplataforma', 4, 'car_isi', 3],
      'asg_con1': ['ADE-101', 'Contabilidad I', 4, 'car_ade', 1],
      'asg_mic': ['ADE-102', 'Microeconomía', 3, 'car_ade', 1],
      'asg_mer': ['ADE-201', 'Mercadeo', 3, 'car_ade', 2],
      'asg_rom': ['DER-101', 'Derecho Romano', 4, 'car_der', 1],
      'asg_cons': ['DER-201', 'Derecho Constitucional', 4, 'car_der', 2],
      'asg_psg': ['PSI-101', 'Psicología General', 4, 'car_psi', 1],
      'asg_est': ['PSI-102', 'Estadística Aplicada', 3, 'car_psi', 1],
      'asg_neu': ['PSI-201', 'Neurociencias', 3, 'car_psi', 2],
    };

    // --------------------------------------------------------- Estudiantes
    // id: [nombres, apellidos, carreraId, activo, anioIngreso]
    final estDef = <String, List<Object>>{
      'est_01': ['Andrea Sofía', 'Castellanos Ríos', 'car_isi', true, 2025],
      'est_02': ['Luis Fernando', 'Mejía Paz', 'car_isi', true, 2025],
      'est_03': ['Carlos Eduardo', 'Zelaya Mendoza', 'car_isi', true, 2025],
      'est_04': ['María José', 'Fuentes Lagos', 'car_isi', true, 2025],
      'est_05': ['Diego Alejandro', 'Ortega Banegas', 'car_isi', true, 2025],
      'est_06': ['Valeria Isabel', 'Pineda Cruz', 'car_isi', true, 2025],
      'est_07': ['José Daniel', 'Rivera Soto', 'car_isi', true, 2026],
      'est_08': ['Camila Andrea', 'Aguilar Núñez', 'car_isi', true, 2026],
      'est_09': ['Kevin Josué', 'Turcios Matute', 'car_isi', true, 2026],
      'est_10': ['Gabriela María', 'Salgado Vega', 'car_isi', false, 2025],
      'est_11': ['Ricardo Antonio', 'Ferrera Lozano', 'car_ade', true, 2025],
      'est_12': ['Daniela Patricia', 'Morales Andino', 'car_ade', true, 2025],
      'est_13': ['Óscar Manuel', 'Bonilla Reyes', 'car_ade', true, 2025],
      'est_14': ['Paola Alejandra', 'Galeano Figueroa', 'car_ade', true, 2026],
      'est_15': ['Héctor Javier', 'Murillo Cáceres', 'car_ade', false, 2025],
      'est_16': ['Fernanda Lucía', 'Herrera Velásquez', 'car_der', true, 2026],
      'est_17': ['Marco Tulio', 'Espinal Oseguera', 'car_der', true, 2026],
      'est_18': ['Alejandra Beatriz', 'Romero Discua', 'car_der', true, 2026],
      'est_19': ['Samuel Isaac', 'Duarte Maradiaga', 'car_der', true, 2026],
      'est_20': ['Nicole Abigail', 'Sierra Padilla', 'car_psi', true, 2026],
      'est_21': ['Jorge Luis', 'Amador Euceda', 'car_psi', true, 2026],
      'est_22': ['Ana Gabriela', 'Cárcamo Rosales', 'car_psi', true, 2026],
    };

    // ----------------------------------------------------------- Secciones
    // id: [codigo, asignaturaId, docente, periodo, dias, inicio, fin, aula, cupoMax, estado]
    final secDef = <String, List<Object>>{
      // Período II-2026 (finalizadas)
      'sec_01': ['PRG1-0701-II26', 'asg_prg1', 'Ing. Roberto Valladares', 'II-2026', ['Lunes', 'Miércoles'], '07:00', '08:30', 'Lab. Cómputo 1', 30, EstadoSeccion.finalizada],
      'sec_02': ['MAT-0701-II26', 'asg_mat', 'Lic. Patricia Gómez', 'II-2026', ['Martes', 'Jueves'], '07:00', '08:30', 'Aula B-201', 30, EstadoSeccion.finalizada],
      'sec_03': ['CON1-1000-II26', 'asg_con1', 'Lic. Mario Hernández', 'II-2026', ['Lunes', 'Miércoles'], '10:00', '11:30', 'Aula C-105', 30, EstadoSeccion.finalizada],
      // Período III-2026 (en curso)
      'sec_04': ['BD-0700-III26', 'asg_bd', 'Ing. Claudia Ramos', 'III-2026', ['Lunes', 'Miércoles'], '07:00', '08:30', 'Lab. Cómputo 2', 3, EstadoSeccion.abierta],
      'sec_05': ['PMP-0700-III26', 'asg_pmp', 'Ing. Roberto Valladares', 'III-2026', ['Martes', 'Jueves'], '07:00', '08:30', 'Lab. Cómputo 1', 25, EstadoSeccion.cerrada],
      'sec_06': ['ING-0900-III26', 'asg_ing', 'Lic. Sarah Mitchell', 'III-2026', ['Lunes', 'Miércoles'], '09:00', '10:00', 'Aula A-102', 30, EstadoSeccion.abierta],
      'sec_07': ['RED-0900-III26', 'asg_red', 'Ing. Fernando López', 'III-2026', ['Martes', 'Jueves'], '09:00', '10:30', 'Lab. Redes', 25, EstadoSeccion.abierta],
      'sec_08': ['PRG1-0700-III26', 'asg_prg1', 'Ing. Claudia Ramos', 'III-2026', ['Viernes'], '07:00', '10:00', 'Lab. Cómputo 3', 20, EstadoSeccion.abierta],
      'sec_09': ['MIC-0800-III26', 'asg_mic', 'Msc. Julio Cerrato', 'III-2026', ['Lunes', 'Miércoles'], '08:00', '09:30', 'Aula C-201', 25, EstadoSeccion.abierta],
      'sec_10': ['CONS-1000-III26', 'asg_cons', 'Abg. Lourdes Midence', 'III-2026', ['Martes', 'Jueves'], '10:00', '11:30', 'Aula D-101', 30, EstadoSeccion.abierta],
      'sec_11': ['PSG-1300-III26', 'asg_psg', 'Msc. Elena Barahona', 'III-2026', ['Lunes', 'Miércoles'], '13:00', '14:30', 'Aula E-103', 30, EstadoSeccion.abierta],
    };

    // ---------------------------------------------------------- Matrículas
    const fin = EstadoMatricula.finalizada;
    const act = EstadoMatricula.matriculada;
    const ret = EstadoMatricula.retirada;
    // [estudianteId, seccionId, estado, p1, p2, p3]
    final matDef = <List<Object?>>[
      // sec_01 Programación I (II-2026, finalizada): 4 aprobados, 2 reprobados
      ['est_01', 'sec_01', fin, 25.0, 28.0, 35.0],
      ['est_02', 'sec_01', fin, 20.0, 22.0, 30.0],
      ['est_03', 'sec_01', fin, 15.0, 18.0, 25.0],
      ['est_04', 'sec_01', fin, 28.0, 29.0, 38.0],
      ['est_05', 'sec_01', fin, 18.0, 20.0, 28.0],
      ['est_10', 'sec_01', fin, 22.0, 24.0, 30.0],
      // sec_02 Matemática Discreta (II-2026, finalizada): 3 aprobados, 1 reprobado, 1 retiro
      ['est_01', 'sec_02', fin, 24.0, 26.0, 33.0],
      ['est_02', 'sec_02', fin, 27.0, 25.0, 36.0],
      ['est_04', 'sec_02', fin, 19.0, 21.0, 26.0],
      ['est_06', 'sec_02', fin, 21.0, 23.0, 31.0],
      ['est_07', 'sec_02', ret, null, null, null],
      // sec_03 Contabilidad I (II-2026, finalizada): 3 aprobados, 1 reprobado
      ['est_11', 'sec_03', fin, 26.0, 27.0, 37.0],
      ['est_12', 'sec_03', fin, 23.0, 20.0, 30.0],
      ['est_13', 'sec_03', fin, 14.0, 16.0, 22.0],
      ['est_15', 'sec_03', fin, 25.0, 25.0, 30.0],
      // sec_04 Bases de Datos (III-2026, abierta y sin cupos: 3/3)
      ['est_01', 'sec_04', act, null, null, null],
      ['est_02', 'sec_04', act, null, null, null],
      ['est_04', 'sec_04', act, null, null, null],
      // sec_05 Programación Multiplataforma (III-2026, cerrada)
      ['est_01', 'sec_05', act, 25.0, 27.0, null],
      ['est_02', 'sec_05', act, 28.0, 29.0, 37.0],
      ['est_06', 'sec_05', act, 20.0, 22.0, 30.0],
      ['est_07', 'sec_05', act, 12.0, 15.0, null],
      ['est_08', 'sec_05', ret, null, null, null],
      // sec_06 Inglés Técnico (III-2026)
      ['est_03', 'sec_06', act, null, null, null],
      ['est_05', 'sec_06', act, null, null, null],
      ['est_06', 'sec_06', act, null, null, null],
      ['est_07', 'sec_06', act, null, null, null],
      ['est_08', 'sec_06', act, null, null, null],
      ['est_09', 'sec_06', ret, null, null, null],
      // sec_07 Redes (III-2026)
      ['est_03', 'sec_07', act, 10.0, null, null],
      ['est_06', 'sec_07', act, null, null, null],
      ['est_08', 'sec_07', act, null, null, null],
      // sec_08 Programación I - recursada (III-2026)
      ['est_03', 'sec_08', act, null, null, null],
      ['est_05', 'sec_08', act, null, null, null],
      ['est_09', 'sec_08', act, null, null, null],
      // sec_09 Microeconomía (III-2026)
      ['est_11', 'sec_09', act, null, null, null],
      ['est_12', 'sec_09', act, 22.0, null, null],
      ['est_13', 'sec_09', act, null, null, null],
      ['est_14', 'sec_09', act, null, null, null],
      // sec_10 Derecho Constitucional (III-2026)
      ['est_16', 'sec_10', act, null, null, null],
      ['est_17', 'sec_10', act, null, null, null],
      ['est_18', 'sec_10', act, null, null, null],
      ['est_19', 'sec_10', act, null, null, null],
      // sec_11 Psicología General (III-2026)
      ['est_20', 'sec_11', act, 27.0, null, null],
      ['est_21', 'sec_11', act, null, null, null],
      ['est_22', 'sec_11', act, null, null, null],
    ];

    // ------------------------------------------------- Cálculos derivados
    final ocupados = <String, int>{};
    final aprobadas = <String, Set<String>>{};
    final horarios = <String, Map<String, dynamic>>{};
    final batch = _db.batch();

    for (final m in matDef) {
      final estId = m[0] as String;
      final secId = m[1] as String;
      final estado = m[2] as String;
      final p1 = m[3] as double?;
      final p2 = m[4] as double?;
      final p3 = m[5] as double?;
      final sec = secDef[secId]!;
      final asigId = sec[1] as String;
      final periodo = sec[3] as String;
      final matId = MatriculasService.idMatricula(estId, asigId, periodo);
      final fechaMat = periodo == 'II-2026'
          ? DateTime(2026, 5, 11, 9, 30)
          : DateTime(2026, 9, 7, 10, 15);
      final resultado = determinarResultado(p1, p2, p3);

      batch.set(_db.collection(Colecciones.matriculas).doc(matId), {
        'estudianteId': estId,
        'seccionId': secId,
        'asignaturaId': asigId,
        'periodo': periodo,
        'fechaMatricula': Timestamp.fromDate(fechaMat),
        'fechaRetiro': estado == ret
            ? Timestamp.fromDate(fechaMat.add(const Duration(days: 15)))
            : null,
        'estado': estado,
        'observaciones': estado == ret ? 'Retiro por motivos laborales' : '',
      });
      batch.set(_db.collection(Colecciones.calificaciones).doc(matId), {
        'matriculaId': matId,
        'estudianteId': estId,
        'seccionId': secId,
        'parcial1': p1,
        'parcial2': p2,
        'parcial3': p3,
        'notaFinal': calcularNotaFinal(p1, p2, p3),
        'resultado': resultado,
        'fechaActualizacion':
            Timestamp.fromDate(fechaMat.add(const Duration(days: 30))),
        'observaciones': estado == ret ? 'Matrícula retirada' : '',
      });

      if (estado != ret) {
        ocupados[secId] = (ocupados[secId] ?? 0) + 1;
        final porPeriodo = horarios.putIfAbsent(estId, () => <String, dynamic>{});
        final bloques = (porPeriodo.putIfAbsent(periodo, () => <String, dynamic>{})
            as Map<String, dynamic>);
        bloques[matId] = {
          'seccionId': secId,
          'seccionCodigo': sec[0],
          'asignaturaId': asigId,
          'asignaturaNombre': asigDef[asigId]![1],
          'dias': sec[4],
          'horaInicio': sec[5],
          'horaFin': sec[6],
        };
      }
      if (estado == fin && resultado == Resultado.aprobado) {
        aprobadas.putIfAbsent(estId, () => <String>{}).add(asigId);
      }
    }

    // ------------------------------------------------------ Escrituras
    carreras.forEach((id, data) {
      batch.set(_db.collection(Colecciones.carreras).doc(id), data);
    });

    asigDef.forEach((id, a) {
      batch.set(_db.collection(Colecciones.asignaturas).doc(id), {
        'codigo': a[0],
        'nombre': a[1],
        'descripcion': 'Contenidos de ${a[1]} según el plan de estudios vigente.',
        'creditos': a[2],
        'carreraId': a[3],
        'nivel': a[4],
        'activo': true,
      });
    });

    var correlativo = 1;
    estDef.forEach((id, e) {
      final nombres = e[0] as String;
      final apellidos = e[1] as String;
      final anio = e[4] as int;
      final usuario =
          '${normalizar(nombres.split(' ').first)}.${normalizar(apellidos.split(' ').first)}';
      batch.set(_db.collection(Colecciones.estudiantes).doc(id), {
        'numeroCuenta': '$anio${(1000 + correlativo).toString()}',
        'nombres': nombres,
        'apellidos': apellidos,
        'correo': '$usuario@estudiantes.uvc.edu',
        'telefono': '9555-${(100 + correlativo).toString().padLeft(4, '0')}',
        'carreraId': e[2],
        'fechaIngreso': Timestamp.fromDate(DateTime(anio, 1, 20)),
        'activo': e[3],
        'asignaturasAprobadas': (aprobadas[id] ?? <String>{}).toList(),
        'horarioPeriodos': horarios[id] ?? <String, dynamic>{},
      });
      correlativo++;
    });

    secDef.forEach((id, s) {
      final cupoMax = s[8] as int;
      batch.set(_db.collection(Colecciones.secciones).doc(id), {
        'codigo': s[0],
        'asignaturaId': s[1],
        'docente': s[2],
        'periodo': s[3],
        'dias': s[4],
        'horaInicio': s[5],
        'horaFin': s[6],
        'aula': s[7],
        'cupoMaximo': cupoMax,
        'cupoDisponible': cupoMax - (ocupados[id] ?? 0),
        'estado': s[9],
      });
    });

    await batch.commit();
  }
}

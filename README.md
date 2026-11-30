# Sistema Integral de Gestión Académica — Universidad Valle de Cedros (UVC)

Aplicación multiplataforma en **Flutter + Dart + Cloud Firestore** para administrar carreras, estudiantes, asignaturas, secciones, matrículas y calificaciones de una institución ficticia.

---

## 1. Requisitos

| Herramienta | Versión sugerida |
|---|---|
| Flutter SDK | 3.24 o superior (Dart 3.5+) |
| Visual Studio Code | Con las extensiones **Flutter** y **Dart** |
| Node.js | Para instalar Firebase CLI |
| Firebase CLI | `npm install -g firebase-tools` |
| FlutterFire CLI | `dart pub global activate flutterfire_cli` |
| Navegador Chrome | Para ejecutar la versión web (recomendada) |

## 2. Puesta en marcha (paso a paso)

```bash
# 1) Abrir la carpeta del proyecto en VS Code y una terminal en la raíz.

# 2) Generar las carpetas de plataforma (web, android, windows...).
#    No sobrescribe lib/ ni test/.
flutter create . --project-name sga_uvc --platforms=web,android,windows

# 3) Descargar dependencias
flutter pub get

# 4) Iniciar sesión en Firebase y vincular el proyecto
firebase login
flutterfire configure
#    - Elija (o cree) su proyecto de Firebase.
#    - Marque las plataformas que usarán (web, android...).
#    - Esto REEMPLAZA lib/firebase_options.dart con su configuración.
```

5. En la **consola de Firebase** → *Firestore Database* → **Crear base de datos** (modo producción, cualquier región).
6. Publicar las reglas de seguridad:
   - Opción A: copie el contenido de `firestore.rules` en *Firestore → Reglas* y pulse **Publicar**.
   - Opción B (CLI): `firebase init firestore` (acepte usar el `firestore.rules` existente) y luego `firebase deploy --only firestore:rules`.
7. Ejecutar:

```bash
flutter run -d chrome
```

8. En la app vaya a **Herramientas → Cargar datos de prueba**. Esto crea todos los datos mínimos de la sección 15 de forma coherente.

> Si `flutter pub get` reporta conflicto de versiones, ejecute
> `flutter pub add firebase_core cloud_firestore` para tomar las versiones compatibles con su SDK.

## 3. Estructura del código

```
lib/
├── main.dart                     Arranque, tema, localización (es)
├── firebase_options.dart         Lo genera flutterfire configure
├── models/                       Modelos (fromDoc / toMap)
│   ├── carrera.dart  estudiante.dart  asignatura.dart
│   ├── seccion.dart  matricula.dart   calificacion.dart
│   ├── historial_academico.dart      Vista matrícula + notas + sección + asignatura
│   ├── datos_academicos.dart         Indicadores y reportes calculados
│   └── conversion.dart               Lectura segura de campos
├── services/                     TODA la lógica de Firestore
│   ├── carreras_service.dart  estudiantes_service.dart  asignaturas_service.dart
│   ├── secciones_service.dart        CRUD + abrir/cerrar + FINALIZAR (transacción)
│   ├── matriculas_service.dart       MATRICULAR y RETIRAR (transacciones)
│   ├── calificaciones_service.dart   REGISTRAR NOTAS (transacción)
│   ├── reportes_service.dart         Streams combinados (dashboard, historial)
│   └── datos_prueba_service.dart     Datos ficticios / borrado
├── screens/                      Pantallas (13 + formularios)
├── widgets/                      Componentes reutilizables
└── utils/                        Validaciones, cálculos, horarios, formatos, UI
test/widget_test.dart             Pruebas de cálculos, horarios y validaciones
firestore.rules                   Reglas de seguridad con vencimiento
```

## 4. Pantallas

| N.º | Pantalla | Archivo |
|---|---|---|
| 1 | Dashboard académico (selector de período, 10 indicadores en tiempo real) | `dashboard_screen.dart` |
| 2 | Gestión de carreras (+ formulario en diálogo, conteo de estudiantes/asignaturas) | `carreras_screen.dart` |
| 3 | Gestión de estudiantes (búsqueda, filtros por carrera y estado) | `estudiantes_screen.dart` |
| 4 | Formulario de estudiantes | `estudiante_form_screen.dart` |
| 5 | Perfil académico | `perfil_academico_screen.dart` |
| 6 | Gestión de asignaturas (+ diálogo, ver secciones) | `asignaturas_screen.dart` |
| 7 | Gestión de secciones | `secciones_screen.dart` |
| 7a | Formulario de sección | `seccion_form_screen.dart` |
| 7b | Detalle de sección / estudiantes matriculados | `seccion_detalle_screen.dart` |
| 8 | Proceso de matrícula | `nueva_matricula_screen.dart` |
| 9 | Gestión de matrículas y retiros | `matriculas_screen.dart` |
| 10 | Registro de calificaciones | `calificaciones_screen.dart` |
| 11 | Historial académico | `historial_academico_screen.dart` |
| 12 | Reportes académicos (6 reportes) | `reportes_screen.dart` |
| 13 | Herramientas (datos de prueba, conteo de documentos) | `herramientas_screen.dart` |

## 5. Modelo de datos y decisiones clave

- **Ids deterministas de matrícula**: `{estudianteId}_{asignaturaId}_{periodo}`. Dentro de la transacción se lee ese documento; si existe, se rechaza (impide duplicados y la re-matrícula de una retirada en el mismo período). Una reprobada sí se puede matricular en otro período porque cambia el id.
- **Calificaciones**: el id del documento es el id de la matrícula → máximo un registro por matrícula. `null` = pendiente, `0` = nota registrada.
- **Resumen en el estudiante** (permitido por la sección 7):
  - `horarioPeriodos`: `{ periodo: { matriculaId: {días, horas, asignatura...} } }`. Se actualiza en la misma transacción de matrícula/retiro, así dos matrículas simultáneas del mismo estudiante no pueden chocar de horario.
  - `asignaturasAprobadas`: se actualiza al finalizar la sección; impide matricular asignaturas aprobadas definitivamente.

## 6. Procesos con transacciones (`runTransaction`)

| Proceso | Método | Colecciones |
|---|---|---|
| 1. Matrícula | `MatriculasService.matricular` | estudiantes, carreras, asignaturas, secciones, matriculas, calificaciones |
| 2. Retiro | `MatriculasService.retirar` | matriculas, secciones, calificaciones, estudiantes |
| 3. Registro de notas | `CalificacionesService.registrar` | matriculas, secciones, calificaciones |
| 4. Finalización | `SeccionesService.finalizar` | secciones, matriculas, calificaciones, estudiantes |
| 5. Historial | `ReportesService.streamHistorial` | las seis colecciones (consulta) |

Todas las verificaciones críticas (estado, cupo, existencia, duplicados, horario, notas) se hacen **dentro** de la transacción, leyendo primero y escribiendo después. Como el SDK cliente no permite consultas dentro de una transacción, la finalización consulta antes los ids de las matrículas y dentro de la transacción vuelve a leer cada documento y compara el número de cupos ocupados para detectar cambios.

## 7. Datos de prueba (Herramientas)

| Requisito | Cargado |
|---|---|
| Carreras | 5 (1 inactiva: Arquitectura) |
| Estudiantes | 22 (2 inactivos) |
| Asignaturas | 14 |
| Secciones | 11 |
| Matrículas / calificaciones | 46 / 46 |
| Períodos | II-2026 y III-2026 |
| Sección abierta sin cupos | BD-0700-III26 (3/3) |
| Sección cerrada | PMP-0700-III26 (tiene notas pendientes para demostrar el bloqueo de finalización) |
| Secciones finalizadas | 3 (II-2026) |
| Matrículas retiradas | 3 |
| Finalizadas aprobadas / reprobadas | 10 / 4 |
| Pendientes en matrículas activas | más de 25 |

### Guion sugerido para la demostración
1. Dashboard: cambie el período y observe los indicadores.
2. Nueva matrícula: estudiante *Valeria Pineda* → III-2026. Verá Bases de Datos sin cupos, asignaturas ya matriculadas bloqueadas y conflictos de horario marcados.
3. Matrículas: retire una matrícula sin notas (pide motivo) y vea el cupo liberado. Intente retirar una con notas → se rechaza.
4. Calificaciones: III-2026 → Programación Multiplataforma → complete P3 de los pendientes → **Finalizar**.
5. Intente modificar notas de una sección finalizada → bloqueado.
6. Historial: *Andrea Castellanos* (índice con varias asignaturas finalizadas).
7. Reportes: alterne "Solo resultados definitivos".

## 8. Pruebas

```bash
flutter test
```
Incluye los ejemplos oficiales de los lineamientos (nota 88, índice 82.31 %, conflicto 10:00–11:00 vs 10:30–11:30, horarios consecutivos).

## 9. Git y GitHub

```bash
git init
git add .
git commit -m "Sistema Integral de Gestión Académica - versión inicial"
git branch -M main
git remote add origin https://github.com/USUARIO/sga_uvc.git
git push -u origin main
```
Recomendación de trabajo en equipo: una rama por módulo (`feature/matriculas`, `feature/reportes`...) y Pull Requests hacia `main`.

## 10. Seguridad

- Las reglas solo abren las seis colecciones y **vencen el 31/01/2027** (función `vigente()`); ajuste la fecha a su calendario de evaluación y desactívelas al terminar (`allow read, write: if false;`).
- Validan tipos, rangos de notas (0–30/30/40), cupos (1–50, disponible entre 0 y el máximo), estados permitidos, que una sección finalizada no se modifique y que una matrícula solo cambie desde `matriculada` sin alterar sus referencias.
- No suba cuentas de servicio ni claves administrativas. Todos los datos son ficticios.
- Las validaciones de Flutter **no sustituyen** a las reglas; para producción se requeriría Firebase Authentication y roles.

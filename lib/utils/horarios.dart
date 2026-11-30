import 'constantes.dart';

/// Convierte "HH:mm" a minutos desde la medianoche. Devuelve -1 si es inválido.
int aMinutos(String hhmm) {
  final p = hhmm.split(':');
  if (p.length != 2) return -1;
  final h = int.tryParse(p[0]);
  final m = int.tryParse(p[1]);
  if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) return -1;
  return h * 60 + m;
}

bool horaValida(String s) =>
    RegExp(r'^\d{2}:\d{2}$').hasMatch(s) && aMinutos(s) >= 0;

/// Verifica si dos horarios se traslapan: comparten al menos un día y los
/// intervalos [inicio, fin) se intersecan. Horarios consecutivos
/// (10:00-11:00 y 11:00-12:00) NO se consideran conflicto.
bool hayTraslape({
  required List<String> dias1,
  required String inicio1,
  required String fin1,
  required List<String> dias2,
  required String inicio2,
  required String fin2,
}) {
  final compartenDia = dias1.any(dias2.contains);
  if (!compartenDia) return false;
  return aMinutos(inicio1) < aMinutos(fin2) &&
      aMinutos(inicio2) < aMinutos(fin1);
}

List<String> ordenarDias(List<String> dias) {
  final copia = [...dias];
  copia.sort((a, b) => diasSemana.indexOf(a).compareTo(diasSemana.indexOf(b)));
  return copia;
}

bool mismosDias(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  final sa = ordenarDias(a);
  final sb = ordenarDias(b);
  for (var i = 0; i < sa.length; i++) {
    if (sa[i] != sb[i]) return false;
  }
  return true;
}

String abreviarDia(String dia) => dia.length <= 2 ? dia : dia.substring(0, 2);

String formatoHorario(List<String> dias, String inicio, String fin) =>
    '${ordenarDias(dias).map(abreviarDia).join('/')}  $inicio–$fin';

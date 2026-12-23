/// Data e hora no jeito brasileiro: 23/12/2026 às 12:04.
String formatDateTime(DateTime? date) {
  if (date == null) return 'data desconhecida';
  final d = date.toLocal();
  String two(int n) => '$n'.padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} às ${two(d.hour)}:${two(d.minute)}';
}

/// Pequenas regras de texto e número em português do Brasil.
library;

const _accents = {
  'á': 'a',
  'à': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'í': 'i',
  'ì': 'i',
  'î': 'i',
  'ó': 'o',
  'ò': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'ú': 'u',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ç': 'c',
  'ñ': 'n',
};

/// Sem acentos e em minúsculas, para buscar e ordenar.
String normalize(String s) => s.toLowerCase().split('').map((c) => _accents[c] ?? c).join();

int compareText(String a, String b) => normalize(a).compareTo(normalize(b));

/// 15000 -> "15.000".
String formatInt(num n) => n.round().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '.');

/// 34.4 -> "34,4" e 31.0 -> "31".
String formatDecimal(num n) => (n == n.roundToDouble() ? '${n.round()}' : '$n').replaceAll('.', ',');

String plural(int n, String one, String many) => '$n ${n == 1 ? one : many}';

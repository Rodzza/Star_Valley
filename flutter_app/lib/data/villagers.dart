import 'calendar.dart';

class Villager {
  const Villager({required this.name, required this.season, required this.day});

  factory Villager.fromJson(Map<String, dynamic> j) {
    final b = j['birthday'] as Map<String, dynamic>;
    return Villager(name: j['name'] as String, season: Season.values.byName(b['season'] as String), day: b['day'] as int);
  }

  /// Nome em inglês, como na wiki (chave dos outros dados).
  final String name;
  final Season season;
  final int day;
}

/// Nomes de exibição em português quando diferem do original.
const _displayNames = {'Dwarf': 'Anão', 'Wizard': 'Feiticeiro', 'Witch': 'Bruxa', 'Grandpa': 'Vovô'};
String displayName(String name) => _displayNames[name] ?? name;

/// "Abigail" -> "abigail": chave do retrato guardado no aparelho.
String villagerSlug(String name) => name.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-|-$'), '');

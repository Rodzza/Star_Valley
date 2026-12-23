import 'calendar.dart';

/// Parente ou amigo, com os nomes como na wiki, em inglês.
class Relative {
  const Relative(this.name, [this.role]);

  factory Relative.fromJson(Map<String, dynamic> j) => Relative(j['name'] as String, j['role'] as String?);

  final String name;
  final String? role;
}

enum Romance { bachelor, bachelorette }

class Villager {
  const Villager({
    required this.name,
    required this.season,
    required this.day,
    required this.location,
    required this.address,
    this.romance,
    this.family = const [],
    this.friends = const [],
  });

  factory Villager.fromJson(Map<String, dynamic> j) {
    final b = j['birthday'] as Map<String, dynamic>;
    List<Relative> relatives(String key) => [
      for (final r in j[key] as List? ?? const []) Relative.fromJson(r as Map<String, dynamic>),
    ];
    return Villager(
      name: j['name'] as String,
      season: Season.values.byName(b['season'] as String),
      day: b['day'] as int,
      location: j['location'] as String,
      address: j['address'] as String,
      romance: Romance.values.where((r) => r.name == j['romance']).firstOrNull,
      family: relatives('family'),
      friends: relatives('friends'),
    );
  }

  /// Nome em inglês, como na wiki (chave dos outros dados).
  final String name;
  final Season season;
  final int day;
  final String location;
  final String address;
  final Romance? romance;
  final List<Relative> family;
  final List<Relative> friends;
}

/// Nomes de exibição em português quando diferem do original.
const _displayNames = {'Dwarf': 'Anão', 'Wizard': 'Feiticeiro', 'Witch': 'Bruxa', 'Grandpa': 'Vovô'};
String displayName(String name) => _displayNames[name] ?? name;

/// "Abigail" -> "abigail": chave do retrato guardado no aparelho.
String villagerSlug(String name) => name.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-|-$'), '');

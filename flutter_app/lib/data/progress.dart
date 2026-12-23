/// O que a pessoa marca nas telas de Habilidades e Pets, no mesmo formato da versão web.
library;

int _int(Object? v, int max) => v is num && v.isFinite ? v.round().clamp(0, max) : 0;

const maxSkillLevel = 10;
const maxMastery = 5;
const maxMasteryPoints = 100000;

class SkillProgress {
  const SkillProgress({this.levels = const {}, this.mastery = 0, this.points = 0});

  factory SkillProgress.fromJson(Object? j) {
    if (j is! Map) return const SkillProgress();
    final levels = j['levels'];
    return SkillProgress(
      levels: {
        if (levels is Map)
          for (final MapEntry(:key, :value) in levels.entries) '$key': _int(value, maxSkillLevel),
      },
      mastery: _int(j['masteryLevel'], maxMastery),
      points: _int(j['masteryPoints'], maxMasteryPoints),
    );
  }

  /// Id da habilidade -> nível.
  final Map<String, int> levels;
  final int mastery;
  final int points;

  int level(String skill) => levels[skill] ?? 0;

  SkillProgress copyWith({Map<String, int>? levels, int? mastery, int? points}) => SkillProgress(
    levels: levels ?? this.levels,
    mastery: (mastery ?? this.mastery).clamp(0, maxMastery),
    points: (points ?? this.points).clamp(0, maxMasteryPoints),
  );

  Map<String, Object> toJson() => {'levels': levels, 'masteryLevel': mastery, 'masteryPoints': points};
}

const maxPetHearts = 5;
const maxPetName = 24;

class MyPet {
  const MyPet({required this.id, required this.name, required this.kind, this.hearts = 0});

  /// Nulo quando o que está gravado não é um pet.
  static MyPet? tryParse(Object? j) => j is Map && j['id'] is String && j['name'] is String && j['kind'] is String
      ? MyPet(id: j['id'] as String, name: j['name'] as String, kind: j['kind'] as String, hearts: _int(j['hearts'], maxPetHearts))
      : null;

  final String id;
  final String name;

  /// Id em `Catalog.pets`.
  final String kind;
  final int hearts;

  MyPet withHearts(int hearts) => MyPet(id: id, name: name, kind: kind, hearts: hearts);

  Map<String, Object> toJson() => {'id': id, 'name': name, 'kind': kind, 'hearts': hearts};
}

import 'text.dart';

enum Taste {
  love('Ama', '🥰'),
  like('Gosta', '🙂'),
  neutral('Neutro', '😐'),
  dislike('Não gosta', '😕'),
  hate('Odeia', '😡');

  const Taste(this.label, this.emoji);

  final String label;
  final String emoji;
}

class GiftEntry {
  const GiftEntry(this.name, [this.note]);

  /// Nome do item em inglês, como na wiki.
  final String name;

  /// Qualificador da wiki, como "All but Void".
  final String? note;
}

Map<Taste, List<GiftEntry>> _tastes(Map<String, dynamic> j) => {
  for (final t in Taste.values)
    t: [for (final e in (j[t.name] as List? ?? const []).cast<Map<String, dynamic>>()) GiftEntry(e['name'] as String, e['note'] as String?)],
};

class VillagerGifts {
  const VillagerGifts(this.name, this.tastes, this.groups);

  factory VillagerGifts.fromJson(Map<String, dynamic> j) {
    final groups = j['groups'] as Map<String, dynamic>? ?? const {};
    return VillagerGifts(j['name'] as String, _tastes(j['tastes'] as Map<String, dynamic>), {
      for (final t in Taste.values) t: (groups[t.name] as List? ?? const []).cast<String>(),
    });
  }

  final String name;
  final Map<Taste, List<GiftEntry>> tastes;

  /// Grupos citados ("All Eggs"...), só para exibição.
  final Map<Taste, List<String>> groups;
}

/// Minúsculas e sem "s" final: a wiki alterna "Cookie"/"Cookies" entre páginas.
String normalizeItem(String s) {
  final t = s.trim().toLowerCase();
  return t.length > 3 && t.endsWith('s') && !t.endsWith('ss') ? t.substring(0, t.length - 1) : t;
}

bool _has(List<GiftEntry> list, String item) {
  final n = normalizeItem(item);
  return list.any((e) => normalizeItem(e.name) == n);
}

/// Item amado por todos menos um dos escolhidos. `taste` nulo = a wiki não diz.
typedef NearMiss = ({String item, String villager, Taste? taste});

class GiftData {
  const GiftData(this.universal, this.exceptions, this.villagers);

  factory GiftData.fromJson(Map<String, dynamic> j) => GiftData(
    _tastes(j['universal'] as Map<String, dynamic>),
    {
      for (final MapEntry(:key, :value) in (j['exceptions'] as Map<String, dynamic>).entries)
        key: {for (final e in (value as Map<String, dynamic>).entries) e.key: Taste.values.byName(e.value as String)},
    },
    [for (final v in j['villagers'] as List) VillagerGifts.fromJson(v as Map<String, dynamic>)],
  );

  final Map<Taste, List<GiftEntry>> universal;

  /// Item normalizado -> personagem -> gosto, quando difere do universal.
  final Map<String, Map<String, Taste>> exceptions;
  final List<VillagerGifts> villagers;

  VillagerGifts? of(String name) => villagers.where((v) => v.name == name).firstOrNull;

  /// Prioridade: lista do personagem, exceção ao gosto universal, gosto universal.
  /// Nulo quando a wiki não diz nada (provavelmente neutro, mas não afirmamos).
  Taste? tasteOf(VillagerGifts villager, String item) {
    for (final t in Taste.values) {
      if (_has(villager.tastes[t]!, item)) return t;
    }
    final exception = exceptions[normalizeItem(item)]?[villager.name];
    if (exception != null) return exception;
    for (final t in Taste.values) {
      if (_has(universal[t]!, item)) return t;
    }
    return null;
  }

  /// Quem tem cada gosto por um item, em ordem alfabética do nome exibido.
  Map<Taste, List<String>> peopleByTaste(String item, String Function(String) display) {
    final out = {for (final t in Taste.values) t: <String>[]};
    for (final v in villagers) {
      out[tasteOf(v, item)]?.add(v.name);
    }
    for (final list in out.values) {
      list.sort((a, b) => compareText(display(a), display(b)));
    }
    return out;
  }

  Map<String, String> _loved(List<VillagerGifts> chosen) => {
    for (final v in chosen)
      for (final e in v.tastes[Taste.love]!) normalizeItem(e.name): e.name,
    for (final e in universal[Taste.love]!) normalizeItem(e.name): e.name,
  };

  /// Itens que todos os escolhidos amam (inclui os universais, respeitando as exceções).
  List<String> lovedByAll(List<VillagerGifts> chosen) {
    if (chosen.isEmpty) return const [];
    final candidates = _loved(chosen);
    for (final entries in universal.values) {
      for (final e in entries) {
        if (exceptions[normalizeItem(e.name)]?.containsValue(Taste.love) ?? false) candidates[normalizeItem(e.name)] = e.name;
      }
    }
    return [
      for (final MapEntry(:key, :value) in candidates.entries)
        if (chosen.every((v) => tasteOf(v, key) == Taste.love)) value,
    ]..sort(compareText);
  }

  List<NearMiss> allButOne(List<VillagerGifts> chosen) {
    if (chosen.length < 2) return const [];
    final out = <NearMiss>[];
    for (final MapEntry(:key, :value) in _loved(chosen).entries) {
      final others = chosen.where((v) => tasteOf(v, key) != Taste.love).toList();
      if (others.length == 1) out.add((item: value, villager: others.single.name, taste: tasteOf(others.single, key)));
    }
    return out..sort((a, b) => compareText(a.item, b.item));
  }
}

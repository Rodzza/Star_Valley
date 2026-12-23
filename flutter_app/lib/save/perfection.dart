import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';

import 'parse_save.dart';

/// Listas de itens da Perfeição (`assets/dados/perfectionLists.json`, cópia de `src/data`).
/// Vêm do Stardew Checkup (MouseyPounds, licença MIT).
class PerfectionLists {
  const PerfectionLists(this._json);

  final Map<String, dynamic> _json;

  List<String> _list(String name) => (_json[name] as List).cast<String>();

  List<String> get shipped => _list('shipped');
  List<String> get fish => _list('fish');
  List<String> get cooking => _list('cooking');
  List<String> get crafting => _list('crafting');
  List<String> get friends => _list('friends');
  Map<String, String> get craftingTranslate => (_json['craftingTranslate'] as Map).cast();
  Map<String, String> get monsterCategories => (_json['monsterCategories'] as Map).cast();
  Map<String, int> get monsterGoals => (_json['monsterGoals'] as Map).cast();

  static Future<PerfectionLists> load() async =>
      PerfectionLists(jsonDecode(await rootBundle.loadString('assets/dados/perfectionLists.json')) as Map<String, dynamic>);
}

class PerfectionCategory {
  const PerfectionCategory(this.id, this.label, this.weight, this.got, this.need, {this.allOrNothing = false, this.available = true, this.note});

  final String id;
  final String label;

  /// Peso na barra de Perfeição do jogo (a soma dá 100).
  final int weight;
  final int got;
  final int need;

  /// Só vale pontos quando está completa.
  final bool allOrNothing;

  /// Falso quando o arquivo importado não traz esse dado.
  final bool available;
  final String? note;

  double get points {
    if (!available || (allOrNothing && got < need)) return 0;
    return weight * math.min(got / need, 1);
  }
}

class PerfectionResult {
  const PerfectionResult(this.categories, this.waivers);

  final List<PerfectionCategory> categories;

  /// Pontos comprados do Sr. Qi (Perfection Waivers, versão 1.6).
  final int waivers;

  double get points => categories.fold(0, (sum, c) => sum + c.points);

  /// O máximo que dá para medir com este arquivo.
  int get measurableMax => categories.where((c) => c.available).fold(0, (sum, c) => sum + c.weight);
}

const datable = {'Abigail', 'Alex', 'Elliott', 'Emily', 'Haley', 'Harvey', 'Leah', 'Maru', 'Penny', 'Sam', 'Sebastian', 'Shane'};
const stardropFlags = ['CF_Fair', 'CF_Fish', 'CF_Mines', 'CF_Sewer', 'CF_Spouse', 'CF_Statue', 'museumComplete'];

int _have(Iterable<String> required, Iterable<String> have) => required.where(have.toSet().contains).length;

int _monsterGoalsDone(ParsedSave save, PerfectionLists lists) {
  final categories = lists.monsterCategories;
  final killed = <String, int>{};
  save.monstersKilled.forEach((monster, n) {
    final category = categories[monster];
    if (category != null) killed.update(category, (v) => v + n, ifAbsent: () => n);
  });
  return lists.monsterGoals.entries.where((g) => (killed[g.key] ?? 0) >= g.value).length;
}

/// Segue o `Utility.percentGameComplete()` do jogo, igual a `src/save/perfection.ts`.
PerfectionResult computePerfection(ParsedSave save, PerfectionLists lists) {
  final main = save.kind == SaveKind.main;
  final level = save.skills.values.fold(0, (a, b) => a + b) ~/ 2;
  final known = lists.friends.toSet();
  final friends = save.friends
      .where((f) => known.contains(f.name) && f.points >= (datable.contains(f.name) ? 2000 : 2500))
      .length;
  final drops = stardropFlags.where((f) => save.mail.contains(f) || (f == 'CF_Mines' && save.mineChestOpened)).length;
  final translate = lists.craftingTranslate;
  final walnuts = save.goldenWalnutsFound;

  return PerfectionResult([
    PerfectionCategory('shipped', 'Produtos e coletas enviados', 15, _have(lists.shipped, save.basicShipped), lists.shipped.length),
    PerfectionCategory('obelisks', 'Obeliscos na fazenda', 4, save.obelisks.length, 4, available: main),
    PerfectionCategory('clock', 'Relógio de Ouro', 10, save.goldClock ? 1 : 0, 1, available: main),
    PerfectionCategory('monsters', 'Herói caça-monstros (todas as metas)', 10, _monsterGoalsDone(save, lists), lists.monsterGoals.length,
        allOrNothing: true, note: 'tudo ou nada: vale 10 só com as 12 metas'),
    PerfectionCategory('friends', 'Grandes amigos', 11, friends, lists.friends.length, note: '10 corações (8 para quem pode namorar)'),
    PerfectionCategory('level', 'Nível de fazendeiro', 5, math.min(level, 25), 25),
    PerfectionCategory('stardrops', 'Todas as Gotas de estrela', 10, drops, stardropFlags.length,
        allOrNothing: true, note: 'tudo ou nada: vale 10 só com as 7'),
    PerfectionCategory('cooking', 'Receitas cozinhadas', 10, _have(lists.cooking, save.recipesCooked), lists.cooking.length),
    PerfectionCategory('crafting', 'Receitas fabricadas', 10,
        _have(lists.crafting, save.recipesCrafted.map((n) => translate[n] ?? n)), lists.crafting.length),
    PerfectionCategory('fish', 'Peixes pescados', 10, _have(lists.fish, save.fishCaught), lists.fish.length),
    PerfectionCategory('walnuts', 'Nozes douradas', 5, math.min(walnuts ?? 0, 130), 130, available: walnuts != null),
  ], save.perfectionWaivers);
}

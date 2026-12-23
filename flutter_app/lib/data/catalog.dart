import 'calendar.dart';
import 'text.dart';
import 'villagers.dart';

typedef Json = Map<String, dynamic>;

List<Json> _maps(Object? list) => (list as List).cast<Json>();
List<String> _strings(Object? list) => (list as List).cast<String>();
Map<String, String> _labels(Object? map) => (map as Json).cast<String, String>();

/// Item e quantidade (ingrediente ou material).
class ItemQty {
  ItemQty.fromJson(Json j) : item = j['item'] as String, qty = j['qty'] as int;

  final String item;
  final int qty;
}

enum RecipeOrigin { starter, tv, mail, event, skill, shop }

const _weekdayFull = ['segunda', 'terça', 'quarta', 'quinta', 'sexta', 'sábado', 'domingo'];

class RecipeSource {
  const RecipeSource(this.origin, this.icon, this.text);

  factory RecipeSource.fromJson(Json j) {
    final origin = RecipeOrigin.values.byName(j['kind'] as String);
    String hearts() => plural(j['hearts'] as int, 'coração', 'corações');
    String npc() => displayName(j['npc'] as String);
    return switch (origin) {
      RecipeOrigin.starter => RecipeSource(origin, '🍳', 'Você já começa sabendo.'),
      RecipeOrigin.tv => RecipeSource(
        origin,
        '📺',
        'TV, A Rainha do Molho: ${_weekdayFull[((j['day'] as int) - 1) % 7]}, ${j['day']} de '
            '${Season.values.byName(j['season'] as String).label} do Ano ${j['year']}.',
      ),
      RecipeOrigin.mail => RecipeSource(origin, '💌', 'Carta de ${npc()} com ${hearts()} de amizade.'),
      RecipeOrigin.event => RecipeSource(origin, '🎬', 'Evento de ${hearts()} de ${npc()}.'),
      RecipeOrigin.skill => RecipeSource(origin, '⭐', 'Nível ${j['level']} de ${j['skill']}.'),
      RecipeOrigin.shop => RecipeSource(origin, '🛒', '${j['where']}, por ${j['price']}.'),
    };
  }

  final RecipeOrigin origin;
  final String icon;
  final String text;
}

class Recipe {
  Recipe.fromJson(Json j, Catalog c)
    : name = j['name'] as String,
      label = j['pt'] as String,
      ingredients = c.quantities(_maps(j['ingredients']).map(ItemQty.fromJson), always: false),
      sources = [for (final s in _maps(j['sources'])) RecipeSource.fromJson(s)];

  /// Nome em inglês: chave gravada em "aprendidas".
  final String name;
  final String label;
  final String ingredients;
  final List<RecipeSource> sources;

  late final String searchText = normalize('$label $ingredients ${sources.map((s) => s.text).join(' ')}');
}

class Profession {
  Profession.fromJson(Json j) : name = j['name'] as String, effect = j['effect'] as String;

  final String name;
  final String effect;
}

class Skill {
  Skill.fromJson(Json j)
    : id = j['id'] as String,
      label = j['label'] as String,
      emoji = j['emoji'] as String,
      xp = j['xp'] as String,
      perLevel = j['perLevel'] as String,
      unlocks = [for (final u in j['unlocks'] as List) _strings(u)],
      level5 = [for (final p in _maps(j['level5'])) Profession.fromJson(p)],
      level10 = [
        for (final pair in j['level10'] as List) [for (final p in _maps(pair)) Profession.fromJson(p)],
      ],
      perk = (j['mastery'] as Json)['perk'] as String,
      rewards = _strings((j['mastery'] as Json)['rewards']);

  final String id;
  final String label;
  final String emoji;
  final String xp;
  final String perLevel;

  /// O que cada nível libera (índice 0 = nível 1).
  final List<List<String>> unlocks;
  final List<Profession> level5;

  /// Duas opções para cada profissão do nível 5, na mesma ordem.
  final List<List<Profession>> level10;
  final String perk;
  final List<String> rewards;
}

class AnimalProduct {
  AnimalProduct.fromJson(Json j)
    : name = j['name'] as String,
      value = j['value'] as int,
      note = j['note'] as String?,
      machine = j['machine'] as String?;

  static AnimalProduct? tryParse(Object? j) => j == null ? null : AnimalProduct.fromJson(j as Json);

  final String name;
  final int value;
  final String? note;
  final String? machine;
}

const artisanBonus = 1.4;

class FarmAnimal {
  FarmAnimal.fromJson(Json j)
    : label = j['pt'] as String,
      emoji = j['emoji'] as String,
      home = j['home'] as String,
      building = j['building'] as String,
      price = j['price'] as int?,
      howToGet = j['howToGet'] as String?,
      everyDays = j['everyDays'] as int,
      product = AnimalProduct.fromJson(j['product'] as Json),
      extra = AnimalProduct.tryParse(j['extra']),
      artisan = AnimalProduct.tryParse(j['artisan']);

  final String label;
  final String emoji;

  /// "coop" (galinheiro) ou "barn" (estábulo).
  final String home;
  final String building;

  /// Nulo = não se compra.
  final int? price;
  final String? howToGet;
  final int everyDays;
  final AnimalProduct product;
  final AnimalProduct? extra;
  final AnimalProduct? artisan;

  double get rawPerDay => product.value / everyDays;
  double artisanPerDay({required bool profession}) => (artisan ?? product).value * (artisan != null && profession ? artisanBonus : 1) / everyDays;
}

class PetKind {
  PetKind.fromJson(Json j)
    : id = j['kind'] as String,
      label = j['label'] as String,
      emoji = j['emoji'] as String,
      styles = j['styles'] as int,
      howToGet = j['howToGet'] as String,
      hat = j['hat'] as bool,
      gifts = [for (final g in _maps(j['gifts'])) (item: g['item'] as String, chance: g['chance'] as num)];

  final String id;
  final String label;
  final String emoji;
  final int styles;
  final String howToGet;
  final bool hat;

  /// Chance em %, depois dos 20% de o pet trazer algo.
  final List<({String item, num chance})> gifts;
}

class Building {
  Building.fromJson(Json j, Catalog c)
    : id = j['id'] as String,
      label = j['pt'] as String,
      emoji = j['emoji'] as String,
      byWizard = j['builder'] == 'wizard',
      group = j['group'] as String,
      groupLabel = c._buildingGroups[j['group']]!,
      gold = j['gold'] as int,
      materials = c.quantities(_maps(j['materials']).map(ItemQty.fromJson), always: true),
      days = j['days'] as int,
      requires = j['requires'] as String?,
      effect = j['effect'] as String;

  final String id;
  final String label;
  final String emoji;
  final bool byWizard;
  final String group;
  final String groupLabel;
  final int gold;

  /// Vazio quando só pede ouro.
  final String materials;

  /// 0 = fica pronto na hora.
  final int days;
  final String? requires;
  final String effect;

  late final String searchText = normalize('$label $effect ${materials.isEmpty ? 'Só ouro' : materials} ${requires ?? ''}');
}

/// Textos, traduções e tabelas gerados de `src/` por `tools/exportFlutterData.ts`.
class Catalog {
  Catalog.fromJson(this._json);

  final Json _json;

  late final Map<String, dynamic> _items = _json['items'] as Json;
  late final _notes = _labels(_json['notes']);
  late final _crops = _labels(_json['crops']);
  late final _locations = _labels(_json['locations']);
  late final _addresses = _labels(_json['addresses']);
  late final _roles = _labels(_json['roles']);
  late final _buildingGroups = _labels(_json['buildingGroups']);
  late final bios = _labels(_json['bios']);

  late final recipes = [for (final r in _maps(_json['recipes'])) Recipe.fromJson(r, this)]..sort((a, b) => compareText(a.label, b.label));
  late final skills = [for (final s in _maps(_json['skills'])) Skill.fromJson(s)];
  late final xpTable = (_json['xpTable'] as List).cast<int>();
  late final masteryCost = (_json['masteryCost'] as List).cast<int>();
  late final animals = [for (final a in _maps(_json['animals'])) FarmAnimal.fromJson(a)];
  late final strategies = [for (final s in _maps(_json['strategies'])) (title: s['title'] as String, text: s['text'] as String)];
  late final pets = [for (final p in _maps(_json['pets'])) PetKind.fromJson(p)];
  late final buildings = [for (final b in _maps(_json['buildings'])) Building.fromJson(b, this)];

  /// Nome em português; sem tradução, mantém o original.
  String itemLabel(String name) => (_items[name] as Json?)?['label'] as String? ?? name;
  String itemEmoji(String name) => (_items[name] as Json?)?['emoji'] as String? ?? '🥕';
  String noteLabel(String note) => _notes[note] ?? note;
  String cropLabel(String name) => _crops[name] ?? name;
  String locationLabel(String s) => _locations[s] ?? s;
  String addressLabel(String s) => _addresses[s] ?? s;
  String roleLabel(String s) => _roles[s] ?? s;

  /// "Madeira ×300, Pedra ×100". Sem [always], omite a quantidade 1.
  String quantities(Iterable<ItemQty> list, {required bool always}) =>
      list.map((i) => always || i.qty > 1 ? '${itemLabel(i.item)} ×${i.qty}' : itemLabel(i.item)).join(', ');

  /// Total de pontos para chegar à próxima maestria, como a barra do jogo mostra.
  int masteryGoal(int level) => masteryCost.take(level + 1).fold(0, (a, b) => a + b);
}

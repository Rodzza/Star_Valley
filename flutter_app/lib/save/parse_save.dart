import '../data/calendar.dart';

/// Lê o XML de um save do Stardew Valley (arquivo principal ou SaveGameInfo) e tira só o que o app usa.
/// Mesmas regras de `src/save/parseSave.ts`. Tudo é tolerante: o que não for achado vira aviso, não erro.
///
/// ATENÇÃO: ainda precisa ser conferido com um save real.
enum SaveKind { main, info }

class SaveDate {
  const SaveDate(this.season, this.day, this.year);

  final Season season;
  final int day;
  final int year;
}

/// Resumo do save. O JSON é o mesmo da versão web, porque vai para o aparelho e para o backup.
class ParsedSave {
  const ParsedSave(this.json);

  final Map<String, Object?> json;

  SaveKind get kind => json['kind'] == 'main' ? SaveKind.main : SaveKind.info;
  String get playerName => _text(json['playerName']);
  String get farmName => _text(json['farmName']);
  SaveDate? get date {
    if (json['date'] case {'season': final String s, 'day': final num d, 'year': final num y}) {
      final season = Season.values.where((x) => x.name == s).firstOrNull;
      if (season != null) return SaveDate(season, d.toInt(), y.toInt());
    }
    return null;
  }

  Map<String, int> get skills => _counts(json['skills']);
  List<String> get fishCaught => _strings(json['fishCaught']);
  List<String> get recipesCooked => _strings(json['recipesCooked']);
  List<String> get recipesCrafted => _strings(json['recipesCrafted']);
  List<String> get basicShipped => _strings(json['basicShipped']);
  Map<String, int> get monstersKilled => _counts(json['monstersKilled']);
  bool get mineChestOpened => json['mineChestOpened'] == true;
  int get perfectionWaivers => _int(json['perfectionWaivers']) ?? 0;
  List<String> get mail => _strings(json['mail']);
  List<({String name, int points})> get friends => [
    if (json['friends'] case final List<Object?> list)
      for (final f in list)
        if (f case {'name': final String name, 'points': final num points}) (name: name, points: points.toInt()),
  ];
  List<String> get obelisks => _strings(json['obelisks']);
  bool get goldClock => json['goldClock'] == true;
  int? get goldenWalnutsFound => _int(json['goldenWalnutsFound']);
  List<String> get warnings => _strings(json['warnings']);

  static String _text(Object? v) => v is String ? v : '';
  static int? _int(Object? v) => v is num ? v.toInt() : null;
  static List<String> _strings(Object? v) => v is List ? v.whereType<String>().toList() : const [];
  static Map<String, int> _counts(Object? v) => {
    if (v is Map)
      for (final e in v.entries)
        if (e.value case final num n) '${e.key}': n.toInt(),
  };
}

/// O arquivo escolhido não é um save. A mensagem vai para a tela.
class NotASave implements Exception {
  const NotASave(this.message);

  final String message;
}

String _decode(String s) => s
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&apos;', "'")
    .replaceAll('&amp;', '&');

/// Miolo do primeiro `<name>…</name>` do texto, sem decodificar.
String? _section(String text, String name) {
  final open = RegExp('<$name(?:\\s[^>]*)?>').firstMatch(text);
  if (open == null) return null;
  final end = text.indexOf('</$name>', open.end);
  return end < 0 ? null : text.substring(open.end, end);
}

String? _tag(String text, String name) {
  final s = _section(text, name);
  return s == null ? null : _decode(s.trim());
}

final _anyTag = RegExp(r'<(/?)([A-Za-z_][\w:.-]*)(?:\s[^>]*?)?(/?)>');

/// Filhos DIRETOS de um bloco (o primeiro de cada nome). Ignora tags homônimas mais fundas,
/// como o `<name>` dos itens do inventário, que não é o nome do jogador.
Map<String, String> directChildren(String block) {
  final out = <String, String>{};
  var depth = 0;
  var start = 0;
  for (final m in _anyTag.allMatches(block)) {
    final name = m[2]!;
    if (m[1] == '/') {
      if (depth > 0 && --depth == 0) out.putIfAbsent(name, () => block.substring(start, m.start));
    } else if (m[3] == '/') {
      if (depth == 0) out.putIfAbsent(name, () => '');
    } else {
      if (depth == 0) start = m.end;
      depth++;
    }
  }
  return out;
}

final _dictItem = RegExp(r'<item>\s*<key>([\s\S]*?)</key>\s*<value>([\s\S]*?)</value>\s*</item>');
final _markup = RegExp('<[^>]+>');

/// Entradas `<item><key>…</key><value>…</value></item>` de um dicionário do jogo.
List<(String, String)> _dict(String? section) => [
  if (section != null)
    for (final m in _dictItem.allMatches(section)) (_decode(m[1]!.replaceAll(_markup, '').trim()), m[2]!),
];

final _wrappedInt = RegExp(r'<(?:int|Points)>\s*(-?\d+)\s*</');

int _count(String value) => int.tryParse(_wrappedInt.firstMatch(value)?[1] ?? value.trim()) ?? 0;

final _itemPrefix = RegExp(r'^\([A-Z]+\)');

List<String> _positive(String? section) => [
  for (final (key, value) in _dict(section))
    if (_count(value) > 0) key.replaceFirst(_itemPrefix, ''),
];

Season? _season(String? raw) {
  if (raw == null) return null;
  final n = int.tryParse(raw);
  if (n != null) return Season.values.elementAtOrNull(n);
  return Season.values.where((s) => s.name == raw.toLowerCase()).firstOrNull;
}

final _quest = RegExp(r'<Quest\b([^>]*)>([\s\S]*?)</Quest>');
final _questType = RegExp('xsi:type="([^"]+)"');

List<Map<String, Object?>> _quests(String? log) {
  final out = <Map<String, Object?>>[];
  for (final m in _quest.allMatches(log ?? '')) {
    final body = m[2]!;
    final title = _tag(body, 'questTitle') ?? _tag(body, '_questTitle') ?? '';
    final description = _tag(body, 'questDescription') ?? _tag(body, '_questDescription') ?? '';
    if (title.isEmpty && description.isEmpty) continue;
    final left = int.tryParse(_tag(body, 'daysLeft') ?? '') ?? 0;
    out.add({
      'type': _questType.firstMatch(m[1]!)?[1] ?? 'Quest',
      'title': title,
      'description': description,
      'objective': _tag(body, 'currentObjective') ?? '',
      if (left > 0) 'daysLeft': left,
    });
  }
  return out;
}

/// O que só existe no arquivo principal do save.
Map<String, Object?> _farmFields(String text, List<String> warnings) {
  final types = [for (final m in RegExp(r'<buildingType>\s*([^<]+?)\s*</buildingType>').allMatches(text)) m[1]!];
  if (types.isEmpty) warnings.add('nenhuma construção encontrada (obeliscos e Relógio de Ouro não puderam ser lidos)');
  final walnuts = int.tryParse(RegExp(r'<[gG]oldenWalnutsFound>\s*(\d+)\s*<').firstMatch(text)?[1] ?? '');
  if (walnuts == null) warnings.add('nozes douradas encontradas: não achei no arquivo');
  return {
    'obelisks': types.where(RegExp(r'^(Earth|Water|Desert|Island) Obelisk$').hasMatch).toSet().toList(),
    'goldClock': types.contains('Gold Clock'),
    'goldenWalnutsFound': walnuts,
    'perfectionWaivers': int.tryParse(_tag(text, 'perfectionWaivers') ?? '') ?? 0,
  };
}

/// Lê o save ou lança [NotASave].
ParsedSave parseSave(String xml) {
  final text = xml.startsWith('\uFEFF') ? xml.substring(1) : xml;
  final head = text.substring(0, text.length < 2000 ? text.length : 2000);
  final isMain = RegExp(r'<SaveGame[\s>]').hasMatch(head);
  if (!isMain && !RegExp(r'<Farmer[\s>]').hasMatch(head)) {
    throw const NotASave(
      'Este não é o arquivo do save. Abra a pasta da sua fazenda e escolha o arquivo que tem o mesmo nome da pasta.',
    );
  }
  final block = _section(text, isMain ? 'player' : 'Farmer') ?? '';
  if (block.isEmpty) throw const NotASave('Não encontrei o jogador dentro do save. O arquivo pode estar incompleto: copie de novo.');

  final warnings = <String>[];
  final player = directChildren(block);
  String value(String name) => _decode((player[name] ?? '').trim());
  int level(String name) => int.tryParse(value('${name}Level')) ?? 0;

  final season = _season(_tag(text, 'currentSeason') ?? _tag(text, 'seasonForSaveGame') ?? _tag(text, 'season'));
  final day = int.tryParse(_tag(text, 'dayOfMonth') ?? _tag(text, 'dayOfMonthForSaveGame') ?? '') ?? 0;
  final year = int.tryParse(_tag(text, 'year') ?? _tag(text, 'yearForSaveGame') ?? '') ?? 0;
  final hasDate = season != null && day > 0 && year > 0;
  if (!hasDate) warnings.add('data do jogo não encontrada');
  if (value('name').isEmpty) warnings.add('nome do jogador não encontrado');
  if (_dict(player['fishCaught']).isEmpty) warnings.add('peixes pescados: seção vazia ou ausente');

  final Map<String, Object?> farm;
  if (isMain) {
    farm = _farmFields(text, warnings);
  } else {
    farm = const {'obelisks': <String>[], 'goldClock': null, 'goldenWalnutsFound': null, 'perfectionWaivers': 0};
    warnings.add('arquivo SaveGameInfo: obeliscos, Relógio de Ouro e nozes douradas só existem no arquivo principal do save');
  }

  return ParsedSave({
    'kind': isMain ? 'main' : 'info',
    'playerName': value('name'),
    'farmName': value('farmName'),
    if (hasDate) 'date': {'season': season.name, 'day': day, 'year': year},
    'quests': _quests(player['questLog']),
    'skills': {for (final s in const ['farming', 'mining', 'combat', 'foraging', 'fishing', 'luck']) s: level(s)},
    'fishCaught': _positive(player['fishCaught']),
    'recipesCooked': _positive(player['recipesCooked']),
    'recipesCrafted': _positive(player['craftingRecipes']),
    'basicShipped': _positive(player['basicShipped']),
    'monstersKilled': {
      for (final (name, n) in _dict(directChildren(player['stats'] ?? '')['specificMonstersKilled']))
        if (_count(n) != 0) name: _count(n),
    },
    'mineChestOpened': _dict(player['chestConsumedMineLevels']).any((e) => e.$1 == '100' && e.$2.toLowerCase().contains('true')),
    'mail': [for (final m in RegExp(r'<string>([\s\S]*?)</string>').allMatches(player['mailReceived'] ?? '')) _decode(m[1]!.trim())],
    'friends': [
      for (final (name, v) in _dict(player['friendshipData']))
        {'name': name, 'points': int.tryParse(_tag(v, 'Points') ?? '') ?? 0, 'status': _tag(v, 'Status') ?? ''},
    ],
    ...farm,
    'warnings': warnings,
  });
}

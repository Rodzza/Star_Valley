import 'package:flutter_test/flutter_test.dart';
import 'package:stardew_notes/data/calendar.dart';
import 'package:stardew_notes/save/parse_save.dart';
import 'package:stardew_notes/save/perfection.dart';
import 'package:stardew_notes/save/save_store.dart';
import 'package:stardew_notes/state/storage.dart';

import 'save_fixture.dart';

void main() {
  PerfectionResult perfection(String xml) => computePerfection(parseSave(xml), lists);
  PerfectionCategory get(PerfectionResult r, String id) => r.categories.firstWhere((c) => c.id == id);

  test('lê o arquivo principal', () {
    final s = parseSave(mainSave());
    expect((s.playerName, s.farmName), ('Rodrigo', 'Vale & Cia'), reason: 'ignora o <name> do inventário');
    expect((s.date!.season, s.date!.day, s.date!.year), (Season.fall, 12, 2));
    expect(s.skills, containsPair('combat', 5));
    expect(s.json['quests'], [
      {
        'type': 'FishingQuest',
        'title': 'Catch a Pufferfish',
        'description': 'Caitlin needs a Pufferfish.',
        'objective': 'Catch Pufferfish',
        'daysLeft': 3,
      },
      {'type': 'Quest', 'title': 'Introductions', 'description': 'Meet people.', 'objective': ''},
    ]);
    expect(s.fishCaught, lists.fish.take(10), reason: 'sem o prefixo (O)');
    expect([s.recipesCooked.length, s.recipesCrafted.length, s.basicShipped.length], [20, 30, 77]);
    expect(s.monstersKilled, {'Green Slime': 5});
    expect(s.friends, contains((name: 'Abigail', points: 2000)));
    expect((s.obelisks.single, s.goldClock, s.goldenWalnutsFound, s.perfectionWaivers), ('Earth Obelisk', true, 65, 2));
    expect(s.warnings, isEmpty);
  });

  test('aceita BOM e SaveGameInfo, e avisa o que falta', () {
    expect(parseSave('\uFEFF${mainSave()}').kind, SaveKind.main);
    final s = parseSave(
      '<Farmer xmlns:xsi="x"><name>Ana</name><farmName>Sítio</farmName><farmingLevel>3</farmingLevel>'
      '<dayOfMonthForSaveGame>5</dayOfMonthForSaveGame><seasonForSaveGame>1</seasonForSaveGame><yearForSaveGame>1</yearForSaveGame></Farmer>',
    );
    expect(s.kind, SaveKind.info);
    expect((s.date!.season, s.date!.day), (Season.summer, 5));
    expect(s.warnings.join(), contains('SaveGameInfo'));
    expect(computePerfection(s, lists).measurableMax, 100 - 10 - 4 - 5);
  });

  test('recusa o que não é save', () {
    for (final text in ['', '<html></html>', '<SaveGame></SaveGame>', '<SaveGame><player>']) {
      expect(() => parseSave(text), throwsA(isA<NotASave>()), reason: text);
    }
  });

  test('pontos por categoria', () {
    final p = perfection(mainSave());
    expect(get(p, 'level').got, 22);
    expect((get(p, 'stardrops').got, get(p, 'stardrops').points), (2, 0));
    expect(get(p, 'friends').got, 3);
    expect(p.measurableMax, 100);
    final expected = 15 * 77 / lists.shipped.length + 1 + 10 + 11 * 3 / 34 + 5 * 22 / 25 + 10 * 20 / 81 + 10 * 30 / 149 + 10 * 10 / 72 + 5 * 65 / 130;
    expect(p.points, closeTo(expected, 1e-6));
  });

  test('tudo ou nada, baú da mina, mods e limite de 100%', () {
    final full = perfection(mainSave(complete: true, fish: 90, cooked: 100, crafted: 200, shipped: 300));
    expect((get(full, 'stardrops').points, get(full, 'monsters').points), (10, 10));
    expect(full.points, lessThanOrEqualTo(100));
    expect(full.categories.every((c) => c.got <= c.need), isTrue);
    const chest =
        '<chestConsumedMineLevels><item><key><int>100</int></key><value><boolean>true</boolean></value></item></chestConsumedMineLevels></player>';
    expect(get(perfection(mainSave().replaceFirst('</player>', chest)), 'stardrops').got, 3);
    expect(get(perfection(mainSave().replaceFirst('<fishCaught>', '<fishCaught>${dict([('(O)99999', fishValue)])}')), 'fish').got, 10);
  });

  test('guarda e lê de volta; dado com defeito vira vazio', () async {
    final storage = MemoryStorage();
    await StoredSave(importedAt: DateTime.utc(2026, 12, 23), fileName: 'Vale_1', save: parseSave(mainSave())).store(storage);
    final back = await StoredSave.load(storage);
    expect((back!.fileName, back.importedAt, back.save.farmName), ('Vale_1', DateTime.utc(2026, 12, 23), 'Vale & Cia'));
    for (final bad in ['{', '[]', '{"importedAt":"x","fileName":"a","save":{}}']) {
      expect(await StoredSave.load(MemoryStorage({'valley.save.v2': bad})), isNull, reason: bad);
    }
  });

  test('um save de 20 MB é lido em poucos segundos', () {
    final filler = '<GameLocation><Item><name>Chest</name><stack>1</stack></Item></GameLocation>' * 250000;
    final xml = mainSave().replaceFirst('<locations>', '<locations>$filler');
    final watch = Stopwatch()..start();
    expect(parseSave(xml).goldClock, isTrue);
    expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
  });
}

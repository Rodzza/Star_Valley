import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:stardew_notes/data/calendar.dart';
import 'package:stardew_notes/data/features.dart';
import 'package:stardew_notes/state/app_state.dart';
import 'package:stardew_notes/state/storage.dart';

import 'helpers.dart';

Future<AppState> load(Map<String, String> stored) async {
  final s = AppState(MemoryStorage(stored), testData);
  await s.load();
  return s;
}

void main() {
  test('lê o que a versão web gravou', () async {
    final s = await load({
      'onboarding-v1': '{"done":true,"farmName":"Girassol","interests":["crops","inexistente"]}',
      'favoritos-v1': '{"features":["notes","removida"],"villagers":["Leah",3]}',
      'dia-do-jogo-v1': '{"season":"fall","day":12}',
      'retratos-v1': '["leah"]',
      'retrato-v1:leah': 'data:image/webp;base64,AQID',
    });
    expect(s.introDone, isTrue);
    expect(s.farmLabel, 'Girassol');
    expect(s.interests, [Interest.crops]);
    expect(s.favoriteFeatures, [Feature.notes]);
    expect(s.favoriteVillagers, ['Leah']);
    expect(s.day, const GameDay(Season.fall, 12));
    expect(s.portraits['leah'], [1, 2, 3]);
  });

  test('o nome da fazenda do save vale mais que o digitado', () async {
    final s = await load({...introDone, 'valley.save.v2': '{"save":{"farmName":"Lua"}}'});
    expect(s.farmLabel, 'Lua');
  });

  test('dados estragados não derrubam o app', () async {
    final s = await load({
      'onboarding-v1': '{quebrado',
      'favoritos-v1': '[]',
      'dia-do-jogo-v1': '{"season":"outra","day":99}',
      'valley.save.v2': '{"save":null}',
      'retratos-v1': '["x"]',
      'retrato-v1:x': 'data:image/png;base64,***',
    });
    expect(s.introDone, isFalse);
    expect(s.farmLabel, 'Seu vale');
    expect(s.day, const GameDay(Season.spring, 1));
    expect(s.portraits, isEmpty);
  });

  test('favoritar grava no formato da versão web e preserva os moradores', () async {
    final storage = MemoryStorage({'favoritos-v1': '{"features":["notes"],"villagers":["Leah"]}'});
    final s = AppState(storage, testData);
    await s.load();
    s.toggleFeature(Feature.calendar);
    expect(jsonDecode(storage.values['favoritos-v1']!), {
      'features': ['notes', 'calendar'],
      'villagers': ['Leah'],
    });
    s.toggleFeature(Feature.notes);
    expect(s.favoriteFeatures, [Feature.calendar]);
  });

  test('o dia vira a estação nas duas direções', () {
    expect(const GameDay(Season.winter, 28).next, const GameDay(Season.spring, 1));
    expect(const GameDay(Season.spring, 1).previous, const GameDay(Season.winter, 28));
    expect([weekdayOf(1), weekdayOf(7), weekdayOf(28)], ['Seg', 'Dom', 'Dom']);
  });

  test('próximos eventos: pula dias vazios e vira o ano', () {
    final next = upcomingEvents(const GameDay(Season.winter, 17), testData.villagers);
    expect([for (final (ahead, e) in next) (ahead, e.day)], [(8, 25), (15, 4), (24, 13)]);
    expect(next[1].$2.birthdays.single.name, 'Kent');
  });

  test('atalhos sem repetir e busca sem acentos', () {
    expect(shortcutsFor([Interest.calendar, Interest.gifts]), [Feature.calendar, Feature.giftFinder, Feature.villagers]);
    expect(searchFeatures('CONSTRUCOES'), [Feature.buildings]);
    expect(searchFeatures('  '), isEmpty);
  });
}

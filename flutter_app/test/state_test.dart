import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:stardew_notes/data/calendar.dart';
import 'package:stardew_notes/data/features.dart';
import 'package:stardew_notes/state/app_state.dart';
import 'package:stardew_notes/state/portrait_image.dart';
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

  test('marcações das telas gravam no formato da versão web', () async {
    final storage = MemoryStorage({
      'receitas-aprendidas-v1': '["Omelet"]',
      'construcoes-feitas-v1': '["coop"]',
      'habilidades-v1': '{"levels":{"farming":3},"masteryLevel":0,"masteryPoints":0}',
      'meus-pets-v1': '[{"id":"1","name":"Mel","kind":"cat","hearts":2}]',
      'notas-v1': '[{"id":"a","title":"Oi","body":"","kind":"meta","pinned":false,"done":false,"updatedAt":5}]',
    });
    final s = AppState(storage, testData);
    await s.load();
    Object? saved(String key) => jsonDecode(storage.values[key]!);
    s
      ..toggleRecipe('Fried Egg')
      ..toggleBuilding('coop')
      ..saveSkills(s.skills.copyWith(levels: {...s.skills.levels, 'mining': 2}))
      ..savePets([s.pets.single.withHearts(3)])
      ..saveNote(s.notes.single.copyWith(done: true));
    expect(saved('receitas-aprendidas-v1'), ['Omelet', 'Fried Egg']);
    expect(saved('construcoes-feitas-v1'), isEmpty);
    expect(saved('habilidades-v1'), {
      'levels': {'farming': 3, 'mining': 2},
      'masteryLevel': 0,
      'masteryPoints': 0,
    });
    expect(saved('meus-pets-v1'), [
      {'id': '1', 'name': 'Mel', 'kind': 'cat', 'hearts': 3},
    ]);
    expect(saved('notas-v1'), [
      {'id': 'a', 'title': 'Oi', 'body': '', 'kind': 'meta', 'pinned': false, 'done': true, 'updatedAt': 5},
    ]);
    s.saveNote(s.notes.single.copyWith(title: ' '));
    expect(s.notes, isEmpty);
  });

  test('retrato: guarda, lista e apaga; recusa o que não é imagem', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final storage = MemoryStorage({});
    final s = AppState(storage, testData);
    await expectLater(s.setPortrait('Leah', Uint8List.fromList([1, 2, 3])), throwsA(isA<PortraitException>()));
    expect(storage.values, isEmpty);
    await s.setPortrait('Leah', File('assets/icons/casa.png').readAsBytesSync());
    expect(storage.values['retrato-v1:leah'], startsWith('data:image/png;base64,'));
    expect(storage.values['retratos-v1'], '["leah"]');
    await s.removePortrait('Leah');
    expect(storage.values, {'retratos-v1': '[]'});
  });

  test('o dia vira a estação nas duas direções', () {
    expect(const GameDay(Season.winter, 28).next, const GameDay(Season.spring, 1));
    expect(const GameDay(Season.spring, 1).previous, const GameDay(Season.winter, 28));
    expect([weekdayOf(1), weekdayOf(7), weekdayOf(28)], ['Seg', 'Dom', 'Dom']);
  });

  test('próximos eventos: pula dias vazios e vira o ano', () {
    final two = testData.villagers.where((v) => const {'Kent', 'Wizard'}.contains(v.name)).toList();
    final next = upcomingEvents(const GameDay(Season.winter, 17), two);
    expect([for (final (ahead, e) in next) (ahead, e.day)], [(8, 25), (15, 4), (24, 13)]);
    expect(next[1].$2.birthdays.single.name, 'Kent');
  });

  test('atalhos sem repetir e busca sem acentos', () {
    expect(shortcutsFor([Interest.calendar, Interest.gifts]), [Feature.calendar, Feature.giftFinder, Feature.villagers]);
    expect(searchFeatures('CONSTRUCOES'), [Feature.buildings]);
    expect(searchFeatures('  '), isEmpty);
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:stardew_notes/data/calendar.dart';
import 'package:stardew_notes/data/crops.dart';
import 'package:stardew_notes/data/gifts.dart';
import 'package:stardew_notes/data/notes.dart';
import 'package:stardew_notes/data/pet_care.dart';
import 'package:stardew_notes/data/progress.dart';
import 'package:stardew_notes/data/text.dart';
import 'package:stardew_notes/state/portrait_image.dart';

import 'helpers.dart';

/// Contas e regras das telas. Os valores esperados são os da versão web.
void main() {
  final gifts = testData.gifts;

  test('gosto: lista do morador, depois exceção, depois universal', () {
    expect(gifts.tasteOf(gifts.of('Abigail')!, 'Amethyst'), Taste.love);
    expect(gifts.tasteOf(gifts.of('Abigail')!, 'Item que não existe'), isNull);
    expect(normalizeItem(' Cookies '), 'cookie');
    expect(normalizeItem('Glass'), 'glass');
    final lovers = gifts.peopleByTaste('Amethyst', (n) => n)[Taste.love]!;
    expect(lovers, contains('Abigail'));
    expect(lovers, [...lovers]..sort(compareText));
  });

  test('presente em comum: todos amam, e quase todos', () {
    final three = [gifts.of('Abigail')!, gifts.of('Leah')!, gifts.of('Sam')!];
    for (final item in gifts.lovedByAll(three)) {
      expect(three.every((v) => gifts.tasteOf(v, item) == Taste.love), isTrue, reason: item);
    }
    expect(gifts.lovedByAll(const []), isEmpty);
    expect(gifts.allButOne([three.first]), isEmpty);
    for (final n in gifts.allButOne(three)) {
      expect(n.taste, isNot(Taste.love), reason: n.item);
    }
  });

  test('plantio: prazos, rebrota e inverno', () {
    final c = Crop(name: 'x', label: 'x', seasons: const [Season.spring], growthDays: 10, regrowDays: 3, seedPrice: 60, sellPrice: 40);
    final p = planCrop(c, 1)!;
    expect((p.harvests, p.firstDay, p.lastDay, p.profit), (6, 11, 26, 180));
    expect(planCrop(c, 18)!.harvests, 1);
    expect(planCrop(c, 19), isNull);
    expect(plantableCrops(testData.crops, Season.winter, 1), isEmpty);
    final spring = plantableCrops(testData.crops, Season.spring, 1);
    expect(spring, isNotEmpty);
    expect(spring.first.goldPerDay, greaterThanOrEqualTo(spring.last.goldPerDay));
  });

  test('qualidade: arredonda para baixo como o jogo', () {
    final c = Crop(name: 'x', label: 'x', seasons: const [], growthDays: 1, seedPrice: 1, sellPrice: 35, energy: 25);
    expect([for (final r in qualityTable(c)) (r.sell, r.energy, r.health)], [(35, 25, 11), (43, 35, 15), (52, 45, 20), (70, 65, 29)]);
    final inedible = testData.crops.where((c) => c.energy == null);
    expect(inedible, isNotEmpty);
    expect(qualityTable(inedible.first).first.energy, isNull);
  });

  test('números e textos em português', () {
    expect([formatInt(0), formatInt(999), formatInt(1065), formatInt(1234567)], ['0', '999', '1.065', '1.234.567']);
    expect([formatDecimal(34.4), formatDecimal(7.0)], ['34,4', '7']);
    expect(
      [gameDaysLabel(0), gameDaysLabel(1), gameDaysLabel(56), gameDaysLabel(84), gameDaysLabel(30)],
      ['já está no máximo', '1 dia', '56 dias (2 estações)', '84 dias (3 estações)', '30 dias (1 estação e 2 dias)'],
    );
    expect([petDaysToMax(0, fillsBowl: false), petDaysToMax(0, fillsBowl: true), petDaysToMax(5, fillsBowl: true)], [84, 56, 0]);
    expect([for (var i = 0; i < 5; i++) testData.catalog.masteryGoal(i)], [10000, 25000, 45000, 70000, 100000]);
  });

  test('notas: ordem, busca e dados estragados', () {
    const a = Note(id: 'a', kind: NoteKind.meta, title: 'Construções', updatedAt: 1);
    const b = Note(id: 'b', kind: NoteKind.plano, title: 'Verão', updatedAt: 2);
    const c = Note(id: 'c', kind: NoteKind.plano, title: 'Feita', done: true, updatedAt: 9);
    const d = Note(id: 'd', kind: NoteKind.lembrete, title: 'Fixa', pinned: true);
    expect(
      [
        for (final n in sortAndFilterNotes(const [a, b, c, d], '', null)) n.id,
      ],
      ['d', 'b', 'a', 'c'],
    );
    expect(sortAndFilterNotes(const [a, b], 'construcoes', null), [a]);
    expect(sortAndFilterNotes(const [a, b], '', NoteKind.plano), [b]);
    expect(Note.tryParse('x'), isNull);
    expect(Note.tryParse({'id': 'z', 'title': 'T' * 200, 'kind': '?'})!.title.length, maxNoteTitle);
  });

  test('progresso e pets fora da faixa são corrigidos', () {
    final p = SkillProgress.fromJson({
      'levels': {'farming': 40, 'mining': 'x'},
      'masteryLevel': 9,
      'masteryPoints': -3,
    });
    expect((p.level('farming'), p.level('mining'), p.level('combat'), p.mastery, p.points), (10, 0, 0, 5, 0));
    expect(SkillProgress.fromJson(null).mastery, 0);
    expect(MyPet.tryParse({'id': '1', 'name': 'Bolt', 'kind': 'dog', 'hearts': 99})!.hearts, 5);
    expect(MyPet.tryParse({'id': 1}), isNull);
  });

  test('cor do fundo do retrato: mediana da borda, sem os transparentes', () {
    const red = [200, 0, 0, 255], clear = [0, 0, 0, 0], blue = [0, 0, 200, 255];
    final image = [...red, ...red, ...red, ...red, ...blue, ...red, ...clear, ...blue, ...clear];
    expect(edgeColor(image, 3, 3)!.toARGB32(), 0xFFC80000);
    expect(edgeColor([...clear, ...clear], 2, 1), isNull);
    expect(isDarkBackground(edgeColor(image, 3, 3)!), isTrue);
  });
}

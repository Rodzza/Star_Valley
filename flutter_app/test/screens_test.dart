import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stardew_notes/data/features.dart';
import 'package:stardew_notes/data/villagers.dart';
import 'package:stardew_notes/screens/item_screen.dart';
import 'package:stardew_notes/screens/villager_screen.dart';

import 'helpers.dart';

void main() {
  Future<void> openFeature(WidgetTester tester, Feature f) async {
    await tapText(tester, 'Explorar');
    await tapText(tester, f.title);
  }

  Future<void> tapLabel(WidgetTester tester, Pattern label) async {
    final target = find.bySemanticsLabel(label).first;
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('moradores: painel, item, outro morador e a volta por todos', (tester) async {
    final (state, _) = await pumpApp(tester);
    await openFeature(tester, Feature.villagers);
    await tapText(tester, 'Abigail');
    expect(find.byType(VillagerScreen), findsOneWidget);
    expect(find.text('ABIGAIL'), findsOneWidget);
    await tapLabel(tester, 'Salvar Abigail');
    expect(state.favoriteVillagers, ['Abigail']);
    await tapLabel(tester, 'Odeia');
    expect(find.text('Odeia'), findsOneWidget);
    await tapLabel(tester, '${testData.catalog.itemLabel('Clay')}: ver quem gosta');
    expect(find.byType(ItemScreen), findsOneWidget);
    final other = testData.gifts.peopleByTaste('Clay', displayName).values.expand((p) => p).firstWhere((n) => n != 'Abigail');
    await tapText(tester, displayName(other));
    expect(find.text(displayName(other).toUpperCase()), findsOneWidget);
    await pressBack(tester);
    expect(find.byType(ItemScreen), findsOneWidget);
    await pressBack(tester);
    expect(find.text('ABIGAIL'), findsOneWidget);
    expect(find.text('Odeia'), findsOneWidget, reason: 'a aba escolhida continua ao voltar');
    await tapLabel(tester, 'Horários, em breve');
    expect(find.textContaining('Em breve.'), findsOneWidget);
    await tapLabel(tester, 'Voltar');
    expect(find.text('Candidatos de casamento'), findsOneWidget);
  });

  testWidgets('todo morador abre o painel sem erro', (tester) async {
    await pumpApp(tester);
    await openFeature(tester, Feature.villagers);
    for (final v in testData.villagers) {
      await tapLabel(tester, RegExp('^${displayName(v.name)}\$'));
      expect(find.byType(VillagerScreen), findsOneWidget, reason: v.name);
      await pressBack(tester);
      await tester.pumpAndSettle();
    }
  });

  testWidgets('presente certo: no máximo três moradores', (tester) async {
    await pumpApp(tester);
    await openFeature(tester, Feature.giftFinder);
    for (final n in ['Abigail', 'Alex', 'Caroline', 'Clint']) {
      await tapText(tester, n);
    }
    expect(find.text('Moradores (3/3)'), findsOneWidget);
    expect(find.text('Todos amam'), findsOneWidget);
    await tapText(tester, 'Alex');
    await tapText(tester, 'Caroline');
    expect(find.text('Abigail ama'), findsOneWidget);
  });

  testWidgets('planejador: dia digitado, limite e tabela de qualidade', (tester) async {
    await pumpApp(tester);
    await openFeature(tester, Feature.cropPlanner);
    await tapText(tester, '▸ Preço e energia por qualidade');
    expect(find.text('Irídio'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '99');
    await tester.pumpAndSettle();
    expect(find.text('28'), findsOneWidget);
    expect(find.textContaining('Nenhuma cultura desta estação'), findsOneWidget);
    await tapText(tester, 'Inverno');
    expect(find.text('No inverno não se planta ao ar livre.'), findsOneWidget);
  });

  testWidgets('receitas: busca sem acento, marca e filtra as que faltam', (tester) async {
    final (state, _) = await pumpApp(tester);
    await openFeature(tester, Feature.recipes);
    await tester.enterText(find.byType(TextField), 'OMÉLETE');
    await tester.pumpAndSettle();
    expect(find.text('Omelete'), findsOneWidget);
    expect(find.text('Ovo Frito'), findsNothing);
    await tapLabel(tester, 'Aprendi: Omelete');
    expect(state.learnedRecipes, {'Omelet'});
    expect(find.textContaining('1 de 81 aprendidas'), findsOneWidget);
    await tapText(tester, 'Faltando');
    expect(find.text('Omelete'), findsNothing);
  });

  testWidgets('construções: marca como feita', (tester) async {
    final (state, _) = await pumpApp(tester);
    await openFeature(tester, Feature.buildings);
    await tapLabel(tester, 'Construí: Galinheiro');
    expect(state.doneBuildings, {'coop'});
    expect(find.textContaining('1 de 28 feitas'), findsOneWidget);
  });

  testWidgets('habilidades: marcar tudo no 10 abre a maestria', (tester) async {
    final (state, _) = await pumpApp(tester);
    await openFeature(tester, Feature.skills);
    expect(find.text('Tudo no nível 10'), findsOneWidget);
    for (final s in testData.catalog.skills) {
      await tapLabel(tester, '${s.label}, nível 10');
    }
    await tester.enterText(find.byType(TextField), '1500');
    await tester.pumpAndSettle();
    expect(find.text('1.500/10.000'), findsOneWidget);
    await tapLabel(tester, 'Aumentar nível de maestria');
    expect((state.skills.mastery, state.skills.points), (1, 1500));
    await tapText(tester, '🕯️ Maestria');
    expect(find.text('🕯️ Caverna da Maestria'), findsOneWidget);
  });

  testWidgets('animais: filtro e bônus de Artesão', (tester) async {
    await pumpApp(tester);
    await openFeature(tester, Feature.animals);
    expect(find.text('Rende por dia: 50g cru · 190g processado'), findsOneWidget);
    await tapLabel(tester, 'Tenho a profissão Artesão (+40%)');
    expect(find.text('Rende por dia: 50g cru · 266g processado'), findsOneWidget);
    await tapText(tester, '🐄 Estábulo');
    expect(find.text('Rende por dia: 50g cru · 266g processado'), findsNothing);
  });

  testWidgets('pets: adiciona, dá corações e remove', (tester) async {
    final (state, _) = await pumpApp(tester);
    await openFeature(tester, Feature.pets);
    await tester.enterText(find.byType(TextField), ' Mel ');
    await tester.pumpAndSettle();
    await tapText(tester, 'Adicionar');
    expect(state.pets.single.name, 'Mel');
    await tapLabel(tester, '5 corações de Mel');
    expect(find.textContaining('Amizade máxima!'), findsOneWidget);
    await tapLabel(tester, 'Remover Mel');
    expect(state.pets, isEmpty);
    for (final t in ['Como conseguir', 'Amizade', 'Presentes']) {
      await tapText(tester, t);
    }
    expect(find.text('34,4%'), findsNWidgets(2));
  });

  testWidgets('notas: salva sozinha, ao voltar, e apaga só depois de confirmar', (tester) async {
    final (state, storage) = await pumpApp(tester);
    await openFeature(tester, Feature.notes);
    await tapText(tester, '+ Nova nota');
    await tapLabel(tester, 'Salvar e voltar');
    expect(state.notes, isEmpty, reason: 'nota em branco não é salva');

    await tapText(tester, '+ Nova nota');
    await tester.enterText(find.byType(TextField).first, 'Plano');
    await tester.pump(const Duration(milliseconds: 600));
    expect(storage.values['notas-v1'], contains('Plano'));
    await tester.enterText(find.byType(TextField).last, 'Plantar morango');
    await pressBack(tester);
    await tester.pumpAndSettle();
    expect(state.notes.single.body, 'Plantar morango');

    final before = state.notes.single.updatedAt;
    await tapText(tester, 'Plano');
    await pressBack(tester);
    await tester.pumpAndSettle();
    expect(state.notes.single.updatedAt, before, reason: 'só olhar não muda a data');

    await tapText(tester, 'Plantar morango');
    await tapText(tester, 'Apagar nota');
    expect(state.notes, hasLength(1));
    await tapText(tester, 'Apagar');
    expect(state.notes, isEmpty);
    expect(find.text('Nenhuma nota ainda'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(state.notes, isEmpty, reason: 'a nota apagada não volta');
  });

  // Um RenderFlex que estoura reprova o teste sozinho.
  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets('nenhuma função corta conteúdo com a fonte em ${scale}x', (tester) async {
      await pumpApp(
        tester,
        textScale: scale,
        stored: {
          ...introDone,
          'habilidades-v1': '{"levels":{"farming":10,"mining":10,"foraging":10,"fishing":10,"combat":10},"masteryLevel":4,"masteryPoints":99999}',
          'meus-pets-v1': '[{"id":"1","name":"Nome bem comprido do pet","kind":"turtle","hearts":2}]',
          'notas-v1': '[{"id":"a","title":"Uma nota com título comprido","body":"Texto","kind":"meta","pinned":true,"done":true,"updatedAt":5}]',
        },
      );
      for (final f in Feature.values) {
        await openFeature(tester, f);
      }
      await tapText(tester, 'Explorar');
      await openFeature(tester, Feature.villagers);
      for (final n in ['Feiticeiro', 'Sebastian']) {
        await tapText(tester, n);
        await pressBack(tester);
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    });
  }
}

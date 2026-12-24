import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stardew_notes/data/calendar.dart';
import 'package:stardew_notes/data/features.dart';
import 'package:stardew_notes/screens/credits_screen.dart';
import 'package:stardew_notes/screens/home_screen.dart';
import 'package:stardew_notes/ui/components.dart';

import 'helpers.dart';

void main() {
  testWidgets('boas-vindas: preenche tudo e chega ao Início com os atalhos', (tester) async {
    final (state, storage) = await pumpApp(tester, stored: {});
    await tapText(tester, 'Começar');
    await tester.enterText(find.byType(TextField).first, '  Girassol ');
    await tapText(tester, 'Outono');
    await tester.enterText(find.byType(TextField).last, '45');
    await tester.pump();
    expect(find.text('28'), findsOneWidget, reason: 'o dia para no 28');
    await tester.tap(find.bySemanticsLabel('Próximo dia'));
    await tapText(tester, 'Continuar');
    await tapText(tester, 'Receitas');
    await tapText(tester, 'Continuar');
    expect(find.text('Seg, 1 de Inverno'), findsOneWidget, reason: 'o dia marcado aparece');
    expect(find.text('Em 7 dias'), findsOneWidget);
    expect(find.text('Festival do Gelo'), findsOneWidget);
    await tapText(tester, 'Continuar');
    expect(find.text('Onde fica cada coisa'), findsOneWidget);
    await tapText(tester, 'Continuar');
    expect(find.text('Ajuda sem sair do jogo'), findsOneWidget);
    expect(find.text('Pular'), findsNothing);
    await tapText(tester, 'Depois, quero explorar o app');
    expect(find.text('Bem-vindo!'), findsOneWidget);
    expect(find.text('GIRASSOL'), findsOneWidget);
    expect(find.text('Seus atalhos'), findsOneWidget);
    expect(state.day, const GameDay(Season.winter, 1));
    expect(jsonDecode(storage.values['onboarding-v1']!), {
      'done': true,
      'farmName': 'Girassol',
      'interests': ['recipes'],
    });
  });

  testWidgets('pular guarda o que já foi preenchido', (tester) async {
    final (state, _) = await pumpApp(tester, stored: {});
    await tapText(tester, 'Começar');
    await tester.enterText(find.byType(TextField).first, 'Girassol');
    await tapText(tester, 'Verão');
    await tapText(tester, 'Pular');
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(state.introDone, isTrue);
    expect(state.farmName, 'Girassol');
    expect(state.day, const GameDay(Season.summer, 1));
  });

  testWidgets('rever a introdução mantém o que a pessoa já escolheu', (tester) async {
    final (state, _) = await pumpApp(tester);
    await tapText(tester, 'Perfil');
    await tapText(tester, 'Rever a introdução');
    await tapText(tester, 'Pular');
    expect(state.farmName, 'Girassol');
    expect(state.interests, [Interest.gifts]);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('atalhos do Início: três colunas iguais, com fonte $scale', (tester) async {
      final interests = [for (final i in Interest.values) i.name];
      final (state, _) = await pumpApp(
        tester,
        stored: {'onboarding-v1': jsonEncode({'done': true, 'farmName': 'Girassol', 'interests': interests})},
        textScale: scale,
      );
      final chips = find.byType(AppChip);
      final shortcuts = shortcutsFor(state.interests);
      expect(chips, findsNWidgets(shortcuts.length));
      final boxes = [for (var i = 0; i < shortcuts.length; i++) tester.getRect(chips.at(i))];
      for (final (i, box) in boxes.indexed) {
        expect(box.width, closeTo(boxes.first.width, 0.1));
        expect(box.left, closeTo(boxes[i % 3].left, 0.1));
        expect(box.top, boxes[i - i % 3].top);
        expect(box.height, greaterThanOrEqualTo(44));
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('voltar do Android nas boas-vindas volta uma tela', (tester) async {
    await pumpApp(tester, stored: {});
    await tapText(tester, 'Começar');
    expect(find.text('Sua fazenda'), findsOneWidget);
    await pressBack(tester);
    expect(find.text('Seu caderno do vale'), findsOneWidget);
  });

  testWidgets('voltar do Android: desfaz as telas e só sai no segundo toque', (tester) async {
    var exits = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.pop') exits++;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await pumpApp(tester);
    await tapText(tester, 'Explorar');
    await tapText(tester, 'Calendário');
    await pressBack(tester);
    expect(find.text('Todas as funções do app, com o que cada uma pede.'), findsOneWidget);
    await pressBack(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    await pressBack(tester);
    expect(exits, 0);
    await tester.pump(const Duration(seconds: 3)); // passou o prazo: avisa de novo
    await pressBack(tester);
    expect(exits, 0);
    await pressBack(tester);
    expect(exits, 1);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('busca encontra, avisa quando não acha e limpa', (tester) async {
    await pumpApp(tester);
    await tester.enterText(find.byType(TextField), 'plantio');
    await tester.pumpAndSettle();
    expect(find.text('Planejador de plantio'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'xyz');
    await tester.pumpAndSettle();
    expect(find.textContaining('Nenhuma função com “xyz”'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Limpar busca'));
    await tester.pumpAndSettle();
    expect(find.text('Coleções'), findsOneWidget);
  });

  testWidgets('calendário mostra os eventos e a estrela guarda em Salvos', (tester) async {
    await pumpApp(tester);
    await tapText(tester, 'Estações');
    await tester.tap(find.bySemanticsLabel(RegExp('^4 de Primavera')));
    await tester.pumpAndSettle();
    expect(find.text('🎂 Aniversário de Kent', findRichText: true), findsOneWidget);
    await tapText(tester, 'Inverno');
    await tester.tap(find.bySemanticsLabel(RegExp('^17 de Inverno')));
    await tester.pumpAndSettle();
    expect(find.text('Mercado Noturno — Praia', findRichText: true), findsOneWidget);
    expect(find.text('🎂 Aniversário de Feiticeiro', findRichText: true), findsOneWidget);
    await tester.ensureVisible(find.bySemanticsLabel('Salvar Calendário'));
    await tester.tap(find.bySemanticsLabel('Salvar Calendário'));
    await tapText(tester, 'Salvos');
    expect(find.text('Calendário'), findsOneWidget);
  });

  testWidgets('os avisos de app não oficial e gratuito aparecem', (tester) async {
    await pumpApp(tester);
    await tapText(tester, 'Perfil');
    expect(find.textContaining('não oficial e não endossado pela ConcernedApe'), findsOneWidget);
    expect(find.textContaining('sem anúncios e sem compras'), findsOneWidget);
    await tapText(tester, 'Sobre, fontes e licenças');
    expect(find.byType(CreditsScreen), findsOneWidget);
    expect(find.textContaining('será retirado se a ConcernedApe pedir'), findsOneWidget);
  });

  // Um RenderFlex que estoura reprova o teste sozinho.
  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets('nenhuma tela corta conteúdo com a fonte em ${scale}x', (tester) async {
      final (state, _) = await pumpApp(
        tester,
        stored: {...introDone, 'favoritos-v1': '{"features":["notes"],"villagers":["Leah","Wizard"]}'},
        textScale: scale,
      );
      for (final tab in ['Explorar', 'Salvos', 'Perfil']) {
        await tapText(tester, tab);
      }
      await tapText(tester, 'Sobre, fontes e licenças');
      await tapText(tester, 'Início');
      await tapText(tester, homeTiles[3].$1);
      state.reviewIntro();
      await tester.pumpAndSettle();
      await tapText(tester, 'Começar');
      tester.view.viewInsets = const FakeViewPadding(bottom: 320); // teclado aberto
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(SingleChildScrollView)).height, greaterThan(200), reason: 'sobra espaço para digitar');
      tester.view.resetViewInsets();
      for (var i = 0; i < 3; i++) {
        await tapText(tester, 'Continuar');
      }
      expect(find.text('Onde fica cada coisa'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}

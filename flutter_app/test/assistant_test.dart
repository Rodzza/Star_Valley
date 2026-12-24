import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stardew_notes/data/calendar.dart';
import 'package:stardew_notes/data/day_overlay.dart';
import 'package:stardew_notes/screens/assistant_screen.dart';
import 'package:stardew_notes/screens/home_screen.dart';
import 'package:stardew_notes/state/app_state.dart';
import 'package:stardew_notes/state/assistant.dart';
import 'package:stardew_notes/ui/cards.dart';
import 'package:stardew_notes/ui/chip_grid.dart';
import 'package:stardew_notes/ui/components.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

List<String> tips(Season season, int day) => dayTips(GameDay(season, day), testData).lines;

Future<void> resume(WidgetTester tester) async {
  for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
    tester.binding.handleAppLifecycleStateChanged(s);
  }
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('dicas do dia', () {
    test('festival de hoje e de amanhã, sem repetir o que dura mais de um dia', () {
      expect(tips(Season.spring, 13), contains('🎉 Hoje: Festival dos Ovos (Vila Pelicanos)'));
      expect(tips(Season.spring, 12), contains('📅 Amanhã: Festival dos Ovos'));
      expect(tips(Season.spring, 15).where((l) => l.startsWith('📅')), isEmpty);
    });

    test('aniversariante com o que ama, ou o próximo da estação', () {
      expect(tips(Season.fall, 2).any((l) => l.startsWith('🎂 Aniversário de Penny. Ama: ')), isTrue);
      expect(tips(Season.fall, 1), contains('🎂 Próximo aniversário: Penny, dia 2'));
    });

    test('Carrinho de Viagem: sexta, domingo, festivais e a próxima visita virando a estação', () {
      expect(cartOn(const GameDay(Season.fall, 5))?.where, contains('Floresta Cindersap'));
      expect(cartOn(const GameDay(Season.fall, 6)), isNull);
      expect(cartOn(const GameDay(Season.spring, 15))?.where, 'Festival do Deserto');
      expect(cartOn(const GameDay(Season.winter, 16))?.hours, '17h às 2h');
      expect(nextCart(const GameDay(Season.fall, 28)), const GameDay(Season.winter, 5));
      expect(tips(Season.fall, 11), contains('🛒 Próximo Carrinho de Viagem: Sex, dia 12'));
    });

    test('plantio: sugere, avisa no fim da estação e no inverno, sem a semente rara', () {
      expect(tips(Season.spring, 1).any((l) => l.startsWith('🌱 Plantando hoje, vale mais: ')), isTrue);
      expect(tips(Season.fall, 2).join(), isNot(contains('Baga-gema')));
      expect(tips(Season.summer, 28), contains('🌱 Não dá mais tempo de colher nada plantado hoje nesta estação.'));
      expect(tips(Season.winter, 5).any((l) => l.startsWith('❄️ Inverno')), isTrue);
    });

    test('a lista começa no dia marcado e atravessa as estações', () {
      final days = upcomingTips(const GameDay(Season.fall, 27), testData);
      expect(days, hasLength(56));
      expect([days[0].title, days[2].title], ['Sáb, 27 de Outono', 'Seg, 1 de Inverno']);
      expect(advanceDays(const GameDay(Season.winter, 27), 2), const GameDay(Season.spring, 1));
    });
  });

  test('ponte com o Android: formato, permissão negada e plataforma sem o botão', () async {
    const channel = MethodChannel('stardew_notes/assistant');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    expect(await const Assistant().status(), Assistant.off);
    expect(await const Assistant().show(const []), ShowResult.error);

    Object? sent;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'status') return {'granted': true, 'running': true, 'steps': 3};
      sent = call.arguments;
      return null;
    });
    expect(await const Assistant().status(), (granted: true, running: true, steps: 3));
    expect(await const Assistant().show([(title: 'Seg, 1', lines: ['a', 'b'])]), ShowResult.shown);
    expect(jsonDecode(sent! as String), [
      {
        'title': 'Seg, 1',
        'lines': ['a', 'b'],
      },
    ]);

    messenger.setMockMethodCallHandler(channel, (_) async => throw PlatformException(code: 'PERMISSION_DENIED'));
    expect(await const Assistant().show(const []), ShowResult.noPermission);
  });

  testWidgets('voltar do jogo traz os dias do "Dormi", sem contar em dobro', (tester) async {
    final assistant = FakeAssistant(running: true)..steps = 2;
    final (state, storage) = await pumpApp(tester, assistant: assistant, stored: {...introDone, StorageKeys.gameDay: '{"season":"fall","day":27}'});
    expect(state.day, const GameDay(Season.winter, 1));
    expect(jsonDecode(storage.values[StorageKeys.gameDay]!), {'season': 'winter', 'day': 1});
    expect(assistant.sent.first.title, 'Seg, 1 de Inverno');

    assistant.steps = 1;
    await Future.wait([state.syncAssistant(), state.syncAssistant()]);
    expect(state.day, const GameDay(Season.winter, 2));
    assistant.steps = 1;
    await resume(tester);
    expect(state.day, const GameDay(Season.winter, 3));
  });

  testWidgets('dia trocado por um backup também chega ao botão', (tester) async {
    final assistant = FakeAssistant(running: true);
    final (state, storage) = await pumpApp(tester, assistant: assistant);
    storage.values[StorageKeys.gameDay] = '{"season":"summer","day":5}';
    await state.load();
    expect(assistant.sent.first.title, 'Sex, 5 de Verão');
  });

  testWidgets('tela: pede a permissão, mostra, muda o dia e esconde', (tester) async {
    final assistant = FakeAssistant(granted: false);
    await pumpApp(tester, assistant: assistant);
    await tapText(tester, 'Explorar');
    await tapText(tester, 'Assistente flutuante');
    expect(find.textContaining('Status: não permitido'), findsOneWidget);
    await tapText(tester, 'Mostrar botão sobre o jogo');
    expect(assistant.running, isFalse, reason: 'sem permissão o botão fica apagado');
    await tapText(tester, 'Abrir configuração de permissão');
    expect(assistant.permissionRequests, 1);

    assistant.granted = true;
    await resume(tester);
    expect(find.textContaining('Status: permitido'), findsOneWidget);
    await tapText(tester, 'Mostrar botão sobre o jogo');
    expect(assistant.sent.first.title, 'Seg, 1 de Primavera');
    expect(find.textContaining('Botão ativado.'), findsOneWidget);

    await tapText(tester, 'Outono');
    await tester.enterText(find.byType(TextField), '45');
    await tester.pumpAndSettle();
    expect(assistant.sent.first.title, 'Dom, 28 de Outono');
    await tester.tap(find.bySemanticsLabel('Próximo dia'));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byType(InfoCard), matching: find.text('Seg, 1 de Inverno')), findsOneWidget);
    expect(assistant.sent.first.title, 'Seg, 1 de Inverno');

    await tapText(tester, 'Esconder botão');
    expect(assistant.running, isFalse);
    expect(find.text('Botão desativado.'), findsOneWidget);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('estações em uma linha de quatro colunas iguais, com fonte $scale', (tester) async {
      await pumpApp(tester, textScale: scale);
      for (final screen in ['Assistente flutuante', 'Planejador de plantio']) {
        await tapText(tester, 'Explorar');
        await tapText(tester, screen);
        final chips = find.descendant(of: find.byType(SeasonChips).last, matching: find.byType(AppChip));
        final boxes = [for (var i = 0; i < 4; i++) tester.getRect(chips.at(i))];
        expect(boxes.map((b) => b.top).toSet(), hasLength(1), reason: screen);
        expect(boxes.map((b) => b.width.round()).toSet(), hasLength(1), reason: screen);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('boas-vindas: leva para a configuração do assistente', (tester) async {
    await pumpApp(tester, stored: {});
    await tapText(tester, 'Começar');
    for (var i = 0; i < 4; i++) {
      await tapText(tester, 'Continuar');
    }
    await tapText(tester, 'Configurar o assistente');
    expect(find.byType(AssistantScreen), findsOneWidget);
    await pressBack(tester);
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('sem Android: as boas-vindas pulam o assistente e a tela só mostra a prévia', (tester) async {
    final assistant = FakeAssistant(granted: false, supported: false);
    await pumpApp(tester, stored: {}, assistant: assistant);
    await tapText(tester, 'Começar');
    for (var i = 0; i < 3; i++) {
      await tapText(tester, 'Continuar');
    }
    await tapText(tester, 'Explorar o app');
    await tapText(tester, 'Explorar');
    await tapText(tester, 'Assistente flutuante');
    expect(find.text('Só no app Android'), findsOneWidget);
    expect(find.text('Abrir configuração de permissão'), findsNothing);
  });
}

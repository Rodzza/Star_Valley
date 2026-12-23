import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stardew_notes/app.dart';
import 'package:stardew_notes/state/app_state.dart';
import 'package:stardew_notes/state/device_files.dart';
import 'package:stardew_notes/state/storage.dart';

import 'helpers.dart';
import 'save_fixture.dart';

class FakeFiles extends DeviceFiles {
  PickedFile? next;
  bool accept = true;
  final saved = <String, String>{};

  void offer(String name, String content, {int? size}) {
    final bytes = utf8.encode(content);
    next = PickedFile(name, size ?? bytes.length, () async => bytes);
  }

  @override
  Future<PickedFile?> pick() async => next;
  @override
  Future<bool> save(String name, Uint8List bytes) async {
    if (accept) saved[name] = utf8.decode(bytes);
    return accept;
  }
}

Future<(FakeFiles, MemoryStorage)> open(WidgetTester tester, String option, {Map<String, String> stored = introDone, double textScale = 1}) async {
  tester.view.physicalSize = const Size(384, 832);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  // Sem isto, o segundo teste a ler o mesmo arquivo do app fica esperando para sempre.
  rootBundle.clear();
  final files = FakeFiles();
  final storage = MemoryStorage(stored);
  final state = AppState(storage, testData, files: files);
  await state.load();
  await tester.pumpWidget(StardewNotesApp(state: state));
  await tester.pumpAndSettle();
  await tap(tester, 'Perfil');
  await tap(tester, option);
  await settle(tester);
  return (files, storage);
}

/// Espera também o que roda fora da tela (ler arquivo do app, ler o save).
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

const backupOption = 'Backup e restauração';
const saveOption = 'Importar ou ver meu save';

void main() {
  testWidgets('backup: cria o arquivo e avisa quando a pessoa desiste', (tester) async {
    final (files, _) = await open(tester, backupOption);
    await tap(tester, 'Criar arquivo de backup');
    expect(find.textContaining('Backup salvo: stardew-notes-backup-'), findsOneWidget);
    expect(jsonDecode(files.saved.values.single), containsPair('data', introDone));
    files.accept = false;
    await tap(tester, 'Criar arquivo de backup');
    expect(find.textContaining('Nenhum arquivo foi salvo'), findsOneWidget);
  });

  testWidgets('restaurar: recusa arquivo errado, pede confirmação e atualiza o app na hora', (tester) async {
    final (files, storage) = await open(tester, backupOption);
    files.offer('foto.json', '{"app":"outro"}');
    await tap(tester, 'Escolher arquivo de backup');
    expect(find.textContaining('não é um backup do Stardew Notes'), findsOneWidget);
    files.offer('b.json', jsonEncode({
      'app': 'stardew-notes', 'version': 1, 'exportedAt': '2026-11-17T12:00:00Z',
      'data': {'onboarding-v1': '{"done":true,"farmName":"Lua","interests":[]}'},
    }));
    await tap(tester, 'Escolher arquivo de backup');
    expect(find.textContaining('Criado em 17/11/2026'), findsOneWidget);
    await tap(tester, 'Cancelar');
    expect(find.text('Restaurar este backup?'), findsNothing);
    expect(storage.values, introDone);
    await tap(tester, 'Escolher arquivo de backup');
    await tap(tester, 'Restaurar');
    expect(find.textContaining('Backup restaurado'), findsOneWidget);
    await tap(tester, 'Início');
    expect(find.text('LUA'), findsOneWidget);
  });

  testWidgets('save: o tutorial muda com o caminho, recusa arquivo errado e mostra o progresso', (tester) async {
    final (files, storage) = await open(tester, saveOption);
    expect(find.textContaining('cabo USB'), findsNothing);
    await tap(tester, 'Com um computador');
    expect(find.textContaining('cabo USB'), findsOneWidget);
    files.offer('foto.jpg', 'nada');
    await tap(tester, 'Escolher arquivo do save');
    await settle(tester);
    expect(find.textContaining('Este não é o arquivo do save'), findsOneWidget);
    files.offer('grande', '', size: 100 << 20);
    await tap(tester, 'Escolher arquivo do save');
    expect(find.textContaining('grande demais'), findsOneWidget);
    files.offer('Vale_123456789', mainSave());
    await tap(tester, 'Escolher arquivo do save');
    await settle(tester);
    expect(find.text('Vale & Cia'), findsOneWidget);
    expect(find.text('Rodrigo · Outono, dia 12, ano 2'), findsOneWidget);
    expect(find.text('Atualizar o progresso'), findsOneWidget);
    expect(storage.values, contains('valley.save.v2'));
    await tap(tester, 'Início');
    expect(find.text('VALE & CIA'), findsOneWidget, reason: 'o Início usa o nome da fazenda do save');
  });

  for (final scale in [1.5, 2.0]) {
    testWidgets('nada corta com a fonte em ${scale}x', (tester) async {
      final (files, _) = await open(tester, backupOption, textScale: scale);
      files.offer('b.json', '{"app":"stardew-notes","version":1,"data":{}}');
      await tap(tester, 'Escolher arquivo de backup');
      await tap(tester, '← Voltar');
      await tap(tester, saveOption);
      await settle(tester);
      files.offer('Vale_1', mainSave());
      await tap(tester, 'Escolher arquivo do save');
      await settle(tester);
      expect(find.text('Vale & Cia'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}

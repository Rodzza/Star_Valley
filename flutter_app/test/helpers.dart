import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stardew_notes/app.dart';
import 'package:stardew_notes/data/calendar.dart';
import 'package:stardew_notes/data/game_data.dart';
import 'package:stardew_notes/data/villagers.dart';
import 'package:stardew_notes/state/app_state.dart';
import 'package:stardew_notes/state/storage.dart';

const testData = GameData(
  villagers: [
    Villager(name: 'Kent', season: Season.spring, day: 4),
    Villager(name: 'Wizard', season: Season.winter, day: 17),
  ],
  cropSources: [WikiSource('Amaranth', 'https://example.com/a', 'https://example.com/a?h', '2025-01-07')],
  giftSources: [],
);

const introDone = {'onboarding-v1': '{"done":true,"farmName":"Girassol","interests":["gifts"]}'};

Future<(AppState, MemoryStorage)> pumpApp(WidgetTester tester, {Map<String, String> stored = introDone, double textScale = 1}) async {
  tester.view.physicalSize = const Size(384, 832);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final storage = MemoryStorage(stored);
  final state = AppState(storage, testData);
  await state.load();
  await tester.pumpWidget(StardewNotesApp(state: state));
  await tester.pumpAndSettle();
  return (state, storage);
}

/// Botão voltar do Android.
Future<void> pressBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pump();
}

/// Arquivo da versão web, para conferir que as duas continuam iguais.
String webFile(String path) => File('../src/$path').readAsStringSync();

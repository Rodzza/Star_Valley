import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stardew_notes/app.dart';
import 'package:stardew_notes/data/catalog.dart';
import 'package:stardew_notes/data/day_overlay.dart';
import 'package:stardew_notes/data/game_data.dart';
import 'package:stardew_notes/state/app_state.dart';
import 'package:stardew_notes/state/assistant.dart';
import 'package:stardew_notes/state/storage.dart';

/// Os mesmos dados que vão no app.
final testData = () {
  Json read(String name) => jsonDecode(File('assets/dados/$name.json').readAsStringSync()) as Json;
  return GameData.fromJson(villagers: read('villagers'), crops: read('crops'), gifts: read('gifts'), catalog: read('catalogo'));
}();

const introDone = {'onboarding-v1': '{"done":true,"farmName":"Girassol","interests":["gifts"]}'};

/// Assistente de mentira: guarda o que o app enviou e imita o serviço do Android.
class FakeAssistant extends Assistant {
  FakeAssistant({this.granted = true, this.running = false, this.supported = true});

  bool granted;
  bool running;
  int steps = 0;
  int permissionRequests = 0;
  List<DayTips> sent = const [];

  @override
  final bool supported;

  @override
  Future<AssistantStatus> status() async => (granted: granted, running: running, steps: steps);

  @override
  Future<void> requestPermission() async => permissionRequests++;

  @override
  Future<ShowResult> show(List<DayTips> days) async {
    if (!granted) return ShowResult.noPermission;
    sent = days;
    running = true;
    steps = 0;
    return ShowResult.shown;
  }

  @override
  Future<void> hide() async => running = false;
}

Future<(AppState, MemoryStorage)> pumpApp(
  WidgetTester tester, {
  Map<String, String> stored = introDone,
  double textScale = 1,
  Assistant? assistant,
}) async {
  tester.view.physicalSize = const Size(384, 832);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final storage = MemoryStorage(stored);
  final state = AppState(storage, testData, assistant: assistant ?? FakeAssistant());
  await state.load();
  await tester.pumpWidget(StardewNotesApp(state: state));
  await tester.pumpAndSettle();
  return (state, storage);
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

/// Botão voltar do Android.
Future<void> pressBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pump();
}

/// Arquivo da versão web, para conferir que as duas continuam iguais.
String webFile(String path) => File('../src/$path').readAsStringSync();

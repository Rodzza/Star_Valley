import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/game_data.dart';
import 'state/app_state.dart';
import 'state/storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // As fontes são OFL: a licença acompanha o app.
  LicenseRegistry.addLicense(() async* {
    for (final font in ['Fraunces', 'Nunito']) {
      yield LicenseEntryWithLineBreaks([font], await rootBundle.loadString('assets/fonts/$font-OFL.txt'));
    }
  });
  final state = AppState(DeviceStorage(), await GameData.load());
  await state.load();
  runApp(StardewNotesApp(state: state));
}

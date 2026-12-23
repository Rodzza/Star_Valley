import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../data/day_overlay.dart';

/// Situação do botão no Android. [steps] = dias avançados com "Dormi" desde o último envio.
typedef AssistantStatus = ({bool granted, bool running, int steps});

enum ShowResult { shown, noPermission, error }

/// Ponte com o serviço Android do botão flutuante (`AssistantService.kt`).
class Assistant {
  const Assistant();

  static const _channel = MethodChannel('stardew_notes/assistant');
  static const AssistantStatus off = (granted: false, running: false, steps: 0);

  /// O botão só existe no Android; nas outras plataformas dá para ver a prévia.
  bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<AssistantStatus> status() async {
    final s = await _call<Map<Object?, Object?>>('status');
    return s == null ? off : (granted: s['granted'] == true, running: s['running'] == true, steps: s['steps'] as int? ?? 0);
  }

  /// Abre a tela do Android que libera "Exibir sobre outros apps".
  Future<void> requestPermission() => _call<void>('requestPermission');

  Future<ShowResult> show(List<DayTips> days) async {
    try {
      await _channel.invokeMethod<void>('showDays', jsonEncode([for (final d in days) {'title': d.title, 'lines': d.lines}]));
      return ShowResult.shown;
    } on PlatformException catch (e) {
      return e.code == 'PERMISSION_DENIED' ? ShowResult.noPermission : ShowResult.error;
    } on MissingPluginException {
      return ShowResult.error;
    }
  }

  Future<void> hide() => _call<void>('hide');

  /// Nulo quando o Android recusa ou a plataforma não tem o botão.
  Future<T?> _call<T>(String method) async {
    try {
      return await _channel.invokeMethod<T>(method);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}

import 'dart:async';
import 'dart:convert';

import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../data/calendar.dart';
import '../data/features.dart';
import '../data/game_data.dart';
import 'device_files.dart';
import 'storage.dart';

/// Chaves gravadas no aparelho, iguais às da versão web.
abstract final class StorageKeys {
  static const onboarding = 'onboarding-v1';
  static const favorites = 'favoritos-v1';
  static const gameDay = 'dia-do-jogo-v1';
  static const save = 'valley.save.v2';
  static const portraitIndex = 'retratos-v1';
  static const portraitPrefix = 'retrato-v1:';
}

/// Tudo o que as telas leem e mudam. Cada mudança é gravada na hora.
class AppState extends ChangeNotifier {
  AppState(this._storage, this.data, {this.files = const DeviceFiles()});

  final Storage _storage;
  final GameData data;
  final DeviceFiles files;

  /// Para o backup e o save importado, que gravam direto. Depois de gravar, chame [load].
  Storage get storage => _storage;

  bool introDone = false;
  String farmName = '';
  List<Interest> interests = const [];
  List<Feature> favoriteFeatures = const [];
  List<String> favoriteVillagers = const [];
  GameDay day = const GameDay(Season.spring, 1);

  /// Nome da fazenda lido do save importado; vale mais que o digitado.
  String? saveFarmName;

  /// Imagens que a pessoa escolheu para os moradores, só neste aparelho.
  final Map<String, Uint8List> portraits = {};

  String get farmLabel => saveFarmName ?? (farmName.isEmpty ? 'Seu vale' : farmName);

  Future<void> load() async {
    final intro = await _json(StorageKeys.onboarding);
    if (intro is Map) {
      introDone = intro['done'] == true;
      final name = intro['farmName'];
      farmName = name is String ? name.characters.take(40).toString() : '';
      interests = _list(intro['interests']).map(Interest.byId).nonNulls.toList();
    }
    final fav = await _json(StorageKeys.favorites);
    if (fav is Map) {
      favoriteFeatures = _list(fav['features']).map(Feature.byId).nonNulls.toList();
      favoriteVillagers = _list(fav['villagers']).whereType<String>().where((n) => n.isNotEmpty).take(100).toList();
    }
    final d = await _json(StorageKeys.gameDay);
    if (d is Map) {
      final season = Season.values.where((s) => s.name == d['season']).firstOrNull;
      final n = d['day'];
      if (season != null && n is int && n >= 1 && n <= daysInSeason) day = GameDay(season, n);
    }
    final save = await _json(StorageKeys.save);
    saveFarmName = null;
    if (save case {'save': {'farmName': final String name}} when name.isNotEmpty) saveFarmName = name;
    for (final key in _list(await _json(StorageKeys.portraitIndex)).whereType<String>()) {
      final bytes = _decodeImage(await _read(StorageKeys.portraitPrefix + key));
      if (bytes != null) portraits[key] = bytes;
    }
    notifyListeners();
  }

  void finishIntro({required String farmName, required List<Interest> interests, required GameDay day}) {
    introDone = true;
    this.farmName = farmName.trim();
    this.interests = List.of(interests);
    this.day = day;
    _write(StorageKeys.gameDay, {'season': day.season.name, 'day': day.day});
    _saveIntro();
  }

  void reviewIntro() {
    introDone = false;
    _saveIntro();
  }

  void toggleFeature(Feature f) {
    favoriteFeatures = _toggled(favoriteFeatures, f);
    _write(StorageKeys.favorites, {
      'features': [for (final f in favoriteFeatures) f.name],
      'villagers': favoriteVillagers,
    });
    notifyListeners();
  }

  void _saveIntro() {
    _write(StorageKeys.onboarding, {
      'done': introDone,
      'farmName': farmName,
      'interests': [for (final i in interests) i.name],
    });
    notifyListeners();
  }

  void _write(String key, Object value) => unawaited(_storage.set(key, jsonEncode(value)).catchError((Object _) {}));

  Future<String?> _read(String key) async {
    try {
      return await _storage.get(key);
    } catch (_) {
      return null; // sem armazenamento: usa o padrão
    }
  }

  Future<Object?> _json(String key) async {
    final raw = await _read(key);
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } on FormatException {
      return null;
    }
  }

  static List<Object?> _list(Object? v) => v is List ? v : const [];

  static List<T> _toggled<T>(List<T> list, T item) => list.contains(item) ? list.where((x) => x != item).toList() : [...list, item];

  static Uint8List? _decodeImage(String? url) {
    if (url == null || !url.startsWith('data:image/')) return null;
    try {
      return base64Decode(url.substring(url.indexOf(',') + 1));
    } on FormatException {
      return null;
    }
  }
}

/// Entrega o [AppState] às telas e as redesenha quando ele muda.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

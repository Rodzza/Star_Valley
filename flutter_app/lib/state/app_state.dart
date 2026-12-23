import 'dart:async';
import 'dart:convert';

import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../account/account_service.dart';
import '../data/calendar.dart';
import '../data/day_overlay.dart';
import '../data/features.dart';
import '../data/game_data.dart';
import '../data/notes.dart';
import '../data/progress.dart';
import '../data/villagers.dart';
import 'assistant.dart';
import 'portrait_image.dart';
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
  static const notes = 'notas-v1';
  static const recipes = 'receitas-aprendidas-v1';
  static const buildings = 'construcoes-feitas-v1';
  static const skills = 'habilidades-v1';
  static const pets = 'meus-pets-v1';
}

/// Tudo o que as telas leem e mudam. Cada mudança é gravada na hora.
class AppState extends ChangeNotifier {
  AppState(this._storage, this.data, {this.files = const DeviceFiles(), this.account, this.assistant = const Assistant()});

  final Storage _storage;
  final GameData data;
  final DeviceFiles files;
  final Assistant assistant;

  /// Conta opcional, para o backup online. Nula quando não deu para iniciar.
  final AccountService? account;

  /// Para o backup e o save importado, que gravam direto. Depois de gravar, chame [load].
  Storage get storage => _storage;

  bool introDone = false;
  String farmName = '';
  List<Interest> interests = const [];
  List<Feature> favoriteFeatures = const [];
  List<String> favoriteVillagers = const [];
  GameDay day = const GameDay(Season.spring, 1);

  /// Assistente flutuante: permissão do Android e botão ativo. Atualizados por [syncAssistant].
  bool assistantGranted = false;
  bool assistantRunning = false;

  /// Nome da fazenda lido do save importado; vale mais que o digitado.
  String? saveFarmName;

  /// Imagens que a pessoa escolheu para os moradores, só neste aparelho. Chave: [villagerSlug].
  final Map<String, Uint8List> portraits = {};

  List<Note> notes = const [];
  Set<String> learnedRecipes = const {};
  Set<String> doneBuildings = const {};
  SkillProgress skills = const SkillProgress();
  List<MyPet> pets = const [];

  String get farmLabel => saveFarmName ?? (farmName.isEmpty ? 'Seu vale' : farmName);

  Future<void> load() async {
    final intro = await readJson(StorageKeys.onboarding);
    if (intro is Map) {
      introDone = intro['done'] == true;
      final name = intro['farmName'];
      farmName = name is String ? name.characters.take(40).toString() : '';
      interests = _list(intro['interests']).map(Interest.byId).nonNulls.toList();
    }
    final fav = await readJson(StorageKeys.favorites);
    if (fav is Map) {
      favoriteFeatures = _list(fav['features']).map(Feature.byId).nonNulls.toList();
      favoriteVillagers = _list(fav['villagers']).whereType<String>().where((n) => n.isNotEmpty).take(100).toList();
    }
    final previousDay = day;
    final d = await readJson(StorageKeys.gameDay);
    if (d is Map) {
      final season = Season.values.where((s) => s.name == d['season']).firstOrNull;
      final n = d['day'];
      if (season != null && n is int && n >= 1 && n <= daysInSeason) day = GameDay(season, n);
    }
    final save = await readJson(StorageKeys.save);
    saveFarmName = null;
    if (save case {'save': {'farmName': final String name}} when name.isNotEmpty) saveFarmName = name;
    notes = _list(await readJson(StorageKeys.notes)).map(Note.tryParse).nonNulls.toList();
    learnedRecipes = _list(await readJson(StorageKeys.recipes)).whereType<String>().toSet();
    doneBuildings = _list(await readJson(StorageKeys.buildings)).whereType<String>().toSet();
    skills = SkillProgress.fromJson(await readJson(StorageKeys.skills));
    pets = _list(await readJson(StorageKeys.pets)).map(MyPet.tryParse).nonNulls.toList();
    portraits.clear();
    for (final key in _list(await readJson(StorageKeys.portraitIndex)).whereType<String>()) {
      final bytes = _decodeImage(await _read(StorageKeys.portraitPrefix + key));
      if (bytes != null) portraits[key] = bytes;
    }
    // Backup restaurado com outro dia: o botão acompanha.
    if (day != previousDay) _resendDays();
    notifyListeners();
  }

  void finishIntro({required String farmName, required List<Interest> interests, required GameDay day}) {
    introDone = true;
    this.farmName = farmName.trim();
    this.interests = List.of(interests);
    setDay(day);
    _saveIntro();
  }

  /// Muda o dia do jogo e, com o assistente ativo, o que ele mostra.
  void setDay(GameDay d) {
    day = d;
    writeJson(StorageKeys.gameDay, {'season': d.season.name, 'day': d.day});
    _resendDays();
    notifyListeners();
  }

  void _resendDays() {
    if (assistantRunning) unawaited(assistant.show(upcomingTips(day, data)));
  }

  Future<void>? _syncing;

  /// Traz para o app os dias avançados no botão ("Dormi") e reenvia a lista a partir do dia atual, o que
  /// também traz de volta o botão escondido no "✕". Uma por vez, para o "Dormi" não contar em dobro.
  Future<void> syncAssistant() => _syncing ??= _syncAssistant().whenComplete(() => _syncing = null);

  Future<void> _syncAssistant() async {
    final status = await assistant.status();
    assistantGranted = status.granted;
    assistantRunning = status.running;
    if (status.running) {
      setDay(advanceDays(day, status.steps));
    } else {
      notifyListeners();
    }
  }

  Future<ShowResult> showAssistant() async {
    final result = await assistant.show(upcomingTips(day, data));
    if (result == ShowResult.shown) assistantRunning = true;
    if (result == ShowResult.noPermission) assistantGranted = false;
    notifyListeners();
    return result;
  }

  Future<void> hideAssistant() async {
    await assistant.hide();
    assistantRunning = false;
    notifyListeners();
  }

  void reviewIntro() {
    introDone = false;
    _saveIntro();
  }

  void toggleFeature(Feature f) {
    favoriteFeatures = _toggled(favoriteFeatures, f);
    _saveFavorites();
  }

  void toggleVillager(String name) {
    favoriteVillagers = _toggled(favoriteVillagers, name);
    _saveFavorites();
  }

  void _saveFavorites() {
    writeJson(StorageKeys.favorites, {
      'features': [for (final f in favoriteFeatures) f.name],
      'villagers': favoriteVillagers,
    });
    notifyListeners();
  }

  /// Guarda a nota (nova ou editada). Uma nota em branco sai da lista.
  void saveNote(Note note) {
    notes = [...notes.where((n) => n.id != note.id), if (!note.isEmpty) note];
    _saveNotes();
  }

  void deleteNote(String id) {
    notes = notes.where((n) => n.id != id).toList();
    _saveNotes();
  }

  void _saveNotes() {
    writeJson(StorageKeys.notes, notes);
    notifyListeners();
  }

  void toggleRecipe(String name) {
    learnedRecipes = _toggled(learnedRecipes, name).toSet();
    writeJson(StorageKeys.recipes, learnedRecipes.toList());
    notifyListeners();
  }

  void toggleBuilding(String id) {
    doneBuildings = _toggled(doneBuildings, id).toSet();
    writeJson(StorageKeys.buildings, doneBuildings.toList());
    notifyListeners();
  }

  void saveSkills(SkillProgress progress) {
    skills = progress;
    writeJson(StorageKeys.skills, progress);
    notifyListeners();
  }

  void savePets(List<MyPet> list) {
    pets = list;
    writeJson(StorageKeys.pets, list);
    notifyListeners();
  }

  /// Guarda o retrato escolhido na galeria. Lança [PortraitException] com a mensagem para a pessoa.
  Future<void> setPortrait(String villager, Uint8List bytes) async {
    await checkPortrait(bytes);
    final key = villagerSlug(villager);
    try {
      await _storage.set(StorageKeys.portraitPrefix + key, portraitDataUrl(bytes));
    } catch (_) {
      throw const PortraitException('Sem espaço para salvar a imagem neste aparelho.');
    }
    portraits[key] = bytes;
    _savePortraitIndex();
  }

  Future<void> removePortrait(String villager) async {
    final key = villagerSlug(villager);
    await _storage.remove(StorageKeys.portraitPrefix + key);
    portraits.remove(key);
    _savePortraitIndex();
  }

  void _savePortraitIndex() {
    writeJson(StorageKeys.portraitIndex, portraits.keys.toList());
    notifyListeners();
  }

  void _saveIntro() {
    writeJson(StorageKeys.onboarding, {
      'done': introDone,
      'farmName': farmName,
      'interests': [for (final i in interests) i.name],
    });
    notifyListeners();
  }

  /// Grava na hora, no mesmo formato da versão web.
  void writeJson(String key, Object value) => unawaited(_storage.set(key, jsonEncode(value)).catchError((Object _) {}));

  Future<String?> _read(String key) async {
    try {
      return await _storage.get(key);
    } catch (_) {
      return null; // sem armazenamento: usa o padrão
    }
  }

  /// Nulo quando não há nada gravado ou o que há está estragado.
  Future<Object?> readJson(String key) async {
    final raw = await _read(key);
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } on FormatException {
      return null;
    }
  }

  static List<Object?> _list(Object? v) => v is List ? v : const [];

  static List<T> _toggled<T>(Iterable<T> list, T item) => list.contains(item) ? list.where((x) => x != item).toList() : [...list, item];

  static Uint8List? _decodeImage(String? dataUrl) {
    if (dataUrl == null || !dataUrl.startsWith('data:image/')) return null;
    try {
      return base64Decode(dataUrl.substring(dataUrl.indexOf(',') + 1));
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

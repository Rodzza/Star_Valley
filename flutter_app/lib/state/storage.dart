import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_android/shared_preferences_android.dart';

/// Onde o app guarda texto por chave.
abstract interface class Storage {
  Future<String?> get(String key);
  Future<void> set(String key, String value);
  Future<void> remove(String key);

  /// Tudo o que está guardado (para o backup).
  Future<Map<String, String>> getAll();
}

/// Usa o MESMO arquivo do Capacitor Preferences ("CapacitorStorage") e as mesmas chaves da versão web.
/// Assim, quando esta versão substituir a atual, notas, favoritos e progresso continuam no aparelho.
class DeviceStorage implements Storage {
  DeviceStorage()
    : _prefs = SharedPreferencesAsync(
        options: !kIsWeb && defaultTargetPlatform == TargetPlatform.android
            ? const SharedPreferencesAsyncAndroidOptions(
                backend: SharedPreferencesAndroidBackendLibrary.SharedPreferences,
                originalSharedPreferencesOptions: AndroidSharedPreferencesStoreOptions(fileName: 'CapacitorStorage'),
              )
            : const SharedPreferencesOptions(),
      );

  final SharedPreferencesAsync _prefs;

  @override
  Future<String?> get(String key) => _prefs.getString(key);
  @override
  Future<void> set(String key, String value) => _prefs.setString(key, value);
  @override
  Future<void> remove(String key) => _prefs.remove(key);
  @override
  Future<Map<String, String>> getAll() async => {
    for (final e in (await _prefs.getAll()).entries)
      if (e.value case final String text) e.key: text,
  };
}

class MemoryStorage implements Storage {
  MemoryStorage([Map<String, String>? initial]) : values = {...?initial};

  final Map<String, String> values;

  @override
  Future<String?> get(String key) async => values[key];
  @override
  Future<void> set(String key, String value) async => values[key] = value;
  @override
  Future<void> remove(String key) async => values.remove(key);
  @override
  Future<Map<String, String>> getAll() async => {...values};
}

import 'dart:convert';

import '../state/app_state.dart';
import '../state/storage.dart';
import 'parse_save.dart';

/// Último save importado, no mesmo formato da versão web.
class StoredSave {
  const StoredSave({required this.importedAt, required this.fileName, required this.save});

  final DateTime importedAt;
  final String fileName;
  final ParsedSave save;

  static Future<StoredSave?> load(Storage storage) async {
    try {
      if (jsonDecode(await storage.get(StorageKeys.save) ?? 'null') case {
        'importedAt': final String at,
        'fileName': final String name,
        'save': final Map<String, Object?> save,
      }) {
        return StoredSave(importedAt: DateTime.parse(at), fileName: name, save: ParsedSave(save));
      }
    } on Exception {
      // guardado com defeito: a tela volta a pedir o arquivo
    }
    return null;
  }

  Future<void> store(Storage storage) => storage.set(
    StorageKeys.save,
    jsonEncode({'importedAt': importedAt.toUtc().toIso8601String(), 'fileName': fileName, 'save': save.json}),
  );
}

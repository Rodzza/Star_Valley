import 'dart:convert';

import '../state/storage.dart';

const maxBackupBytes = 20 * 1024 * 1024;

/// Qual backup da conta este celular já tem. Só vale neste aparelho, então fica fora dos backups.
const cloudMarkKey = 'conta-backup-v1';

final _portraitKey = RegExp('^retrato');
final _validKey = RegExp(r'^[\w.:-]{1,80}$');

/// O arquivo escolhido não serve. A mensagem vai para a tela.
class InvalidBackup implements Exception {
  const InvalidBackup(this.message);

  final String message;
}

/// Arquivo de backup, igual ao da versão web (`src/backup/backup.ts`): um abre o do outro.
class Backup {
  const Backup(this.exportedAt, this.data);

  final DateTime? exportedAt;
  final Map<String, String> data;

  /// Junta tudo o que o app guarda. Os retratos (imagens) só entram se pedido.
  static Future<Backup> create(Storage storage, {required bool includePortraits, required DateTime now}) async {
    final all = await storage.getAll();
    return Backup(now, {
      for (final e in all.entries)
        if (e.key != cloudMarkKey && (includePortraits || !_portraitKey.hasMatch(e.key))) e.key: e.value,
    });
  }

  /// Confere o arquivo antes de restaurar, ou lança [InvalidBackup].
  factory Backup.parse(String text) {
    final Object? raw;
    try {
      raw = jsonDecode(text);
    } on FormatException {
      throw const InvalidBackup('Esse arquivo não é um backup. Procure o que começa com “stardew-notes-backup”.');
    }
    if (raw is! Map || raw['app'] != 'stardew-notes') throw const InvalidBackup('Esse arquivo não é um backup do Stardew Notes.');
    if (raw['version'] != 1) throw const InvalidBackup('Backup de uma versão mais nova do app. Atualize o app e tente de novo.');
    final data = raw['data'];
    if (data is! Map) throw const InvalidBackup('O backup está incompleto.');
    final out = <String, String>{};
    for (final MapEntry(:key, :value) in data.entries) {
      if (key is! String || value is! String || !_validKey.hasMatch(key)) throw const InvalidBackup('O backup tem dados inválidos.');
      out[key] = value;
    }
    return Backup(DateTime.tryParse('${raw['exportedAt']}'), out);
  }

  String encode() => jsonEncode({
    'app': 'stardew-notes',
    'version': 1,
    'exportedAt': exportedAt?.toUtc().toIso8601String() ?? '',
    'data': data,
  });

  /// Grava por cima do que está no aparelho. O que não está no backup fica como está.
  Future<void> restore(Storage storage) async {
    for (final e in data.entries) {
      if (e.key == cloudMarkKey) continue;
      await storage.set(e.key, e.value);
    }
  }
}

String backupFileName(DateTime now) => 'stardew-notes-backup-${now.toIso8601String().substring(0, 10)}.json';

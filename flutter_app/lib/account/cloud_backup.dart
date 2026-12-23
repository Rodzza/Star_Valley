import 'dart:convert';

import '../backup/backup.dart';
import '../state/storage.dart';
import 'account_service.dart';

/// Leva o backup do app para a conta e de volta. Lembra qual backup da conta este celular já tem, para nunca trocar,
/// sem perguntar, um que veio de outro celular.
class CloudBackups {
  const CloudBackups(this._account, this._storage);

  final AccountService _account;
  final Storage _storage;

  /// Verdadeiro quando o backup da conta, de [date], foi feito ou restaurado por último neste celular.
  Future<bool> isFromHere(DateTime date) async {
    try {
      final seen = jsonDecode(await _storage.get(cloudMarkKey) ?? 'null');
      return seen is Map && seen['email'] == _account.email && seen['savedAt'] == date.toUtc().toIso8601String();
    } on FormatException {
      return false;
    }
  }

  /// Os retratos ficam de fora: são imagens e passariam do limite da conta.
  Future<DateTime> save(DateTime now) async {
    final backup = await Backup.create(_storage, includePortraits: false, now: now);
    final date = await _account.saveBackup(backup.encode());
    await _remember(date);
    return date;
  }

  /// Falso quando a conta não tem backup.
  Future<bool> restore() async {
    final cloud = await _account.loadBackup();
    if (cloud == null) return false;
    await Backup.parse(cloud.content).restore(_storage);
    await _remember(cloud.savedAt);
    return true;
  }

  Future<void> _remember(DateTime date) =>
      _storage.set(cloudMarkKey, jsonEncode({'email': _account.email, 'savedAt': date.toUtc().toIso8601String()}));
}

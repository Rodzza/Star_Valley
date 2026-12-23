import 'package:flutter/foundation.dart';

/// Algo não deu certo. A mensagem vai para a tela.
class AccountException implements Exception {
  const AccountException(this.message);

  final String message;
}

/// A pessoa ainda não digitou o código que chegou no e-mail.
class EmailNotConfirmed extends AccountException {
  const EmailNotConfirmed() : super('Falta confirmar seu e-mail.');
}

/// Backup guardado na conta. [savedAt] é a data do servidor.
class CloudBackup {
  const CloudBackup(this.content, this.savedAt);

  final String content;
  final DateTime savedAt;
}

const minPasswordLength = 8;

/// O mesmo limite da tabela `backups`.
const maxCloudBackupBytes = 1024 * 1024;

/// Conta da pessoa e o backup guardado nela. Avisa quando alguém entra ou sai.
/// Os métodos lançam [AccountException] com um texto pronto para mostrar.
abstract class AccountService extends ChangeNotifier {
  /// Nulo quando ninguém entrou.
  String? get email;

  /// Falso enquanto o login com Google não estiver configurado.
  bool get googleReady;

  /// Verdadeiro quando ainda falta confirmar o e-mail com [confirmEmail].
  Future<bool> signUp(String email, String password);
  Future<void> confirmEmail(String email, String code);
  Future<void> resendCode(String email);
  Future<void> signIn(String email, String password);

  /// Falso quando a pessoa desiste na janela do Google.
  Future<bool> signInWithGoogle();
  Future<void> sendPasswordCode(String email);
  Future<void> resetPassword(String email, String code, String newPassword);
  Future<void> signOut();

  /// Apaga a conta e o backup dela no servidor. O que está no celular continua.
  Future<void> deleteAccount();

  /// Nulo quando a conta ainda não tem backup.
  Future<DateTime?> backupDate();
  Future<CloudBackup?> loadBackup();
  Future<DateTime> saveBackup(String content);
}

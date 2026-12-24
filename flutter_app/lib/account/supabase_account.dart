import 'dart:async';
import 'dart:convert';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'account_service.dart';
import 'config.dart';

const _table = 'backups';

/// Conta no Supabase. A sessão fica num arquivo separado dos dados do app, então nunca entra no backup.
class SupabaseAccount extends AccountService {
  SupabaseAccount(this._client, {this._googleClientId = AccountConfig.googleWebClientId}) {
    // Sem rede, a renovação da sessão falha e chega aqui como erro. A pessoa continua conectada.
    _changes = _client.auth.onAuthStateChange.listen((_) => notifyListeners(), onError: (Object _) {});
  }

  /// Só lê o aparelho, sem esperar a rede. Nulo se falhar: o app funciona igual, sem a parte da conta.
  static Future<AccountService?> start() async {
    try {
      final app = await Supabase.initialize(
        url: AccountConfig.url,
        publishableKey: AccountConfig.publishableKey,
        // O app confirma por código, não por link.
        authOptions: const FlutterAuthClientOptions(detectSessionInUri: false),
      );
      return SupabaseAccount(app.client);
    } catch (_) {
      return null;
    }
  }

  final SupabaseClient _client;
  final String _googleClientId;
  late final StreamSubscription<AuthState> _changes;
  Future<void>? _googleStart;

  GoTrueClient get _auth => _client.auth;

  @override
  void dispose() {
    unawaited(_changes.cancel());
    super.dispose();
  }

  @override
  String? get email => _auth.currentUser?.email;

  @override
  bool get googleReady => _googleClientId.isNotEmpty;

  @override
  Future<bool> signUp(String email, String password) => _guard(() async {
    final result = await _auth.signUp(email: email, password: password);
    // Para um e-mail já usado, o servidor responde sem erro, sem enviar nada e sem identidades.
    if (result.session == null && (result.user?.identities?.isEmpty ?? false)) {
      throw const AccountException('Já existe uma conta com esse e-mail. Toque em “Já tenho conta” para entrar.');
    }
    return result.session == null;
  });

  @override
  Future<void> confirmEmail(String email, String code) =>
      _guard(() => _auth.verifyOTP(email: email, token: code, type: OtpType.signup));

  @override
  Future<void> resendCode(String email) => _guard(() => _auth.resend(email: email, type: OtpType.signup));

  @override
  Future<void> signIn(String email, String password) => _guard(() => _auth.signInWithPassword(email: email, password: password));

  @override
  Future<bool> signInWithGoogle() => _guard(() async {
    try {
      await (_googleStart ??= GoogleSignIn.instance.initialize(serverClientId: _googleClientId));
      final token = (await GoogleSignIn.instance.authenticate()).authentication.idToken;
      if (token == null) throw const AccountException('O Google não confirmou sua conta. Tente de novo.');
      await _auth.signInWithIdToken(provider: OAuthProvider.google, idToken: token);
      return true;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return false;
      throw const AccountException('Não deu para entrar com o Google. Tente de novo ou use seu e-mail e senha.');
    }
  }, limit: const Duration(minutes: 5)); // inclui o tempo de escolher a conta na janela do Google

  @override
  Future<void> sendPasswordCode(String email) => _guard(() => _auth.resetPasswordForEmail(email));

  @override
  Future<void> resetPassword(String email, String code, String newPassword) => _guard(() async {
    await _auth.verifyOTP(email: email, token: code, type: OtpType.recovery);
    try {
      await _auth.updateUser(UserAttributes(password: newPassword));
    } on AuthException catch (e) {
      if (e.code == 'same_password') return; // já era essa: a pessoa entrou do mesmo jeito
      // O código só vale uma vez. Sai, para a pessoa não achar que a senha mudou.
      await _signOutHere();
      if (e.code == 'weak_password') rethrow;
      throw const AccountException('Não deu para trocar a senha. Peça um novo código e tente de novo.');
    }
  });

  @override
  Future<void> signOut() => _guard(_auth.signOut);

  @override
  Future<void> deleteAccount() => _guard(() async {
    await _client.rpc<void>('delete_my_account');
    await _signOutHere();
  });

  /// A conta já não existe no servidor, então ele pode recusar o pedido de saída.
  Future<void> _signOutHere() async {
    try {
      await _auth.signOut();
    } on AuthException {
      // a sessão deste aparelho é apagada mesmo assim
    }
  }

  @override
  Future<DateTime?> backupDate() => _guard(() async => _date(await _client.from(_table).select('updated_at').maybeSingle()));

  @override
  Future<CloudBackup?> loadBackup() => _guard(() async {
    final row = await _client.from(_table).select('content, updated_at').maybeSingle();
    final date = _date(row);
    return date == null ? null : CloudBackup(row!['content'] as String, date);
  });

  @override
  Future<DateTime> saveBackup(String content) => _guard(() async {
    if (utf8.encode(content).length > maxCloudBackupBytes) {
      throw const AccountException('Seu backup passou do limite de 1 MB da conta. Use o backup em arquivo.');
    }
    final row = await _client.from(_table).upsert({'user_id': _auth.currentUser!.id, 'content': content}).select('updated_at').single();
    return _date(row)!;
  });

  static DateTime? _date(Map<String, dynamic>? row) => row == null ? null : DateTime.parse(row['updated_at'] as String);

  /// Troca os erros do servidor por mensagens que a pessoa entende.
  Future<T> _guard<T>(Future<T> Function() action, {Duration limit = const Duration(seconds: 30)}) async {
    try {
      return await action().timeout(limit);
    } on AccountException {
      rethrow;
    } on AuthRetryableFetchException {
      throw _offline;
    } on AuthException catch (e) {
      throw _translate(e);
    } catch (_) {
      throw _offline;
    }
  }

  static const _offline = AccountException('Não consegui falar com o servidor. Confira a internet e tente de novo.');

  static AccountException _translate(AuthException e) => switch (e.code) {
    'invalid_credentials' => const AccountException('E-mail ou senha incorretos.'),
    'email_not_confirmed' => const EmailNotConfirmed(),
    'user_already_exists' || 'email_exists' => const AccountException('Já existe uma conta com esse e-mail.'),
    'weak_password' => const AccountException('Essa senha é fácil de adivinhar. Escolha outra, mais longa.'),
    'otp_expired' => const AccountException('Código errado ou vencido. Confira ou peça outro.'),
    'email_address_invalid' || 'validation_failed' => const AccountException('Confira o e-mail digitado.'),
    'over_email_send_rate_limit' || 'over_request_rate_limit' => const AccountException('Muitas tentativas seguidas. Espere um pouco e tente de novo.'),
    'email_address_not_authorized' => const AccountException('O envio de e-mails do app ainda não está liberado para esse endereço.'),
    'session_not_found' || 'session_expired' || 'refresh_token_not_found' || 'user_not_found' => const AccountException('Sua sessão acabou. Entre de novo.'),
    _ => const AccountException('Não deu certo agora. Tente de novo daqui a pouco.'),
  };
}

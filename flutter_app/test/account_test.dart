import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stardew_notes/account/account_service.dart';
import 'package:stardew_notes/account/cloud_backup.dart';
import 'package:stardew_notes/account/supabase_account.dart';
import 'package:stardew_notes/app.dart';
import 'package:stardew_notes/backup/backup.dart';
import 'package:stardew_notes/state/app_state.dart';
import 'package:stardew_notes/state/storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'helpers.dart';

/// Servidor de mentira, com uma conta só.
class FakeAccount extends AccountService {
  FakeAccount({this.current, this.cloud, this.googleReady = false});

  String? current;
  CloudBackup? cloud;
  bool offline = false;
  bool confirmed = false;
  String password = 'senha-antiga';
  int _clock = 0;

  @override
  final bool googleReady;
  @override
  String? get email => current;

  void _enter(String? email) {
    current = email;
    notifyListeners();
  }

  void _net() {
    if (offline) throw const AccountException('Sem internet.');
  }

  @override
  Future<bool> signUp(String email, String password) async {
    _net();
    this.password = password;
    return true;
  }

  @override
  Future<void> confirmEmail(String email, String code) async {
    if (code != '123456') throw const AccountException('Código errado ou vencido.');
    confirmed = true;
    _enter(email);
  }

  @override
  Future<void> resendCode(String email) async {}
  @override
  Future<void> signIn(String email, String password) async {
    if (password != this.password) throw const AccountException('E-mail ou senha incorretos.');
    if (!confirmed) throw const EmailNotConfirmed();
    _enter(email);
  }

  @override
  Future<bool> signInWithGoogle() async {
    _enter('google@exemplo.com');
    return true;
  }

  @override
  Future<void> sendPasswordCode(String email) async {}
  @override
  Future<void> resetPassword(String email, String code, String newPassword) async {
    password = newPassword;
    confirmed = true;
    _enter(email);
  }

  @override
  Future<void> signOut() async => _enter(null);
  @override
  Future<void> deleteAccount() async {
    cloud = null;
    _enter(null);
  }

  @override
  Future<DateTime?> backupDate() async {
    _net();
    return cloud?.savedAt;
  }

  @override
  Future<CloudBackup?> loadBackup() async => cloud;
  @override
  Future<DateTime> saveBackup(String content) async {
    final date = DateTime.utc(2026, 12, 23, 12, _clock++);
    cloud = CloudBackup(content, date);
    return date;
  }
}

Future<(AppState, MemoryStorage)> open(WidgetTester tester, FakeAccount? account, {double textScale = 1}) async {
  tester.view.physicalSize = const Size(384, 832);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final storage = MemoryStorage(introDone);
  final state = AppState(storage, testData, account: account);
  await state.load();
  await tester.pumpWidget(StardewNotesApp(state: state));
  await tester.pumpAndSettle();
  await tapText(tester, 'Perfil');
  await tapText(tester, 'Minha conta');
  return (state, storage);
}

Future<void> type(WidgetTester tester, List<String> values) async {
  for (final (i, v) in values.indexed) {
    await tester.enterText(find.byType(TextField).at(i), v);
  }
}

String backupOf(String farm) => Backup(DateTime.utc(2026), {
  'onboarding-v1': '{"done":true,"farmName":"$farm","interests":[]}',
}).encode();

final cloudDate = DateTime.utc(2026, 12, 20, 15);

void main() {
  group('telas', () {
    testWidgets('cria a conta, confirma o código, guarda o backup e sai', (tester) async {
      final account = FakeAccount();
      final (_, storage) = await open(tester, account);
      expect(find.text('Continuar com o Google'), findsNothing, reason: 'só aparece depois de configurado');
      await type(tester, ['ana@', 'curta']);
      await tapText(tester, 'Criar conta');
      expect(find.text('Confira o e-mail digitado.'), findsOneWidget);
      await type(tester, ['ana@exemplo.com', 'curta']);
      await tapText(tester, 'Criar conta');
      expect(find.textContaining('pelo menos 8 caracteres.'), findsOneWidget);
      await type(tester, [' ana@exemplo.com ', 'senha-boa-1']);
      await tapText(tester, 'Criar conta');
      expect(find.text('Confirme seu e-mail'), findsOneWidget);
      await type(tester, ['000000']);
      await tapText(tester, 'Confirmar');
      expect(find.textContaining('Código errado'), findsOneWidget);
      await type(tester, ['123456']);
      await tapText(tester, 'Confirmar');
      expect(account.current, 'ana@exemplo.com');
      expect(find.text('Sua conta ainda não tem backup.'), findsOneWidget);
      await tapText(tester, 'Guardar backup agora');
      expect(find.text('Backup guardado na sua conta.'), findsOneWidget);
      expect(Backup.parse(account.cloud!.content).data, introDone);
      await tapText(tester, 'Guardar backup agora');
      expect(find.text('Trocar o backup da conta?'), findsNothing, reason: 'o backup da conta já é deste celular');
      await tapText(tester, 'Sair da conta');
      expect(account.current, isNull);
      expect(storage.values, contains('onboarding-v1'), reason: 'sair não apaga o que está no celular');
    });

    testWidgets('celular novo: avisa que há backup, não troca sem perguntar e restaura', (tester) async {
      final account = FakeAccount(current: 'ana@exemplo.com', cloud: CloudBackup(backupOf('Lua'), cloudDate));
      final (state, _) = await open(tester, account);
      expect(find.textContaining('não foi feito neste celular'), findsOneWidget);
      await tapText(tester, 'Guardar backup agora');
      expect(find.text('Trocar o backup da conta?'), findsOneWidget);
      expect(account.cloud!.savedAt, cloudDate);
      await tapText(tester, 'Cancelar');
      await tapText(tester, 'Restaurar neste celular');
      await tapText(tester, 'Restaurar');
      expect(find.textContaining('Backup restaurado'), findsOneWidget);
      expect(state.farmName, 'Lua');
      await tapText(tester, 'Guardar backup agora');
      expect(find.text('Backup guardado na sua conta.'), findsOneWidget);
    });

    testWidgets('esqueci a senha e entrar com a nova', (tester) async {
      final account = FakeAccount();
      await open(tester, account);
      await tapText(tester, 'Já tenho conta');
      await type(tester, ['ana@exemplo.com', 'errada']);
      await tapText(tester, 'Entrar');
      expect(find.text('E-mail ou senha incorretos.'), findsOneWidget);
      await tapText(tester, 'Esqueci a senha');
      await tapText(tester, 'Enviar código');
      await type(tester, ['123456', 'senha-nova-1']);
      await tapText(tester, 'Trocar a senha e entrar');
      expect(account.current, 'ana@exemplo.com');
      expect(account.password, 'senha-nova-1');
    });

    testWidgets('entrar sem ter confirmado o e-mail leva ao código', (tester) async {
      final account = FakeAccount();
      await open(tester, account);
      await tapText(tester, 'Já tenho conta');
      await type(tester, ['ana@exemplo.com', 'senha-antiga']);
      await tapText(tester, 'Entrar');
      expect(find.text('Confirme seu e-mail'), findsOneWidget);
      expect(find.textContaining('Falta confirmar'), findsOneWidget);
    });

    testWidgets('apagar a conta pede confirmação', (tester) async {
      final account = FakeAccount(current: 'ana@exemplo.com', cloud: CloudBackup(backupOf('Lua'), cloudDate));
      await open(tester, account);
      await tapText(tester, 'Apagar minha conta');
      expect(account.current, isNotNull);
      await tapText(tester, 'Apagar para sempre');
      expect(account.current, isNull);
      expect(account.cloud, isNull);
      expect(find.text('Já tenho conta'), findsOneWidget);
    });

    testWidgets('sem internet: diz o que houve, não oferece guardar e deixa tentar de novo', (tester) async {
      final account = FakeAccount(current: 'ana@exemplo.com')..offline = true;
      await open(tester, account);
      expect(find.text('Sem internet.'), findsOneWidget);
      expect(find.text('Guardar backup agora'), findsNothing);
      account.offline = false;
      await tapText(tester, 'Tentar de novo');
      expect(find.text('Guardar backup agora'), findsOneWidget);
    });

    testWidgets('Google configurado entra com um toque', (tester) async {
      final account = FakeAccount(googleReady: true);
      await open(tester, account);
      await tapText(tester, 'Continuar com o Google');
      expect(find.textContaining('google@exemplo.com', findRichText: true), findsOneWidget);
    });

    testWidgets('sem o serviço de conta o app abre e avisa', (tester) async {
      await open(tester, null);
      expect(find.text('A conta não abriu'), findsOneWidget);
    });

    for (final scale in [1.5, 2.0]) {
      testWidgets('nada corta com a fonte em ${scale}x', (tester) async {
        final account = FakeAccount(googleReady: true, cloud: CloudBackup(backupOf('Lua'), cloudDate));
        await open(tester, account, textScale: scale);
        await tapText(tester, 'Continuar com o Google');
        await tapText(tester, 'Apagar minha conta');
        expect(tester.takeException(), isNull);
      });
    }
  });

  test('a marca deste celular não vai para o backup nem volta dele', () async {
    final account = FakeAccount(current: 'ana@exemplo.com');
    final storage = MemoryStorage({'notas-v1': '[]'});
    final cloud = CloudBackups(account, storage);
    final date = await cloud.save(DateTime.utc(2026));
    expect(await cloud.isFromHere(date), isTrue);
    expect(Backup.parse(account.cloud!.content).data.keys, ['notas-v1']);
    account.current = 'outra@exemplo.com';
    expect(await cloud.isFromHere(date), isFalse);
    await Backup(null, {cloudMarkKey: 'x'}).restore(storage);
    expect(storage.values[cloudMarkKey], isNot('x'));
  });

  test('a sessão da conta fica fora da cópia automática do Android', () {
    const app = 'android/app/src/main';
    final manifest = File('$app/AndroidManifest.xml').readAsStringSync();
    for (final (attribute, file) in [('dataExtractionRules', 'data_extraction_rules'), ('fullBackupContent', 'backup_rules')]) {
      expect(manifest, contains('android:$attribute="@xml/$file"'));
      expect(File('$app/res/xml/$file.xml').readAsStringSync(), contains('<exclude domain="sharedpref" path="FlutterSharedPreferences.xml"/>'));
    }
  });

  group('servidor', () {
    final user = {
      'id': '11111111-1111-1111-1111-111111111111', 'aud': 'authenticated', 'email': 'ana@exemplo.com',
      'created_at': '2026-12-23T00:00:00Z', 'app_metadata': <String, Object?>{}, 'user_metadata': <String, Object?>{},
    };
    String part(Object o) => base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
    final token = '${part({'alg': 'HS256', 'typ': 'JWT'})}.${part({'sub': user['id'], 'exp': 4102444800})}.${part('x')}';
    final session = {'access_token': token, 'refresh_token': 'r', 'token_type': 'bearer', 'expires_in': 3600, 'user': user};

    (SupabaseAccount, List<http.Request>) connect(http.Response Function(http.Request) answer) {
      final seen = <http.Request>[];
      final client = SupabaseClient(
        'https://exemplo.supabase.co', 'sb_publishable_x',
        authOptions: const AuthClientOptions(autoRefreshToken: false, authFlowType: AuthFlowType.implicit),
        httpClient: MockClient((r) async {
          seen.add(r);
          return answer(r);
        }),
      );
      final account = SupabaseAccount(client);
      addTearDown(() async {
        account.dispose();
        await client.dispose();
      });
      return (account, seen);
    }

    http.Response json(Object? body, [int status = 200, http.Request? request]) =>
        http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json; charset=utf-8'}, request: request);

    Matcher says(String text) => throwsA(isA<AccountException>().having((e) => e.message, 'message', contains(text)));

    test('entra, guarda só na própria linha e apaga a conta', () async {
      final (account, seen) = connect((r) => switch (r.url.path) {
        '/auth/v1/token' => json(session),
        '/rest/v1/backups' => json({'updated_at': '2026-12-23T12:00:00+00:00'}, 201, r),
        '/rest/v1/rpc/delete_my_account' => http.Response('', 204, request: r),
        '/auth/v1/logout' => json({'code': 403, 'error_code': 'user_not_found', 'msg': 'x'}, 403),
        _ => throw StateError('${r.url}'),
      });
      await account.signIn('ana@exemplo.com', 'senha');
      expect(account.email, 'ana@exemplo.com');
      expect(await account.saveBackup('{}'), DateTime.utc(2026, 12, 23, 12));
      expect(jsonDecode(seen.last.body), {'user_id': user['id'], 'content': '{}'});
      expect(seen.last.headers['Authorization'], 'Bearer $token');
      await account.deleteAccount();
      expect(account.email, isNull);
    });

    test('e-mail já usado, senha errada e e-mail sem confirmar viram mensagens claras', () async {
      final (account, _) = connect((r) => switch (r.url.path) {
        '/auth/v1/signup' => json({...user, 'identities': <Object>[]}),
        _ => json({'code': 400, 'error_code': 'invalid_credentials', 'msg': 'x'}, 400),
      });
      await expectLater(account.signUp('ana@exemplo.com', 'senha-boa-1'), says('Já existe uma conta'));
      await expectLater(account.signIn('ana@exemplo.com', 'x'), says('E-mail ou senha incorretos'));
      final (other, _) = connect((r) => json({'code': 400, 'error_code': 'email_not_confirmed', 'msg': 'x'}, 400));
      await expectLater(other.signIn('ana@exemplo.com', 'x'), throwsA(isA<EmailNotConfirmed>()));
    });

    test('servidor fora do ar e backup grande demais', () async {
      final (account, seen) = connect((r) => throw http.ClientException('sem rede'));
      await expectLater(account.signIn('a@b.co', 'x'), says('Confira a internet'));
      await expectLater(account.backupDate(), says('Confira a internet'));
      seen.clear();
      await expectLater(account.saveBackup('é' * maxCloudBackupBytes), says('1 MB'));
      expect(seen, isEmpty);
    });

    test('trocar a senha usa o código e mantém a pessoa conectada', () async {
      final (account, seen) = connect((r) => r.url.path == '/auth/v1/verify' ? json(session) : json(user));
      await account.resetPassword('ana@exemplo.com', '123456', 'senha-nova-1');
      expect(jsonDecode(seen.first.body), allOf(containsPair('type', 'recovery'), containsPair('token', '123456')));
      expect(jsonDecode(seen.last.body), containsPair('password', 'senha-nova-1'));
      expect(account.email, 'ana@exemplo.com');
    });
  });
}

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../account/account_service.dart';
import '../account/cloud_backup.dart';
import '../backup/backup.dart';
import '../state/app_state.dart';

import '../theme/styles.dart';
import '../ui/components.dart';
import '../ui/dates.dart';
import '../ui/step_list.dart';

/// Conta opcional: guarda o backup online para continuar em outro celular.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final account = AppScope.of(context).account;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text('Minha conta', style: AppText.h1)),
        const SizedBox(height: 10),
        if (account == null)
          const Notice(
            title: 'A conta não abriu',
            text: 'Feche o app e abra de novo. O resto do Stardew Notes funciona normalmente, e você pode usar o backup em arquivo.',
          )
        else
          ListenableBuilder(
            listenable: account,
            builder: (_, _) => switch (account.email) {
              final email? => _SignedIn(account, email, key: ValueKey(email)),
              null => _SignedOut(account),
            },
          ),
      ],
    );
  }
}

/// Roda uma ação por vez e mostra o que aconteceu.
mixin _Busy<T extends StatefulWidget> on State<T> {
  final _resultKey = GlobalKey();
  bool busy = false;
  String? message;

  Future<void> run(Future<String?> Function() action) async {
    if (busy) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      busy = true;
      message = null;
    });
    String? result;
    try {
      result = await action();
    } on AccountException catch (e) {
      result = e.message;
    } on InvalidBackup catch (e) {
      result = e.message;
    } catch (_) {
      result = 'Não deu certo agora. Tente de novo.';
    }
    if (!mounted) return;
    setState(() {
      busy = false;
      message = result;
    });
    if (result != null) revealAfterBuild(_resultKey);
  }

  Widget get result => message == null ? const SizedBox.shrink() : ResultMessage(message!, key: _resultKey);
}

enum _Step { signIn, signUp, confirm, forgot, reset }

class _SignedOut extends StatefulWidget {
  const _SignedOut(this.account);

  final AccountService account;

  @override
  State<_SignedOut> createState() => _SignedOutState();
}

class _SignedOutState extends State<_SignedOut> with _Busy {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  _Step _step = _Step.signUp;
  bool _showPassword = false;

  AccountService get _account => widget.account;
  String get _address => _email.text.trim();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  void _show(_Step step) => setState(() {
    _step = step;
    message = null;
    _code.clear();
    if (step == _Step.reset) _password.clear();
  });

  /// Confere o que dá para conferir sem o servidor. Nulo = tudo certo.
  String? _problem() {
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(_address)) return 'Confira o e-mail digitado.';
    if ((_step == _Step.confirm || _step == _Step.reset) && _code.text.trim().isEmpty) return 'Digite o código que chegou no seu e-mail.';
    if (_step == _Step.signIn && _password.text.isEmpty) return 'Digite sua senha.';
    if ((_step == _Step.signUp || _step == _Step.reset) && _password.text.length < minPasswordLength) {
      return 'A senha precisa ter pelo menos $minPasswordLength caracteres.';
    }
    return null;
  }

  Future<void> _submit() => run(() async {
    final problem = _problem();
    if (problem != null) return problem;
    final code = _code.text.trim();
    switch (_step) {
      case _Step.signUp:
        if (await _account.signUp(_address, _password.text) && mounted) _show(_Step.confirm);
      case _Step.signIn:
        try {
          await _account.signIn(_address, _password.text);
        } on EmailNotConfirmed {
          if (mounted) _show(_Step.confirm);
          return 'Falta confirmar seu e-mail. Digite o código que enviamos ou peça outro.';
        }
      case _Step.confirm:
        await _account.confirmEmail(_address, code);
      case _Step.forgot:
        await _account.sendPasswordCode(_address);
        if (mounted) _show(_Step.reset);
      case _Step.reset:
        await _account.resetPassword(_address, code, _password.text);
    }
    TextInput.finishAutofillContext();
    return null;
  });

  Future<void> _resend() => run(() async {
    if (_step == _Step.reset) {
      await _account.sendPasswordCode(_address);
    } else {
      await _account.resendCode(_address);
    }
    return 'Enviamos outro código. Se não chegar, olhe também o spam.';
  });

  @override
  Widget build(BuildContext context) {
    final (title, text, action) = switch (_step) {
      _Step.signUp => (
        'Criar conta',
        'A conta é grátis e opcional. Ela guarda seu backup online, para você entrar em outro celular e continuar de onde parou.',
        'Criar conta',
      ),
      _Step.signIn => ('Entrar', 'Use o e-mail e a senha da sua conta.', 'Entrar'),
      _Step.confirm => ('Confirme seu e-mail', 'Enviamos um código para **$_address**. Se não chegar, olhe também o spam.', 'Confirmar'),
      _Step.forgot => ('Esqueci a senha', 'Digite seu e-mail e enviaremos um código para você criar outra senha.', 'Enviar código'),
      _Step.reset => (
        'Criar outra senha',
        'Se houver uma conta com **$_address**, o código chega em instantes. Olhe também o spam.',
        'Trocar a senha e entrar',
      ),
    };
    final needsCode = _step == _Step.confirm || _step == _Step.reset;
    final needsPassword = _step == _Step.signUp || _step == _Step.signIn || _step == _Step.reset;
    final start = _step == _Step.signUp || _step == _Step.signIn;
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text(title, style: AppText.h2)),
          const SizedBox(height: 4),
          RichBody(text),
          if (!needsCode)
            _Field(
              label: 'E-mail',
              controller: _email,
              enabled: !busy,
              keyboard: TextInputType.emailAddress,
              autofill: const [AutofillHints.email],
              onSubmit: needsPassword ? null : _submit,
            ),
          if (needsCode)
            _Field(
              label: 'Código do e-mail',
              controller: _code,
              enabled: !busy,
              keyboard: TextInputType.number,
              formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
              autofill: const [AutofillHints.oneTimeCode],
              onSubmit: needsPassword ? null : _submit,
            ),
          if (needsPassword) ...[
            _Field(
              label: switch (_step) {
                _Step.signIn => 'Senha',
                _Step.reset => 'Nova senha (pelo menos $minPasswordLength caracteres)',
                _ => 'Senha (pelo menos $minPasswordLength caracteres)',
              },
              controller: _password,
              enabled: !busy,
              hidden: !_showPassword,
              autofill: [_step == _Step.signIn ? AutofillHints.password : AutofillHints.newPassword],
              onSubmit: _submit,
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextLink(_showPassword ? 'Esconder a senha' : 'Mostrar a senha', onTap: () => setState(() => _showPassword = !_showPassword)),
            ),
          ],
          const SizedBox(height: 14),
          AppButton(busy ? 'Aguarde…' : action, onTap: busy ? null : _submit),
          result,
          if (start && _account.googleReady) ...[
            const SizedBox(height: 10),
            AppButton('Continuar com o Google', kind: AppButtonKind.secondary, onTap: busy ? null : _google),
          ],
          const SizedBox(height: 6),
          ..._links(),
          if (_step == _Step.signUp)
            Text('Guardamos só o seu e-mail e o seu backup. Você pode apagar a conta quando quiser, nesta mesma tela.', style: AppText.small),
        ],
      ),
    );
  }

  Future<void> _google() => run(() async {
    await _account.signInWithGoogle();
    return null;
  });

  List<Widget> _links() {
    Widget link(String label, VoidCallback onTap) => Align(alignment: Alignment.centerLeft, child: TextLink(label, onTap: busy ? () {} : onTap));
    return switch (_step) {
      _Step.signUp => [link('Já tenho conta', () => _show(_Step.signIn))],
      _Step.signIn => [
        link('Esqueci a senha', () => _show(_Step.forgot)),
        link('Criar uma conta', () => _show(_Step.signUp)),
      ],
      _Step.confirm => [
        link('Enviar outro código', _resend),
        link('Já confirmei, quero entrar', () => _show(_Step.signIn)),
        link('Usar outro e-mail', () => _show(_Step.signUp)),
      ],
      _Step.forgot => [link('Voltar para entrar', () => _show(_Step.signIn))],
      _Step.reset => [
        link('Enviar outro código', _resend),
        link('Voltar para entrar', () => _show(_Step.signIn)),
      ],
    };
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.controller,
    required this.enabled,
    required this.autofill,
    this.keyboard,
    this.formatters,
    this.hidden = false,
    this.onSubmit,
  });

  final String label;
  final TextEditingController controller;
  final bool enabled;
  final List<String> autofill;
  final TextInputType? keyboard;
  final List<TextInputFormatter>? formatters;
  final bool hidden;

  /// Nulo quando ainda há outro campo depois deste.
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(child: Text(label, style: AppText.bold)),
        const SizedBox(height: 4),
        Semantics(
          label: label,
          child: TextField(
            controller: controller,
            enabled: enabled,
            obscureText: hidden,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: keyboard,
            inputFormatters: formatters,
            autofillHints: autofill,
            textInputAction: onSubmit == null ? TextInputAction.next : TextInputAction.done,
            onSubmitted: onSubmit == null ? null : (_) => onSubmit!(),
            style: AppText.bold,
            decoration: paperInput(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14)),
          ),
        ),
      ],
    ),
  );
}

enum _Ask { replace, restore, delete }

class _SignedIn extends StatefulWidget {
  const _SignedIn(this.account, this.email, {super.key});

  final AccountService account;
  final String email;

  @override
  State<_SignedIn> createState() => _SignedInState();
}

class _SignedInState extends State<_SignedIn> with _Busy {
  final _askKey = GlobalKey();
  DateTime? _date;
  bool _fromHere = true;

  /// Falso enquanto não se sabe se a conta tem backup.
  bool _checked = false;
  _Ask? _ask;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) run(_check);
    });
  }

  CloudBackups get _cloud => CloudBackups(widget.account, AppScope.of(context).storage);

  Future<String?> _check() async {
    final cloud = _cloud;
    _checked = false;
    final date = await widget.account.backupDate();
    _fromHere = date == null || await cloud.isFromHere(date);
    _date = date;
    _checked = true;
    return null;
  }

  void _askFor(_Ask ask) {
    setState(() {
      _ask = ask;
      message = null;
    });
    revealAfterBuild(_askKey);
  }

  /// Olha a conta de novo antes de gravar: outro celular pode ter guardado um backup nesse meio-tempo.
  Future<void> _save() async {
    await run(() async {
      await _check();
      if (!_fromHere) {
        _ask = _Ask.replace;
        return null;
      }
      return _write();
    });
    if (mounted && _ask != null) revealAfterBuild(_askKey);
  }

  Future<String?> _write() async {
    _date = await _cloud.save(DateTime.now());
    _fromHere = true;
    return 'Backup guardado na sua conta.';
  }

  Future<String?> _restore() async {
    final state = AppScope.of(context);
    if (!await _cloud.restore()) return 'Sua conta ainda não tem backup.';
    await state.load();
    _fromHere = true;
    return 'Backup restaurado. Seus dados já estão no app.';
  }

  Future<void> _confirm(_Ask ask) {
    setState(() => _ask = null);
    return run(switch (ask) {
      _Ask.replace => _write,
      _Ask.restore => _restore,
      _Ask.delete => () async {
        await widget.account.deleteAccount();
        return null;
      },
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      RichBody('Você entrou como **${widget.email}**.'),
      const SizedBox(height: 14),
      Semantics(header: true, child: Text('Backup online', style: AppText.h2)),
      const SizedBox(height: 4),
      Text(_status, style: AppText.body),
      const SizedBox(height: 12),
      if (_checked) ...[
        AppButton(busy ? 'Aguarde…' : 'Guardar backup agora', onTap: busy ? null : _save),
        if (_date != null) ...[
          const SizedBox(height: 10),
          AppButton('Restaurar neste celular', kind: AppButtonKind.secondary, onTap: busy ? null : () => _askFor(_Ask.restore)),
        ],
      ] else
        AppButton(busy ? 'Aguarde…' : 'Tentar de novo', kind: AppButtonKind.secondary, onTap: busy ? null : () => run(_check)),
      if (_ask case final ask?) _confirmation(ask),
      result,
      const SizedBox(height: 10),
      Text(
        'Vai tudo, menos os retratos dos moradores e o save do jogo. O backup não se atualiza sozinho: guarde de novo de vez em quando.',
        style: AppText.muted,
      ),
      const SizedBox(height: 18),
      AppButton('Sair da conta', kind: AppButtonKind.secondary, onTap: busy ? null : () => run(() async {
        await widget.account.signOut();
        return null;
      })),
      Align(
        alignment: Alignment.centerLeft,
        child: TextLink('Apagar minha conta', onTap: () => busy ? null : _askFor(_Ask.delete)),
      ),
    ],
  );

  String get _status {
    if (!_checked) return busy ? 'Procurando seu backup…' : 'Ainda não consegui ver o backup da sua conta.';
    final date = _date;
    if (date == null) return 'Sua conta ainda não tem backup.';
    final when = 'Último backup: ${formatDateTime(date)}.';
    return _fromHere ? when : '$when Ele não foi feito neste celular. Para continuar de onde parou, toque em “Restaurar neste celular”.';
  }

  Widget _confirmation(_Ask ask) {
    final date = formatDateTime(_date);
    final (title, text, action) = switch (ask) {
      _Ask.replace => (
        'Trocar o backup da conta?',
        'O que está na conta, de $date, não veio deste celular. Ele será trocado pelos dados daqui e não dá para desfazer.',
        'Trocar pelo deste celular',
      ),
      _Ask.restore => ('Restaurar este backup?', 'Guardado em $date. Os dados dele vão substituir os que estão neste celular.', 'Restaurar'),
      _Ask.delete => (
        'Apagar sua conta?',
        'A conta e o backup online serão apagados para sempre. O que está neste celular continua aqui.',
        'Apagar para sempre',
      ),
    };
    return Column(
      key: _askKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(liveRegion: true, child: Notice(title: title, text: text)),
        AppButton(action, kind: ask == _Ask.restore ? AppButtonKind.primary : AppButtonKind.danger, onTap: busy ? null : () => _confirm(ask)),
        const SizedBox(height: 10),
        AppButton('Cancelar', kind: AppButtonKind.secondary, onTap: () => setState(() => _ask = null)),
      ],
    );
  }
}

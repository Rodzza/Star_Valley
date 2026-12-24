import 'dart:convert';

import 'package:flutter/widgets.dart';

import '../backup/backup.dart';
import '../state/app_state.dart';
import '../theme/palette.dart';
import '../theme/styles.dart';
import '../ui/components.dart';
import '../ui/dates.dart';
import '../ui/pressable.dart';
import '../ui/step_list.dart';

const _saveSteps = [
  TutorialStep('Toque em “Criar arquivo de backup”, logo abaixo.'),
  TutorialStep(
    'Escolha onde guardar.',
    text: 'O Google Drive é o mais seguro: o arquivo continua lá se você perder ou trocar o celular.',
    hint: 'Não apareceu o Drive? Toque no menu ☰, no canto da janela.',
  ),
  TutorialStep('Toque em “Salvar”.', text: 'Pronto! Repita de vez em quando, porque o arquivo não se atualiza sozinho.'),
];

const _restoreSteps = [
  TutorialStep('No celular novo, instale o Stardew Notes e abra esta tela.', text: 'Ela fica em Perfil › Backup e restauração.'),
  TutorialStep(
    'Toque em “Escolher arquivo de backup”.',
    text: 'Abra o lugar onde você guardou e toque no arquivo que começa com “stardew-notes-backup”.',
  ),
  TutorialStep('Confira a data e toque em “Restaurar”.', text: 'Nada muda antes de você confirmar.'),
];

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key, required this.onAccount});

  final VoidCallback onAccount;

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  final _confirm = GlobalKey();
  final _result = GlobalKey();
  bool _portraits = false;
  bool _busy = false;
  String? _createMessage;
  String? _restoreMessage;
  Backup? _pending;

  /// Roda uma ação por vez e mostra o que aconteceu.
  Future<void> _run(Future<void> Function(AppState state) action, void Function(String) onError, String failure) async {
    final state = AppScope.of(context);
    setState(() {
      _busy = true;
      _createMessage = _restoreMessage = null;
    });
    String? error;
    try {
      await action(state);
    } on InvalidBackup catch (e) {
      error = e.message;
    } catch (_) {
      error = failure;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (error != null) onError(error);
    });
    revealAfterBuild(_pending == null ? _result : _confirm);
  }

  Future<void> _create() => _run((state) async {
    final now = DateTime.now();
    final backup = await Backup.create(state.storage, includePortraits: _portraits, now: now);
    final name = backupFileName(now);
    final saved = await state.files.save(name, utf8.encode(backup.encode()));
    _createMessage = saved ? 'Backup salvo: $name' : 'Backup cancelado. Nenhum arquivo foi salvo.';
  }, (m) => _createMessage = m, 'Não deu para criar o backup. Tente de novo.');

  Future<void> _choose() => _run((state) async {
    _pending = null;
    final file = await state.files.pick();
    if (file == null) return;
    if (file.size > maxBackupBytes) throw const InvalidBackup('O arquivo é grande demais para ser um backup do Stardew Notes.');
    _pending = Backup.parse(utf8.decode(await file.read(), allowMalformed: true));
  }, (m) => _restoreMessage = m, 'Não consegui ler esse arquivo. Tente de novo.');

  Future<void> _restore(Backup backup) => _run((state) async {
    await backup.restore(state.storage);
    await state.load();
    _pending = null;
    _restoreMessage = 'Backup restaurado. Seus dados já estão no app.';
  }, (m) => _restoreMessage = m, 'Não deu para restaurar o backup. Tente de novo.');

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(header: true, child: Text('Backup e restauração', style: AppText.h1)),
      const SizedBox(height: 10),
      Text(
        'O que você guarda no Stardew Notes fica neste celular. Para não perder nada ao trocar de aparelho ou reinstalar o '
        'app, guarde uma cópia na sua conta ou em um arquivo.',
        style: AppText.body,
      ),
      const Notice(
        title: 'O backup não copia a sua fazenda',
        text: 'Ele guarda suas notas, receitas marcadas, favoritos e o progresso mostrado aqui. O save do jogo continua só no jogo.',
      ),
      _heading('Guardar na sua conta'),
      Text('O jeito mais simples: entre com seu e-mail em outro celular e continue de onde parou.', style: AppText.body),
      const SizedBox(height: 10),
      AppButton('Usar minha conta', onTap: widget.onAccount),
      _heading('Criar um arquivo de backup'),
      const StepList(_saveSteps),
      _PortraitOption(value: _portraits, onChanged: _busy ? null : (v) => setState(() => _portraits = v)),
      AppButton('Criar arquivo de backup', onTap: _busy ? null : _create),
      if (_createMessage case final m?) ResultMessage(m, key: _result),
      _heading('Restaurar um arquivo de backup'),
      const StepList(_restoreSteps),
      AppButton('Escolher arquivo de backup', kind: AppButtonKind.secondary, onTap: _busy ? null : _choose),
      if (_pending case final backup?) _confirmation(backup),
      if (_restoreMessage case final m?) ResultMessage(m, key: _result),
    ],
  );

  Widget _confirmation(Backup backup) => Column(
    key: _confirm,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        liveRegion: true,
        child: Notice(
          title: 'Restaurar este backup?',
          text:
              'Criado em ${formatDateTime(backup.exportedAt)}. Os dados dele vão substituir os que estão neste celular.',
        ),
      ),
      AppButton('Restaurar', onTap: _busy ? null : () => _restore(backup)),
      const SizedBox(height: 10),
      AppButton('Cancelar', kind: AppButtonKind.secondary, onTap: _busy ? null : () => setState(() => _pending = null)),
    ],
  );

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 8),
    child: Semantics(header: true, child: Text(text, style: AppText.h2)),
  );
}

class _PortraitOption extends StatelessWidget {
  const _PortraitOption({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onChanged == null ? null : () => onChanged!(!value),
    toggled: value,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(2, 8, 2, 14),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: value ? Palette.accent : Palette.paper,
              border: Border.all(color: value ? Palette.accent : Palette.wood, width: 2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: value ? CustomPaint(size: const Size(14, 11), painter: const _CheckPainter()) : null,
          ),
          const SizedBox(width: 12),
          Expanded(child: Text('Incluir os retratos dos moradores (o arquivo fica maior)', style: AppText.body.copyWith(height: 1.35))),
        ],
      ),
    ),
  );
}

class _CheckPainter extends CustomPainter {
  const _CheckPainter();

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    Path()
      ..moveTo(0, size.height * 0.55)
      ..lineTo(size.width * 0.36, size.height)
      ..lineTo(size.width, 0),
    Paint()
      ..color = Palette.onAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3,
  );

  @override
  bool shouldRepaint(_CheckPainter old) => false;
}

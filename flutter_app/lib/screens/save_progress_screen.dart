import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../save/parse_save.dart';
import '../save/perfection.dart';
import '../save/save_store.dart';
import '../state/app_state.dart';
import '../theme/palette.dart';
import '../theme/styles.dart';
import '../ui/components.dart';
import '../ui/dates.dart';
import '../ui/step_list.dart';

const _maxSaveBytes = 60 * 1024 * 1024;
const _savesFolder = ['Android', 'data', 'com.chucklefish.stardewvalley', 'files', 'Saves'];

const _sleep = TutorialStep(
  'No jogo, durma até o dia seguinte e feche o jogo.',
  text: 'O Stardew Valley salva quando o personagem dorme.',
);
const _choose = TutorialStep(
  'Volte aqui e toque em “Escolher arquivo do save”.',
  text: 'Abra Documentos, entre na pasta que você copiou e toque no arquivo que tem o mesmo nome da pasta.',
  hint: 'Não escolha o SaveGameInfo nem os que terminam em “_old”.',
);

/// Os dois jeitos de tirar o save da pasta do jogo, que o Android protege.
enum SaveRoute {
  phone('Só pelo celular', [
    _sleep,
    TutorialStep(
      'Abra o app Meus Arquivos e entre nestas pastas, em Armazenamento interno:',
      path: _savesFolder,
      hint: 'Apareceu um aviso, ou a pasta está vazia? Seu Android bloqueia essa pasta. Toque em “Com um computador”, acima.',
    ),
    TutorialStep(
      'Copie a pasta da sua fazenda para Documentos.',
      text: 'O nome dela termina com vários números, como Girassol_123456789. Toque e segure nela, toque em Copiar, abra Documentos e toque em Copiar aqui.',
    ),
    _choose,
  ]),
  computer('Com um computador', [
    _sleep,
    TutorialStep(
      'Ligue o celular ao computador com o cabo USB.',
      text: 'No celular, abra a notificação do USB e escolha “Transferindo arquivos”.',
    ),
    TutorialStep('No computador, abra o celular, depois Armazenamento interno, e entre nestas pastas:', path: _savesFolder),
    TutorialStep(
      'Copie a pasta da sua fazenda para o computador e, de lá, para a pasta Documentos do celular.',
      text: 'O nome dela termina com vários números, como Girassol_123456789. Copie, não mova, para o jogo continuar com o save.',
    ),
    _choose,
  ]);

  const SaveRoute(this.label, this.steps);

  final String label;
  final List<TutorialStep> steps;
}

/// Roda fora da tela, porque um save tem vários MB.
ParsedSave _parseBytes(Uint8List bytes) => parseSave(utf8.decode(bytes, allowMalformed: true));

String _decimal(double n) => n.toStringAsFixed(1).replaceAll('.', ',');

class SaveProgressScreen extends StatefulWidget {
  const SaveProgressScreen({super.key});

  @override
  State<SaveProgressScreen> createState() => _SaveProgressScreenState();
}

class _SaveProgressScreenState extends State<SaveProgressScreen> {
  final _summary = GlobalKey();
  final _error = GlobalKey();
  SaveRoute _route = SaveRoute.phone;
  PerfectionLists? _lists;
  StoredSave? _stored;
  bool _busy = false;
  String? _message;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_lists == null) _load();
  }

  Future<void> _load() async {
    final storage = AppScope.of(context).storage;
    final lists = await PerfectionLists.load();
    final stored = await StoredSave.load(storage);
    if (mounted) {
      setState(() {
        _lists = lists;
        _stored = stored;
      });
    }
  }

  Future<void> _import() async {
    final state = AppScope.of(context);
    setState(() {
      _busy = true;
      _message = null;
    });
    StoredSave? imported;
    String? message;
    try {
      final file = await state.files.pick();
      if (file != null) {
        if (file.size > _maxSaveBytes) throw const NotASave('Este arquivo é grande demais para ser um save do Stardew Valley.');
        final save = await compute(_parseBytes, await file.read());
        imported = StoredSave(importedAt: DateTime.now(), fileName: file.name, save: save);
        await imported.store(state.storage);
        await state.load();
      }
    } on NotASave catch (e) {
      message = e.message;
    } catch (_) {
      message = 'Não consegui ler esse arquivo. Tente de novo.';
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _message = message;
      _stored = imported ?? _stored;
    });
    if (imported != null) revealAfterBuild(_summary);
    if (message != null) revealAfterBuild(_error);
  }

  @override
  Widget build(BuildContext context) {
    final lists = _lists;
    final stored = _stored;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text('Perfeição pelo save', style: AppText.h1)),
        const SizedBox(height: 10),
        if (lists == null)
          Text('Carregando…', style: AppText.muted)
        else ...[
          if (stored != null) _Result(stored, computePerfection(stored.save, lists), summaryKey: _summary),
          ..._tutorial(update: stored != null),
        ],
      ],
    );
  }

  List<Widget> _tutorial({required bool update}) => [
    if (!update)
      Text(
        'Mostre ao app o arquivo da sua fazenda e veja quanto falta para os 100%. O app só lê uma cópia: o seu jogo não muda.',
        style: AppText.body,
      ),
    _Heading(update ? 'Atualizar o progresso' : 'Como importar'),
    Text(
      update
          ? 'O app não atualiza sozinho. Quando quiser ver o progresso novo, copie o save e importe de novo.'
          : 'O Android não deixa um app abrir a pasta de outro. Por isso você copia o save uma vez e escolhe a cópia aqui.',
      style: AppText.body,
    ),
    const SizedBox(height: 12),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [for (final r in SaveRoute.values) AppChip(r.label, selected: r == _route, onTap: () => setState(() => _route = r))],
    ),
    const SizedBox(height: 12),
    StepList(_route.steps),
    const SizedBox(height: 4),
    AppButton(_busy ? 'Lendo…' : 'Escolher arquivo do save', onTap: _busy ? null : _import),
    if (_message case final m?) ResultMessage(m, key: _error),
  ];
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 8),
    child: Semantics(header: true, child: Text(text, style: AppText.h2)),
  );
}

class _Card extends StatelessWidget {
  const _Card({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: BoxDecoration(color: Palette.surfaceAlt, border: woodBorder, borderRadius: BorderRadius.circular(22)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
  );
}

class _Result extends StatelessWidget {
  const _Result(this.stored, this.result, {required this.summaryKey});

  final StoredSave stored;
  final PerfectionResult result;
  final Key summaryKey;

  @override
  Widget build(BuildContext context) {
    final save = stored.save;
    final date = save.date;
    final title = [save.farmName, save.playerName, 'Seu save'].firstWhere((s) => s.isNotEmpty);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Card(
          key: summaryKey,
          children: [
            Text(title, style: AppText.cardTitle),
            Text(
              [
                if (save.playerName.isNotEmpty) save.playerName,
                if (date != null) '${date.season.label}, dia ${date.day}, ano ${date.year}',
              ].join(' · '),
              style: AppText.muted,
            ),
            const SizedBox(height: 6),
            Text('${_decimal(result.points)}% de ${result.measurableMax}% medidos', style: AppText.bold.copyWith(fontSize: 22.4, height: 1.3)),
            const SizedBox(height: 8),
            _Bar(result.points / result.measurableMax),
            const SizedBox(height: 6),
            Text('Importado em ${formatDateTime(stored.importedAt)} (${stored.fileName})', style: AppText.muted),
          ],
        ),
        Notice(
          title: 'Como é calculado',
          text:
              'Os pontos seguem as regras da Perfeição do jogo, a partir do seu save. O jogo mostra o número arredondado para '
              'baixo na Sala de Nozes do Sr. Qi.'
              '${result.waivers > 0 ? ' Mais ${result.waivers}% comprados do Sr. Qi como isenções de perfeição (Perfection Waivers).' : ''}',
        ),
        const _Heading('Por categoria'),
        for (final c in result.categories) _category(c, save.kind),
        if (save.warnings.isNotEmpty) Notice(title: 'O que não consegui ler neste arquivo', text: save.warnings.join(' · ')),
      ],
    );
  }

  Widget _category(PerfectionCategory c, SaveKind kind) => _Card(
    children: [
      Text(c.label, style: AppText.cardTitle),
      if (c.available) ...[
        Text('${c.got} de ${c.need} · ${_decimal(c.points)} de ${c.weight} pontos', style: AppText.body),
        if (c.note case final note?) Text(note, style: AppText.muted),
      ] else
        Text(kind == SaveKind.info ? 'Não medido: só existe no arquivo principal do save' : 'Não medido', style: AppText.muted),
    ],
  );
}

class _Bar extends StatelessWidget {
  const _Bar(this.value);

  final double value;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      height: 16,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: Palette.surfaceAlt, borderRadius: BorderRadius.circular(999), border: woodBorder),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: value.clamp(0, 1).toDouble(),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: Palette.bar),
          ),
        ),
      ),
    ),
  );
}

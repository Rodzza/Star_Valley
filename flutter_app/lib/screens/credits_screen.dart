import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/game_data.dart';
import '../state/app_state.dart';
import '../theme/styles.dart';
import '../ui/components.dart';

const _wiki = 'https://stardewvalley.fandom.com/wiki/Stardew_Valley_Wiki';
const _license = 'https://creativecommons.org/licenses/by-sa/3.0/';
const _checkup = 'https://github.com/MouseyPounds/stardew-checkup';

class CreditsScreen extends StatelessWidget {
  const CreditsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = AppScope.of(context).data;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text('Sobre o Stardew Notes', style: AppText.h1)),
        const Notice(
          title: 'App de fã, não oficial',
          text:
              'O Stardew Notes não é oficial nem endossado pela ConcernedApe. Stardew Valley e todos os seus nomes, imagens e '
              'conceitos pertencem à ConcernedApe LLC; este app não reivindica nenhum direito sobre eles. O app é gratuito, sem '
              'anúncios nem compras, e será retirado se a ConcernedApe pedir.',
        ),
        const _Heading('Fontes e licenças', top: 10),
        const _Heading('Dados de cultivo', top: 14),
        const LinkedText([
          ('Os dados de cultivo (estação, dias de crescimento, preços) foram extraídos da ', null),
          ('Stardew Valley Wiki', _wiki),
          (' e de seus colaboradores, e estão disponíveis sob a licença ', null),
          ('Creative Commons Atribuição-CompartilhaIgual (CC BY-SA 3.0)', _license),
          (
            '. Os valores foram reorganizados e alguns campos foram interpretados a partir do texto das páginas. Esse '
                'conjunto de dados continua sob a mesma licença.',
            null,
          ),
        ]),
        const SizedBox(height: 6),
        Text(
          'Cada página abaixo tem o histórico de edições, onde estão todos os autores. Valores da wiki podem conter erros.',
          style: AppText.muted,
        ),
        const _Heading('Páginas usadas'),
        for (final s in data.cropSources) _SourceItem(s),
        const _Heading('Dados de presentes'),
        Text(
          'Os gostos de presentes de cada morador vêm das páginas abaixo da mesma wiki, sob a mesma licença CC BY-SA 3.0, e '
          'foram reorganizados por este app. Esse conjunto também continua sob CC BY-SA.',
          style: AppText.body,
        ),
        const SizedBox(height: 6),
        for (final s in data.giftSources) _SourceItem(s),
        const _Heading('Perfeição pelo save'),
        const LinkedText([
          ('As listas de itens e as regras de pontuação da Perfeição vêm do projeto de código aberto ', null),
          ('Stardew Checkup', _checkup),
          (
            ', de MouseyPounds, licença MIT. Copyright (c) 2017 MouseyPounds. O texto completo da licença acompanha o app '
                '(arquivo THIRD_PARTY_LICENSES.md).',
            null,
          ),
        ]),
        const _Heading('Aviso'),
        Text(
          'Este app é independente e não tem ligação com ConcernedApe nem é aprovado por ele. Stardew Valley e seu conteúdo '
          'pertencem aos seus donos.',
          style: AppText.muted,
        ),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text, {this.top = 22});

  final String text;
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: top, bottom: 8),
    child: Semantics(header: true, child: Text(text, style: AppText.h2)),
  );
}

class _SourceItem extends StatelessWidget {
  const _SourceItem(this.source);

  final WikiSource source;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 20, child: Text('•', style: AppText.body, textAlign: TextAlign.center)),
        Expanded(
          child: LinkedText([
            (source.name, source.url),
            (' (versão de ${source.revisedAt}, ', null),
            ('autores', source.historyUrl),
            (')', null),
          ]),
        ),
      ],
    ),
  );
}

/// Parágrafo com links que abrem no navegador. Cada parte é (texto, endereço ou null).
class LinkedText extends StatefulWidget {
  const LinkedText(this.parts, {super.key});

  final List<(String, String?)> parts;

  @override
  State<LinkedText> createState() => _LinkedTextState();
}

class _LinkedTextState extends State<LinkedText> {
  late final List<TapGestureRecognizer?> _taps = [
    for (final (_, url) in widget.parts)
      if (url == null) null else TapGestureRecognizer()..onTap = () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
  ];

  @override
  void dispose() {
    for (final t in _taps) {
      t?.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      style: AppText.body,
      children: [
        for (final (i, (text, url)) in widget.parts.indexed)
          TextSpan(text: text, style: url == null ? null : AppText.link, recognizer: _taps[i]),
      ],
    ),
  );
}

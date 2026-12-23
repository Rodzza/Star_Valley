import 'package:flutter/widgets.dart';

import '../data/catalog.dart';
import '../data/progress.dart';
import '../data/text.dart';
import '../state/app_state.dart';
import '../theme/game_colors.dart';
import '../theme/palette.dart';
import '../theme/styles.dart';
import '../ui/cards.dart';
import '../ui/components.dart';
import '../ui/pressable.dart';

class SkillsScreen extends StatefulWidget {
  const SkillsScreen({super.key});

  @override
  State<SkillsScreen> createState() => _SkillsScreenState();
}

class _SkillsScreenState extends State<SkillsScreen> {
  /// Posição da habilidade na lista; depois da última vem a Maestria.
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final catalog = AppScope.of(context).data.catalog;
    final skills = catalog.skills;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ScreenTitle('Habilidades'),
        const Paragraph(
          'São cinco habilidades, cada uma do nível 1 ao 10. Subir de nível libera receitas e itens, e nos níveis 5 e 10 você escolhe uma '
          'profissão. Com tudo no nível 10, abre a Caverna da Maestria.',
        ),
        const _Board(),
        ChoiceChips(
          label: 'Habilidade',
          options: [for (final (i, s) in skills.indexed) (i, '${s.emoji} ${s.label}'), (skills.length, '🕯️ Maestria')],
          value: _tab,
          onChanged: (t) => setState(() => _tab = t),
        ),
        if (_tab < skills.length) _SkillView(skills[_tab]) else const _MasteryView(),
        const SizedBox(height: 10),
        Paragraph.small('Fonte: Stardew Valley Wiki (versão 1.6).'),
      ],
    );
  }
}

/// Painel no estilo da tela de habilidades do jogo: dez quadradinhos por habilidade e a barra da Maestria.
class _Board extends StatelessWidget {
  const _Board();

  static final _label = AppText.heavy.copyWith(fontSize: 15.2, height: 1.3, color: SkillColors.text);
  static final _number = AppText.heavy.copyWith(fontSize: 16.8, height: 1.3, color: SkillColors.text);
  static final _small = AppText.body.copyWith(fontSize: 13.1, color: SkillColors.text);

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final catalog = state.data.catalog;
    final p = state.skills;
    final allMax = catalog.skills.every((s) => p.level(s.id) >= maxSkillLevel);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: 'Meu progresso nas habilidades',
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: SkillColors.board,
          border: Border.all(color: SkillColors.border, width: 3),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 6),
          decoration: BoxDecoration(
            border: Border.all(color: SkillColors.inner, width: 2),
            borderRadius: BorderRadius.circular(7),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final s in catalog.skills)
                _row(s.label, s.emoji, p.level(s.id), _pips(s, p.level(s.id), (n) => state.saveSkills(p.copyWith(levels: {...p.levels, s.id: n})))),
              Opacity(opacity: allMax ? 1 : 0.6, child: _row('Maestria', '⭐', p.mastery, _bar(catalog, p, allMax))),
              if (allMax) _edit(state, p),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Toque nos quadradinhos para marcar o seu nível. '
                  '${allMax ? 'Copie os pontos e o nível da barra de Maestria do jogo.' : 'A Maestria abre com as cinco no nível 10.'}',
                  style: _small,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String emoji, int value, Widget child) => Row(
    spacing: 6,
    children: [
      SizedBox(
        width: 80,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerRight,
          child: Text(label, style: _label),
        ),
      ),
      ExcludeSemantics(
        child: SizedBox(
          width: 23,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(emoji, style: _label.copyWith(fontSize: 17.6)),
          ),
        ),
      ),
      Expanded(child: child),
      SizedBox(
        width: 26,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text('$value', style: _number),
        ),
      ),
    ],
  );

  Widget _pips(Skill s, int level, ValueChanged<int> onChanged) => Row(
    children: [
      for (var n = 1; n <= maxSkillLevel; n++)
        Expanded(
          flex: n % 5 == 0 ? 19 : 10,
          child: Pressable(
            onTap: () => onChanged(level == n ? n - 1 : n),
            label: '${s.label}, nível $n',
            selected: level >= n,
            scale: 0.92,
            child: Padding(
              // A área de toque vai além do quadradinho.
              padding: const EdgeInsets.symmetric(horizontal: 1.5, vertical: 7),
              child: Container(
                height: 22,
                alignment: Alignment.bottomCenter,
                decoration: BoxDecoration(
                  color: level < n
                      ? SkillColors.pip
                      : n % 5 == 0
                      ? SkillColors.pipBigOn
                      : SkillColors.pipOn,
                  border: Border.all(color: SkillColors.pipBorder, width: 2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Container(height: 3, color: SkillColors.pipShade),
              ),
            ),
          ),
        ),
    ],
  );

  Widget _bar(Catalog catalog, SkillProgress p, bool open) {
    final done = p.mastery >= maxMastery;
    final goal = catalog.masteryGoal(p.mastery);
    final fill = !open
        ? 0.0
        : done
        ? 1.0
        : (p.points / goal).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Container(
        height: 26,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: SkillColors.bar,
          border: Border.all(color: SkillColors.barBorder, width: 2),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: fill,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: SkillColors.barFill),
                ),
              ),
            ),
            Center(
              child: FittedBox(
                child: Text(
                  !open
                      ? 'Tudo no nível 10'
                      : done
                      ? 'Completa!'
                      : '${formatInt(p.points)}/${formatInt(goal)}',
                  style: _label.copyWith(
                    fontSize: 12.8,
                    color: Palette.white,
                    shadows: const [
                      Shadow(color: SkillColors.barTextShadow, offset: Offset(0, 1)),
                      Shadow(color: SkillColors.barTextShadow, blurRadius: 2),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _edit(AppState state, SkillProgress p) {
    Widget step(String sign, String label, int change) => SizedBox(
      width: 44,
      child: AppButton(
        sign,
        semanticLabel: label,
        kind: AppButtonKind.secondary,
        minHeight: 44,
        padding: 0,
        onTap: () => state.saveSkills(p.copyWith(mastery: p.mastery + change)),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Wrap(
        alignment: WrapAlignment.end,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        runSpacing: 6,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Text('Pontos', style: _small),
              NumberField(
                label: 'Pontos de maestria',
                value: p.points,
                min: 0,
                max: maxMasteryPoints,
                width: 92,
                onChanged: (n) => state.saveSkills(state.skills.copyWith(points: n)),
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Text('Nível', style: _small),
              step('−', 'Diminuir nível de maestria', -1),
              step('+', 'Aumentar nível de maestria', 1),
            ],
          ),
        ],
      ),
    );
  }
}

class _SkillView extends StatelessWidget {
  const _SkillView(this.skill);

  final Skill skill;

  @override
  Widget build(BuildContext context) {
    final xp = AppScope.of(context).data.catalog.xpTable;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Subtitle('${skill.emoji} ${skill.label}', top: 12),
        Paragraph('**Como ganhar experiência:** ${skill.xp}'),
        Paragraph.small(skill.perLevel),
        const SizedBox(height: 6),
        for (final (i, items) in skill.unlocks.indexed)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Palette.line)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text.rich(
                  TextSpan(
                    text: 'Nível ${i + 1}',
                    style: AppText.heavy,
                    children: [TextSpan(text: ' · ${formatInt(xp[i])} XP', style: AppText.small)],
                  ),
                ),
                if (items.isNotEmpty) Text('Libera: ${items.join(', ')}.', style: AppText.body),
                if (i + 1 == 5) ...[_hint('Escolha uma profissão:'), for (final p in skill.level5) _ProfessionCard(p)],
                if (i + 1 == 10) ...[
                  _hint('Escolha uma profissão, conforme a do nível 5:'),
                  for (final (k, pair) in skill.level10.indexed)
                    for (final p in pair) _ProfessionCard(p, requires: skill.level5[k].name),
                ],
              ],
            ),
          ),
        const SizedBox(height: 6),
        Paragraph.small('Receitas e itens novos chegam na manhã seguinte ao nível.'),
      ],
    );
  }

  Widget _hint(String text) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Text(text, style: AppText.body.copyWith(fontSize: 13.1)),
  );
}

class _ProfessionCard extends StatelessWidget {
  const _ProfessionCard(this.profession, {this.requires});

  final Profession profession;
  final String? requires;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 6),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: Palette.paper,
      border: Border.all(color: Palette.softEdge, width: 2),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text.rich(
          TextSpan(
            text: profession.name,
            style: AppText.heavy,
            children: [if (requires != null) TextSpan(text: ' · exige $requires', style: AppText.small)],
          ),
        ),
        Text(profession.effect, style: AppText.body.copyWith(fontSize: 14.7)),
      ],
    ),
  );
}

class _MasteryView extends StatelessWidget {
  const _MasteryView();

  @override
  Widget build(BuildContext context) {
    final catalog = AppScope.of(context).data.catalog;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Subtitle('🕯️ Caverna da Maestria', top: 12),
        const Notice(
          title: 'Como abrir',
          text:
              'Fica na Floresta Cindersap e abre quando você chega ao nível 10 nas 5 habilidades, não importa em que ano. Antes disso, a '
              'porta diz quantas das cinco você já completou. Não confunda com a avaliação do Vovô, que acontece no começo do Ano 3.',
        ),
        _heading('Pontos de maestria'),
        const Paragraph(
          'Depois de tudo no nível 10, a experiência que você continua ganhando vira pontos de maestria. A de Cultivo conta pela metade; '
          'as outras contam inteiras. Os pontos vão para um único total, e você escolhe qual maestria resgatar nos pilares da caverna, na '
          'ordem que quiser. Cada uma custa mais que a anterior:',
        ),
        for (final (i, cost) in catalog.masteryCost.indexed)
          ValueRow('${i + 1}ª maestria', '${formatInt(cost)} pontos (total ${formatInt(catalog.masteryGoal(i))})'),
        const SizedBox(height: 12),
        _heading('O que cada maestria dá'),
        for (final s in catalog.skills)
          InfoCard(
            children: [
              Text('${s.emoji} Maestria de ${s.label}', style: AppText.cardTitle),
              const SizedBox(height: 3),
              for (final r in s.rewards) CardLine('🎁 $r'),
              CardLine('✨ ${s.perk}'),
            ],
          ),
        const Paragraph(
          'Com as cinco resgatadas, uma vela acende em cada pilar, aparece um chapéu no pedestal da caverna e você sente a mão do Vovô no ombro.',
        ),
      ],
    );
  }

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Semantics(header: true, child: Text(text, style: AppText.heavy.copyWith(fontSize: 18.7))),
  );
}

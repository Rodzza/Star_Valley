import 'package:flutter/widgets.dart';

import '../theme/palette.dart';
import '../theme/styles.dart';

/// Um passo do tutorial. [path] mostra pastas para abrir, uma por linha. [hint] é a saída se algo der errado.
class TutorialStep {
  const TutorialStep(this.title, {this.text, this.path = const [], this.hint});

  final String title;
  final String? text;
  final List<String> path;
  final String? hint;
}

/// Passo a passo numerado, para seguir com o celular na mão.
class StepList extends StatelessWidget {
  const StepList(this.steps, {super.key});

  final List<TutorialStep> steps;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [for (final (i, s) in steps.indexed) _StepCard(i + 1, steps.length, s)],
  );
}

class _StepCard extends StatelessWidget {
  const _StepCard(this.number, this.total, this.step);

  final int number;
  final int total;
  final TutorialStep step;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Palette.surfaceAlt, border: woodBorder, borderRadius: BorderRadius.circular(18)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            padding: const EdgeInsets.all(4),
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: Palette.accent, shape: BoxShape.circle),
            width: MediaQuery.textScalerOf(context).scale(36),
            height: MediaQuery.textScalerOf(context).scale(36),
            child: Text(
              '$number',
              semanticsLabel: 'Passo $number de $total',
              style: AppText.heavy.copyWith(fontSize: 18, height: 1, color: Palette.onAccent),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(step.title, style: AppText.heavy.copyWith(height: 1.35)),
                if (step.text case final text?) ...[const SizedBox(height: 4), Text(text, style: AppText.body.copyWith(height: 1.45))],
                if (step.path.isNotEmpty) ...[const SizedBox(height: 8), _FolderPath(step.path)],
                if (step.hint case final hint?) ...[
                  const SizedBox(height: 8),
                  Text(hint, style: AppText.muted.copyWith(fontSize: 14.7, height: 1.4)),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Caminho de pastas, uma por linha e na ordem de abrir.
class _FolderPath extends StatelessWidget {
  const _FolderPath(this.folders);

  final List<String> folders;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(color: Palette.paper, borderRadius: BorderRadius.circular(12)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final f in folders)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Text('› $f', semanticsLabel: f, style: AppText.bold.copyWith(fontSize: 14.7, height: 1.35)),
          ),
      ],
    ),
  );
}

/// Resposta do app depois de uma ação. É lida em voz alta pelo leitor de tela.
class ResultMessage extends StatelessWidget {
  const ResultMessage(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: Palette.paper, border: woodBorder, borderRadius: BorderRadius.circular(16)),
      child: Text(text, style: AppText.bold),
    ),
  );
}

/// Rola a página até o item, depois que ele aparecer.
void revealAfterBuild(GlobalKey key) => WidgetsBinding.instance.addPostFrameCallback((_) {
  final target = key.currentContext;
  if (target == null || !target.mounted) return;
  Scrollable.ensureVisible(target, alignment: 0.15, duration: const Duration(milliseconds: 250));
});

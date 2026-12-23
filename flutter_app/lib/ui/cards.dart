import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/palette.dart';
import '../theme/styles.dart';
import 'components.dart';
import 'pressable.dart';

/// Título de tela dentro do painel.
class ScreenTitle extends StatelessWidget {
  const ScreenTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Semantics(header: true, child: Text(text, style: AppText.h1)),
  );
}

/// Subtítulo dentro do painel.
class Subtitle extends StatelessWidget {
  const Subtitle(this.text, {super.key, this.top = 22});

  final String text;
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: top, bottom: 8),
    child: Semantics(header: true, child: Text(text, style: AppText.h2)),
  );
}

/// Parágrafo com o espaço do app. `**assim**` vira negrito.
class Paragraph extends StatelessWidget {
  const Paragraph(this.text, {super.key, this.style = AppText.body});

  Paragraph.small(this.text, {super.key}) : style = AppText.small;

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: RichBody(text, style: style),
  );
}

/// Cartão claro dentro do painel. Com [onTap], abre alguma coisa.
class InfoCard extends StatelessWidget {
  const InfoCard({super.key, required this.children, this.onTap, this.faded = false});

  final List<Widget> children;
  final VoidCallback? onTap;

  /// Mais apagado, para o que já foi feito.
  final bool faded;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(color: Palette.surfaceAlt, border: woodBorder, borderRadius: BorderRadius.circular(22)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Opacity(
        opacity: faded ? 0.7 : 1,
        child: onTap == null ? card : Pressable(onTap: onTap, scale: 0.985, child: card),
      ),
    );
  }
}

/// Linha de topo do cartão: emoji, título e algo à direita (embaixo, se a pessoa usa letra grande).
class CardHead extends StatelessWidget {
  const CardHead({super.key, required this.emoji, required this.title, this.trailing, this.done = false, this.emojiSize = 28.8});

  final String emoji;
  final String title;
  final Widget? trailing;
  final bool done;
  final double emojiSize;

  @override
  Widget build(BuildContext context) {
    final trailing = this.trailing;
    final below = MediaQuery.textScalerOf(context).scale(16) > 20;
    final row = Row(
      spacing: 10,
      children: [
        ExcludeSemantics(
          child: Text(emoji, style: AppText.body.copyWith(fontSize: emojiSize, height: 1.15)),
        ),
        Expanded(
          child: Text(
            title,
            style: done ? AppText.cardTitle.copyWith(decoration: TextDecoration.lineThrough, decorationThickness: 2) : AppText.cardTitle,
          ),
        ),
        if (!below) ?trailing,
      ],
    );
    if (!below || trailing == null) return row;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row,
        Align(alignment: Alignment.centerRight, child: trailing),
      ],
    );
  }
}

/// Linha "📦 Ovo: **50g**" dos cartões.
class CardLine extends StatelessWidget {
  const CardLine(this.text, {super.key, this.note});

  final String text;
  final String? note;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 3),
    child: RichBody(text, note: note, style: AppText.body.copyWith(fontSize: 14.7)),
  );
}

/// Item de lista com marcador.
class Bullet extends StatelessWidget {
  const Bullet(this.text, {super.key, this.note});

  final String text;
  final String? note;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(6, 6, 0, 0),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        const ExcludeSemantics(child: Text('•', style: AppText.body)),
        Expanded(child: RichBody(text, note: note)),
      ],
    ),
  );
}

/// Duas pontas com linha fina embaixo: nome à esquerda, valor à direita.
class ValueRow extends StatelessWidget {
  const ValueRow(this.name, this.value, {super.key});

  final String name;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 8),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: Palette.line)),
    ),
    child: Row(
      spacing: 12,
      children: [
        Expanded(child: Text(name, style: AppText.body)),
        Flexible(
          child: Text(value, textAlign: TextAlign.right, style: AppText.muted),
        ),
      ],
    ),
  );
}

/// Opções em pílulas, uma escolhida por vez.
class ChoiceChips<T> extends StatelessWidget {
  const ChoiceChips({super.key, required this.label, required this.options, required this.value, required this.onChanged});

  /// Para o leitor de tela.
  final String label;
  final List<(T, String)> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6, bottom: 10),
    child: Semantics(
      container: true,
      explicitChildNodes: true,
      label: label,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [for (final (v, text) in options) AppChip(text, selected: v == value, onTap: () => onChanged(v))],
      ),
    ),
  );
}

/// Caixa de marcar com texto ao lado; a linha inteira é tocável.
class CheckLine extends StatelessWidget {
  const CheckLine(this.label, {super.key, required this.value, required this.onChanged, this.semanticLabel, this.fontSize = 16});

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final String? semanticLabel;
  final double fontSize;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: () => onChanged(!value),
    checked: value,
    label: semanticLabel ?? label,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: value ? Palette.accent : Palette.white,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: value ? Palette.accent : Palette.textMuted, width: 1.5),
            ),
            child: value ? const Icon(Icons.check, size: 18, color: Palette.onAccent) : null,
          ),
          Flexible(
            child: Text(label, style: AppText.bold.copyWith(fontSize: fontSize)),
          ),
        ],
      ),
    ),
  );
}

/// Campo de busca de papel.
class SearchField extends StatelessWidget {
  const SearchField({super.key, required this.label, required this.hint, required this.onChanged});

  final String label;
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Semantics(
      label: label,
      child: TextField(
        onChanged: onChanged,
        onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        textInputAction: TextInputAction.search,
        style: AppText.body,
        decoration: paperInput(hint: hint).copyWith(hintStyle: AppText.muted),
      ),
    ),
  );
}

/// Número com limite. Apagar tudo vale o mínimo, sem atrapalhar quem está digitando.
class NumberField extends StatefulWidget {
  const NumberField({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.width = 100,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final double width;
  final ValueChanged<int> onChanged;

  @override
  State<NumberField> createState() => _NumberFieldState();
}

class _NumberFieldState extends State<NumberField> {
  late final _text = TextEditingController(text: '${widget.value}');
  late final _focus = FocusNode()..addListener(_focusChanged);

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _focusChanged() {
    if (_focus.hasFocus) {
      _text.selection = TextSelection(baseOffset: 0, extentOffset: _text.text.length);
    } else {
      _text.text = '${widget.value}';
    }
  }

  void _typed(String s) {
    final n = int.tryParse(s);
    if (n != null && n > widget.max) {
      _text.value = TextEditingValue(
        text: '${widget.max}',
        selection: TextSelection.collapsed(offset: '${widget.max}'.length),
      );
    }
    widget.onChanged((n ?? widget.min).clamp(widget.min, widget.max));
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: widget.width,
    child: Semantics(
      label: widget.label,
      child: TextField(
        controller: _text,
        focusNode: _focus,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter('${widget.max}'.length)],
        onChanged: _typed,
        onTapOutside: (_) => _focus.unfocus(),
        style: AppText.bold,
        decoration: paperInput(radius: 14),
      ),
    ),
  );
}

/// Grade com colunas iguais e linhas da altura do maior item. Use [columns] ou a largura mínima [minTile].
class AutoGrid extends StatelessWidget {
  const AutoGrid({super.key, required this.children, this.columns, this.minTile = 84, this.gap = 10, this.runGap});

  final List<Widget> children;
  final int? columns;
  final double minTile;
  final double gap;
  final double? runGap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, box) {
      final n = columns ?? ((box.maxWidth + gap) / (minTile + gap)).floor().clamp(1, 12);
      return Column(
        spacing: runGap ?? gap,
        children: [
          for (var i = 0; i < children.length; i += n)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: gap,
                children: [for (var c = i; c < i + n; c++) Expanded(child: c < children.length ? children[c] : const SizedBox.shrink())],
              ),
            ),
        ],
      );
    },
  );
}

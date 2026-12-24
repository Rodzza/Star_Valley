import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../data/calendar.dart';
import '../theme/styles.dart';
import 'cards.dart';
import 'components.dart';

typedef GridChip = ({String label, bool? selected, VoidCallback onTap});

/// Pílulas em colunas iguais. O nome longo quebra em duas linhas, só entre palavras.
class ChipGrid extends StatelessWidget {
  const ChipGrid({super.key, required this.columns, required this.chips, this.gap = 8, this.fontSize = 13});

  final int columns;
  final List<GridChip> chips;
  final double gap;
  final double fontSize;

  static const _padding = 6.0;
  static const _border = 2.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final column = (box.maxWidth - gap * (columns - 1)) / columns;
      final size = _fittingSize(context, column - 2 * (_padding + _border));
      return AutoGrid(
        columns: columns,
        gap: gap,
        children: [for (final c in chips) AppChip(c.label, selected: c.selected, padding: _padding, fontSize: size, onTap: c.onTap)],
      );
    },
  );

  /// Com a fonte do sistema grande, todos os nomes encolhem juntos até a maior palavra caber na coluna.
  double _fittingSize(BuildContext context, double width) {
    var longest = 0.0;
    for (final c in chips) {
      final painter = TextPainter(
        text: TextSpan(text: c.label, style: AppText.bold.copyWith(fontSize: fontSize)),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      longest = math.max(longest, painter.minIntrinsicWidth);
      painter.dispose();
    }
    return longest > width ? fontSize * width / longest * 0.98 : fontSize;
  }
}

/// As quatro estações numa linha só.
class SeasonChips extends StatelessWidget {
  const SeasonChips({super.key, required this.value, required this.onChanged});

  final Season value;
  final ValueChanged<Season> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6, bottom: 10),
    child: Semantics(
      container: true,
      explicitChildNodes: true,
      label: 'Estação',
      child: ChipGrid(
        columns: 4,
        gap: 6,
        fontSize: 14.5,
        chips: [for (final s in Season.values) (label: s.label, selected: s == value, onTap: () => onChanged(s))],
      ),
    ),
  );
}

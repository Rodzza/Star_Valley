import 'package:flutter/widgets.dart';

import '../data/gifts.dart';
import '../state/app_state.dart';
import '../theme/game_colors.dart';
import '../theme/palette.dart';
import '../theme/styles.dart';
import 'pressable.dart';

/// Moldura de madeira com o emoji do item.
class ItemFrame extends StatelessWidget {
  const ItemFrame(this.emoji, {super.key, this.size = 54, this.emojiSize = 25.6, this.tone});

  final String emoji;
  final double size;
  final double emojiSize;

  /// Tom do cenário; nulo = madeira escura, a mesma nas listas.
  final PanelTone? tone;

  @override
  Widget build(BuildContext context) {
    final border = tone == null ? 3.0 : 4.0;
    final radius = tone == null ? 12.0 : 14.0;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: tone?.frame ?? WoodColors.itemFrame,
          border: Border.all(color: tone?.frameBorder ?? WoodColors.itemBorder, width: border),
          borderRadius: BorderRadius.circular(radius),
          boxShadow: [BoxShadow(color: WoodColors.drop, offset: Offset(0, border + 1))],
        ),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(color: tone?.frameInner ?? WoodColors.itemInner, width: border - 1),
            borderRadius: BorderRadius.circular(radius - border),
          ),
          child: Text(
            emoji,
            textScaler: TextScaler.noScaling,
            style: AppText.body.copyWith(fontSize: emojiSize, height: 1.1),
          ),
        ),
      ),
    );
  }
}

/// Item de presente tocável: emoji na moldura e nome embaixo.
class ItemTile extends StatelessWidget {
  const ItemTile(this.entry, {super.key, required this.onTap, this.frame = ItemFrameStyle.list, this.nameStyle});

  final GiftEntry entry;
  final VoidCallback onTap;
  final ItemFrameStyle frame;
  final TextStyle? nameStyle;

  @override
  Widget build(BuildContext context) {
    final catalog = AppScope.of(context).data.catalog;
    final label = catalog.itemLabel(entry.name);
    final style = nameStyle ?? AppText.heavy.copyWith(fontSize: 12.8, height: 1.15, color: Palette.ink);
    final note = entry.note;
    return Pressable(
      onTap: onTap,
      scale: 0.94,
      label: '$label: ver quem gosta',
      child: Column(
        spacing: 7,
        children: [
          ItemFrame(catalog.itemEmoji(entry.name), size: frame.size, emojiSize: frame.emojiSize, tone: frame.tone),
          Text.rich(
            TextSpan(
              text: label,
              children: [
                if (note != null)
                  TextSpan(
                    text: ' (${catalog.noteLabel(note)})',
                    style: TextStyle(fontSize: style.fontSize! * 0.83),
                  ),
              ],
            ),
            textAlign: TextAlign.center,
            style: style,
          ),
        ],
      ),
    );
  }
}

/// Tamanho e tom da moldura.
class ItemFrameStyle {
  const ItemFrameStyle(this.size, this.emojiSize, this.tone);

  final double size;
  final double emojiSize;
  final PanelTone? tone;

  static const list = ItemFrameStyle(54, 25.6, null);
}

import 'package:flutter/widgets.dart';

import '../data/features.dart';
import '../theme/palette.dart';
import '../theme/styles.dart';
import 'pixel_icon.dart';
import 'pressable.dart';

/// Lista de funções do app (todas gratuitas).
class FeatureList extends StatelessWidget {
  const FeatureList({super.key, required this.features, required this.onOpen});

  final List<Feature> features;
  final ValueChanged<Feature> onOpen;

  @override
  Widget build(BuildContext context) => Column(
    children: [for (final f in features) Padding(padding: const EdgeInsets.only(bottom: 12), child: _FeatureCard(f, () => onOpen(f)))],
  );
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard(this.feature, this.onTap);

  final Feature feature;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    scale: 0.985,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(color: Palette.surface, border: woodBorder, borderRadius: BorderRadius.circular(22), boxShadow: panelShadow),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Palette.slot,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Palette.slotBorder, width: 2),
            ),
            child: PixelIcon(feature.icon, size: 36),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(feature.title, style: AppText.cardTitle),
                const SizedBox(height: 2),
                Text(feature.description, style: AppText.muted.copyWith(fontSize: 14.7, height: 1.4)),
              ],
            ),
          ),
          const SizedBox(width: 16),
          const CustomPaint(size: Size(9, 16), painter: _ChevronPainter()),
          const SizedBox(width: 2),
        ],
      ),
    ),
  );
}

class _ChevronPainter extends CustomPainter {
  const _ChevronPainter();

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    Path()
      ..moveTo(1, 1)
      ..lineTo(size.width - 1, size.height / 2)
      ..lineTo(1, size.height - 1),
    Paint()
      ..color = Palette.wood
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3,
  );

  @override
  bool shouldRepaint(_ChevronPainter old) => false;
}

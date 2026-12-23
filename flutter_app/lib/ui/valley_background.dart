import 'package:flutter/widgets.dart';

import '../theme/palette.dart';

/// O dia no vale: céu em cima, colinas embaixo. Fica atrás de tudo e não rola.
class ValleyBackground extends StatelessWidget {
  const ValleyBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const RepaintBoundary(child: CustomPaint(painter: _ValleyPainter())),
      child,
    ],
  );
}

class _ValleyPainter extends CustomPainter {
  const _ValleyPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    canvas.clipRect(all);
    canvas.drawRect(
      all,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Palette.skyTop, Palette.bg, Palette.skyBottom],
          stops: [0, 0.42, 1],
        ).createShader(all),
    );
    void hill(double cx, double cy, double height, Color color) => canvas.drawOval(
      Rect.fromCenter(center: Offset(size.width * cx, size.height * cy), width: size.width * 2.4, height: height * 2),
      Paint()..color = color,
    );
    hill(0.9, 1.04, 90, Palette.hillBack);
    hill(0.15, 1, 70, Palette.hillFront);
  }

  @override
  bool shouldRepaint(_ValleyPainter old) => false;
}

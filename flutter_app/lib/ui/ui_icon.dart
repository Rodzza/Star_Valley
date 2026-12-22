import 'package:flutter/widgets.dart';

/// Ícones de traço da barra de navegação e da busca (mesmos desenhos de `src/ui/UiIcon.tsx`, em grade 24x24).
enum UiIconName { home, search, bookmark, user }

class UiIcon extends StatelessWidget {
  const UiIcon(this.name, {super.key, this.size = 24, required this.color});

  final UiIconName name;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      ExcludeSemantics(child: CustomPaint(size: Size.square(size), painter: _UiIconPainter(name, color)));
}

Path _path(UiIconName name) {
  final p = Path();
  switch (name) {
    case UiIconName.home:
      p
        ..moveTo(3, 11.5)
        ..lineTo(12, 4)
        ..lineTo(21, 11.5)
        ..moveTo(5.5, 10)
        ..lineTo(5.5, 19.5)
        ..lineTo(18.5, 19.5)
        ..lineTo(18.5, 10)
        ..moveTo(10, 19.5)
        ..lineTo(10, 14.5)
        ..lineTo(14, 14.5)
        ..lineTo(14, 19.5);
    case UiIconName.search:
      p
        ..addOval(Rect.fromCircle(center: const Offset(10.5, 10.5), radius: 6.5))
        ..moveTo(15.7, 15.7)
        ..lineTo(20, 20);
    case UiIconName.bookmark:
      p
        ..moveTo(6.5, 4)
        ..lineTo(17.5, 4)
        ..lineTo(17.5, 20.5)
        ..lineTo(12, 16.8)
        ..lineTo(6.5, 20.5)
        ..close();
    case UiIconName.user:
      p
        ..addOval(Rect.fromCircle(center: const Offset(12, 8.3), radius: 3.8))
        ..moveTo(4.5, 20)
        ..cubicTo(5.1, 16.4, 8.1, 14.4, 12, 14.4)
        ..cubicTo(15.9, 14.4, 18.9, 16.4, 19.5, 20);
  }
  return p;
}

class _UiIconPainter extends CustomPainter {
  const _UiIconPainter(this.name, this.color);

  final UiIconName name;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    canvas.drawPath(
      _path(name),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_UiIconPainter old) => old.name != name || old.color != color;
}

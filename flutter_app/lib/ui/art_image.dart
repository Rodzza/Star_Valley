import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// Ilustração em pixel art (isométrica) com a sombra acompanhando o recorte, como o `drop-shadow` do CSS.
class ArtImage extends StatelessWidget {
  const ArtImage(this.name, {super.key, required this.height, required this.maxWidth, this.shadowOffset = 3, this.shadowBlur = 2, this.shadowOpacity = 0.35});

  final String name;
  final double height;
  final double maxWidth;
  final double shadowOffset;
  final double shadowBlur;
  final double shadowOpacity;

  @override
  Widget build(BuildContext context) {
    final cache = (maxWidth * MediaQuery.devicePixelRatioOf(context)).round();
    Widget image([Color? tint]) => Image.asset(
      'assets/icons/$name.png',
      fit: BoxFit.contain,
      cacheWidth: cache,
      color: tint,
      excludeFromSemantics: true,
      filterQuality: FilterQuality.medium,
    );
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: SizedBox(
        width: double.infinity,
        height: height,
        child: Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.none,
          children: [
            Transform.translate(
              offset: Offset(0, shadowOffset),
              child: ImageFiltered(
                imageFilter: ui.ImageFilter.blur(sigmaX: shadowBlur / 2, sigmaY: shadowBlur / 2, tileMode: TileMode.decal),
                child: image(Color.fromRGBO(0, 0, 0, shadowOpacity)),
              ),
            ),
            image(),
          ],
        ),
      ),
    );
  }
}

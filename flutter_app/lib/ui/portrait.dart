import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../data/villagers.dart';
import '../state/app_state.dart';
import '../theme/palette.dart';

/// Matiz do avatar, igual ao da versão web para cada morador manter a sua cor.
int portraitHue(String name) {
  var h = 0;
  for (final c in name.codeUnits) {
    h = (h * 31 + c) % 360;
  }
  return h;
}

/// Retrato do morador: a imagem que a pessoa escolheu na galeria (só no aparelho) ou um avatar com a inicial.
class Portrait extends StatelessWidget {
  const Portrait(this.name, {super.key, this.size = 96});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final bytes = AppScope.of(context).portraits[villagerSlug(name)];
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox.square(dimension: size, child: bytes == null ? _initial() : _photo(bytes)),
      ),
    );
  }

  /// Aproxima no rosto: usa 72% da largura e os 67% de cima da imagem.
  Widget _photo(Uint8List bytes) => FittedBox(
    fit: BoxFit.cover,
    alignment: const Alignment(0, -0.84),
    clipBehavior: Clip.hardEdge,
    child: ClipRect(
      child: Align(
        alignment: Alignment.topCenter,
        widthFactor: 0.72,
        heightFactor: 0.67,
        child: Image.memory(bytes, gaplessPlayback: true, errorBuilder: (_, _, _) => SizedBox.square(dimension: size, child: _initial())),
      ),
    ),
  );

  Widget _initial() => PortraitInitial(name, fontSize: size * 0.46);
}

/// Avatar de quem não tem imagem: a inicial sobre a cor do morador.
class PortraitInitial extends StatelessWidget {
  const PortraitInitial(this.name, {super.key, required this.fontSize});

  final String name;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final h = portraitHue(name).toDouble();
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: const Alignment(-0.44, -1.2),
          end: const Alignment(0.44, 1.2),
          colors: [HSLColor.fromAHSL(1, h, 0.55, 0.62).toColor(), HSLColor.fromAHSL(1, h, 0.5, 0.4).toColor()],
        ),
      ),
      child: Center(
        child: Text(
          displayName(name).substring(0, 1),
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontFamily: 'Fraunces',
            fontWeight: FontWeight.w700,
            fontSize: fontSize,
            color: Palette.white,
            shadows: const [Shadow(offset: Offset(0, 2), color: Color(0x40000000))],
          ),
        ),
      ),
    );
  }
}

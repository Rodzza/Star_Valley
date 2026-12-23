import 'package:flutter/widgets.dart';

import 'palette.dart';

/// Molduras, legendas e caixa de texto do painel do morador, na versão clara ou escura.
enum PanelTone {
  dark(
    frame: Color(0xFF2C2017),
    frameBorder: Color(0xFF4D3A2A),
    frameInner: Color(0xFF1A120C),
    label: Color(0xFFF3D9A8),
    labelShadow: Color(0xE6000000),
    box: [Color(0xFF4A2C19), Color(0xFF3A2112)],
    boxText: Color(0xFFF3DCB3),
    boxBorder: Color(0xFF6E4626),
    boxEdge: Color(0xFF24130A),
    plaque: [Color(0xFF3D3F4A), Color(0xFF2B2C35)],
    plaqueText: Color(0xFFD8B98A),
  ),
  light(
    frame: Color(0xFFF1DCAE),
    frameBorder: Color(0xFFA77B49),
    frameInner: Color(0xFFFFF1CF),
    label: Color(0xFF6A3A17),
    labelShadow: Color(0xE6FFF5DC),
    box: [Color(0xFFF8E7C0), Color(0xFFECD29F)],
    boxText: Color(0xFF3D2210),
    boxBorder: Color(0xFFB28654),
    boxEdge: Color(0xFF7B5530),
    plaque: [Color(0xFFF3DFB8), Color(0xFFDCBF8C)],
    plaqueText: Color(0xFF4A2A14),
  );

  const PanelTone({
    required this.frame,
    required this.frameBorder,
    required this.frameInner,
    required this.label,
    required this.labelShadow,
    required this.box,
    required this.boxText,
    required this.boxBorder,
    required this.boxEdge,
    required this.plaque,
    required this.plaqueText,
  });

  final Color frame;
  final Color frameBorder;
  final Color frameInner;
  final Color label;
  final Color labelShadow;
  final List<Color> box;
  final Color boxText;
  final Color boxBorder;
  final Color boxEdge;
  final List<Color> plaque;
  final Color plaqueText;
}

LinearGradient _down(List<Color> colors, List<double> stops) =>
    LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors, stops: stops);

RadialGradient _glow(List<Color> colors) =>
    RadialGradient(center: _Ellipse.center, radius: 1.2, colors: colors, stops: const [0, 0.55, 1], transform: const _Ellipse());

/// Estica o brilho para 120% da largura por 70% da altura, como o `radial-gradient` do CSS.
class _Ellipse extends GradientTransform {
  const _Ellipse();

  static const center = Alignment(0, -0.3);

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    final c = center.withinRect(bounds);
    return Matrix4.translationValues(c.dx, c.dy, 0)
      ..scaleByDouble(bounds.width / bounds.shortestSide, bounds.height * 0.7 / (bounds.shortestSide * 1.2), 1, 1)
      ..translateByDouble(-c.dx, -c.dy, 0, 1);
  }
}

/// Cenário do painel conforme a região onde o morador vive.
enum Scene {
  vila(PanelTone.light),
  montanha(PanelTone.dark),
  floresta(PanelTone.dark),
  praia(PanelTone.light),
  deserto(PanelTone.light);

  const Scene(this.tone);

  final PanelTone tone;

  /// [location] em inglês, como nos dados da wiki.
  static Scene of(String location) => switch (location) {
    'The Mountain' => montanha,
    'Cindersap Forest' => floresta,
    'The Beach' || 'Ginger Island' => praia,
    'Calico Desert' => deserto,
    _ => vila,
  };

  Gradient get gradient => switch (this) {
    vila => _down(const [Color(0xFFA9DCFF), Color(0xFFD9F0FF), Color(0xFFB7E08A), Color(0xFF7FBF5C)], const [0, 0.38, 0.7, 1]),
    montanha => _glow(const [Color(0xFF5A5560), Color(0xFF403B47), Color(0xFF2A2730)]),
    floresta => _glow(const [Color(0xFF5D8A5B), Color(0xFF3B6440), Color(0xFF22402A)]),
    praia => _down(const [Color(0xFF8FD8F5), Color(0xFFD2F0FA), Color(0xFFF6E2AD), Color(0xFFE8C98A)], const [0, 0.4, 0.75, 1]),
    deserto => _down(const [Color(0xFFF7BD7C), Color(0xFFFBDCA6), Color(0xFFE3A560)], const [0, 0.45, 1]),
  };
}

/// Fundo na cor da imagem que a pessoa escolheu.
Gradient photoGradient(Color c) =>
    _down([Color.lerp(c, const Color(0xFFFFFFFF), 0.1)!, c, Color.lerp(c, const Color(0xFF000000), 0.12)!], const [0, 0.45, 1]);

/// Madeira escura do topo, das molduras de item e da barra de seções do painel.
abstract final class WoodColors {
  static const top = [Color(0xFF2A1A10), Color(0xFF1E130B)];
  static const topText = Color(0xFFF5C58A);
  static const drop = Color(0x59000000);
  static const itemFrame = Color(0xFF3A2414);
  static const itemBorder = Color(0xFF6B4A2A);
  static const itemInner = Color(0xFF24150B);
  static const plaqueShadow = Color(0xFF2E1A0C);

  static const tabs = [Color(0xFFEDC98F), Color(0xFFD9AC68)];
  static const tabsBorder = Color(0xFF6B3F1D);
  static const tab = Color(0xFF6B2A0A);
  static const tabOn = [Color(0xFFFFD9A0), Color(0xFFF4AC5A)];
  static const tabOnText = Color(0xFF2E1405);
  static const tabOnEdge = Color(0xFF8A4A14);
  static const tabStar = Color(0xFFD97C1E);
}

/// Painel de habilidades no estilo da tela do jogo.
abstract final class SkillColors {
  static const board = Color(0xFFF6C97A);
  static const border = Color(0xFFB5651D);
  static const inner = Color(0xFFFFE3A6);
  static const text = Color(0xFF4A2A0A);
  static const pip = Color(0xFFC9955A);
  static const pipBorder = Color(0xFF6B3A12);
  static const pipOn = Color(0xFFD1203B);
  static const pipBigOn = Color(0xFFF4A521);
  static const pipShade = Color(0x33000000);
  static const bar = Color(0xFFA8865A);
  static const barBorder = Color(0xFF3C4A1E);
  static const barFill = [Color(0xFF2F9A52), Color(0xFF1D7A3C)];
  static const barTextShadow = Color(0x99000000);
}

/// Pares (texto, fundo) destas telas que precisam ter contraste mínimo de 4,5:1.
final gameTextPairs = <(String, Color, Color)>[
  for (final t in PanelTone.values) ...[
    for (final c in t.box) ('caixa ${t.name}', t.boxText, c),
    for (final c in t.plaque) ('placa ${t.name}', t.plaqueText, c),
  ],
  for (final c in WoodColors.top) ('topo', WoodColors.topText, c),
  for (final c in WoodColors.tabs) ('aba', WoodColors.tab, c),
  for (final c in WoodColors.tabOn) ('aba ativa', WoodColors.tabOnText, c),
  ('habilidades', SkillColors.text, SkillColors.board),
  ('ink/paper', Palette.ink, Palette.paper),
];

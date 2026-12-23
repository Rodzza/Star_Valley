import 'dart:math' as math;
import 'dart:ui';

/// Todas as cores do app ficam aqui, com os mesmos valores de `src/styles/tokens.ts` e `global.css`.
/// Nenhuma tela usa cor direta. O teste palette_test.dart falha se algum par texto/fundo ficar
/// abaixo de 4,5:1 (WCAG AA) ou se uma cor se afastar da versão web.
abstract final class Palette {
  static const bg = Color(0xFFA4DEFD); // céu
  static const onBg = Color(0xFF06342D);
  static const onBgMuted = Color(0xFF14493F);
  static const surface = Color(0xFFFFD889); // pergaminho dos painéis
  static const surfaceAlt = Color(0xFFFFEABB);
  static const text = Color(0xFF44220E);
  static const textMuted = Color(0xFF7A4A22);
  static const accent = Color(0xFF2E7D1F);
  static const onAccent = Color(0xFFFFFFFF);
  static const accentText = Color(0xFF2A6A1A); // verde como cor de TEXTO sobre o pergaminho
  static const warnBg = Color(0xFFFFF1C2);
  static const warnText = Color(0xFF5A3200);
  static const warnBorder = Color(0xFFE8B44A);

  static const wood = Color(0xFFB9602C);
  static const gold = Color(0xFFFFC93D);
  static const paper = Color(0xFFFFF4D2);
  static const ink = Color(0xFF002A22);
  static const tile = Color(0xFF3D120A);
  static const tileLabel = Color(0xFFF4D9A0);
  static const cream = Color(0xFFF8D286);
  static const tabLabel = Color(0xFFF4E6C4);
  static const white = Color(0xFFFFFFFF);
  static const focus = Color(0xFF0B5F94);

  static const skyTop = Color(0xFF55CEF0);
  static const skyBottom = Color(0xFFC9ECFB);
  static const hillFront = Color(0xFF207A2B);
  static const hillBack = Color(0xFF0C493D);

  static const posterGreen = [Color(0xFF9BE06A), Color(0xFF207A2B)];
  static const posterGold = [Color(0xFFFFE39E), Color(0xFFF29A3A)];

  static const bar = [Color(0xFF8CCF5A), Color(0xFF4C9A2A)];

  static const slot = Color(0xFFCDEEB5);
  static const slotBorder = Color(0x596B3417);
  static const favorite = Color(0xFFF4B400);
  static const favoriteBorder = Color(0xFFB07D00);
  static const birthday = Color(0xFFD6336C);
  static const festival = Color(0xFFE8A000);

  static const danger = Color(0xFFB3261E);
  static const disabledBg = Color(0xFFB9AD92);
  static const disabledText = Color(0xFF4A3A22);
  static const line = Color(0x14000000); // divisória fina das listas
  static const lineStrong = Color(0x3344220E);
  static const tabGroove = Color(0x1F44220E);
  static const softEdge = Color(0x0F000000);

  static const shadowBlue = Color(0x38145A8C);
  static const shadowBrown = Color(0x1F5A2D0C);
  static const shadowInk = Color(0x33002A22);
  static const shadowTile = Color(0x4D3D120A);
  static const shadowAccent = Color(0x592E7D1F);
  static const toast = Color(0xE0141414);

  /// Pares (texto, fundo) que precisam ter contraste mínimo de 4,5:1.
  static const textPairs = <(String, Color, Color)>[
    ('onBg/bg', onBg, bg),
    ('onBgMuted/bg', onBgMuted, bg),
    ('text/surface', text, surface),
    ('text/surfaceAlt', text, surfaceAlt),
    ('text/paper', text, paper),
    ('textMuted/surface', textMuted, surface),
    ('textMuted/surfaceAlt', textMuted, surfaceAlt),
    ('textMuted/paper', textMuted, paper),
    ('accentText/surface', accentText, surface),
    ('accentText/surfaceAlt', accentText, surfaceAlt),
    ('onAccent/accent', onAccent, accent),
    ('warnText/warnBg', warnText, warnBg),
    ('tileLabel/tile', tileLabel, tile),
    ('tabLabel/ink', tabLabel, ink),
    ('gold/ink', gold, ink),
    ('white/danger', white, danger),
    ('danger/surface', danger, surface),
    ('disabledText/disabledBg', disabledText, disabledBg),
  ];
}

/// Contraste WCAG entre duas cores opacas.
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'palette.dart';

/// Fontes e tamanhos da versão web (1rem = 16).
abstract final class AppText {
  static const _display = TextStyle(
    fontFamily: 'Fraunces',
    fontWeight: FontWeight.w700,
    letterSpacing: 0.2,
    color: Palette.text,
    leadingDistribution: TextLeadingDistribution.even,
  );

  static const body = TextStyle(
    fontFamily: 'Nunito',
    fontSize: 16,
    height: 1.55,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    color: Palette.text,
    leadingDistribution: TextLeadingDistribution.even,
  );
  static final bold = body.copyWith(fontWeight: FontWeight.w700);
  static final heavy = body.copyWith(fontWeight: FontWeight.w800);
  static final muted = body.copyWith(color: Palette.textMuted);
  static final small = muted.copyWith(fontSize: 13.1);
  static final link = heavy.copyWith(
    color: Palette.accentText,
    decoration: TextDecoration.underline,
    decorationColor: Palette.accentText,
  );

  static final h1 = _display.copyWith(fontSize: 29.6, height: 1.15);
  static final h2 = _display.copyWith(fontSize: 20.8, height: 1.55);
  static final cardTitle = _display.copyWith(fontSize: 17.9, height: 1.25);
  static final pageTitle = _display.copyWith(fontSize: 30.4, height: 1.15, color: Palette.onBg);
  static final section = _display.copyWith(fontSize: 26.4, height: 1.15, color: Palette.onBg);
}

/// Sombra com o mesmo desfoque do CSS (o `blurRadius` do Flutter usa outra escala).
BoxShadow cssShadow(double dy, double blur, Color color) =>
    BoxShadow(offset: Offset(0, dy), blurRadius: (blur * 0.866 - 0.87).clamp(0, 100), color: color);

final panelShadow = [cssShadow(10, 24, Palette.shadowBlue), cssShadow(2, 4, Palette.shadowBrown)];

final woodBorder = Border.all(color: Palette.wood, width: 2);

/// Barra de status transparente, com ícones claros ou escuros conforme o fundo.
SystemUiOverlayStyle systemBars({required bool darkBackground}) => SystemUiOverlayStyle(
  statusBarColor: const Color(0x00000000),
  statusBarIconBrightness: darkBackground ? Brightness.light : Brightness.dark,
  systemNavigationBarColor: const Color(0x00000000),
  systemNavigationBarIconBrightness: Brightness.light,
);

ThemeData appTheme() => ThemeData(
  useMaterial3: true,
  visualDensity: VisualDensity.standard,
  fontFamily: 'Nunito',
  colorScheme: ColorScheme.fromSeed(
    seedColor: Palette.accent,
    primary: Palette.accent,
    onPrimary: Palette.onAccent,
    surface: Palette.surface,
    onSurface: Palette.text,
  ),
  scaffoldBackgroundColor: Palette.bg,
  textSelectionTheme: const TextSelectionThemeData(
    cursorColor: Palette.accent,
    selectionColor: Color(0x552E7D1F),
    selectionHandleColor: Palette.accent,
  ),
);

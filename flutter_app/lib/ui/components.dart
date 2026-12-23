import 'package:material_ui/material_ui.dart';

import '../theme/palette.dart';
import '../theme/styles.dart';
import 'pixel_icon.dart';
import 'pressable.dart';

/// Painel de pergaminho com borda de madeira e sombra azulada.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.fromLTRB(18, 20, 18, 22),
    decoration: BoxDecoration(
      color: Palette.surface,
      border: woodBorder,
      borderRadius: BorderRadius.circular(22),
      boxShadow: panelShadow,
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
  );
}

enum AppButtonKind { primary, secondary, danger }

/// Botão grande: verde (principal), papel com borda de madeira (secundário) ou vermelho (apagar).
class AppButton extends StatelessWidget {
  const AppButton(this.label, {super.key, required this.onTap, this.kind = AppButtonKind.primary, this.minHeight = 54, this.fontSize = 16.8, this.padding = 22, this.semanticLabel});

  final String label;
  final VoidCallback? onTap;
  final AppButtonKind kind;
  final double minHeight;
  final double fontSize;
  final double padding;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final filled = kind != AppButtonKind.secondary;
    final enabled = onTap != null;
    final (background, foreground) = switch (kind) {
      _ when !enabled => (Palette.disabledBg, Palette.disabledText),
      AppButtonKind.primary => (Palette.accent, Palette.onAccent),
      AppButtonKind.secondary => (Palette.paper, Palette.text),
      AppButtonKind.danger => (Palette.danger, Palette.white),
    };
    return Pressable(
      onTap: onTap,
      label: semanticLabel,
      child: CustomPaint(
        foregroundPainter: filled && enabled ? const _InnerEdge(radius: 18) : null,
        child: Container(
          constraints: BoxConstraints(minHeight: minHeight),
          padding: EdgeInsets.symmetric(horizontal: padding, vertical: 6),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(18),
            border: filled ? null : woodBorder,
            boxShadow: filled && enabled ? [cssShadow(6, 14, Palette.shadowAccent)] : null,
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: AppText.heavy.copyWith(fontSize: fontSize, height: 1.2, color: foreground),
            ),
          ),
        ),
      ),
    );
  }
}

/// Filete escuro embaixo do botão, por dentro (o `inset 0 -3px 0` do CSS).
class _InnerEdge extends CustomPainter {
  const _InnerEdge({required this.radius});

  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final shape = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius));
    canvas.drawPath(
      Path.combine(PathOperation.difference, Path()..addRRect(shape), Path()..addRRect(shape.shift(const Offset(0, -3)))),
      Paint()..color = const Color(0x2E000000),
    );
  }

  @override
  bool shouldRepaint(_InnerEdge old) => old.radius != radius;
}

/// Opção em pílula. `selected` nulo = atalho simples, sem estado ligado/desligado; `onTap` nulo = apagada.
class AppChip extends StatelessWidget {
  const AppChip(this.label, {super.key, required this.onTap, this.selected, this.padding = 18, this.fontSize = 16});

  final String label;
  final VoidCallback? onTap;
  final bool? selected;
  final double padding;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final on = selected ?? false;
    return Pressable(
      onTap: onTap,
      selected: selected,
      child: Opacity(
        opacity: onTap == null ? 0.45 : 1,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: EdgeInsets.symmetric(horizontal: padding, vertical: 4),
          decoration: BoxDecoration(
            color: on ? Palette.accent : Palette.surfaceAlt,
            border: Border.all(color: on ? Palette.accent : Palette.wood, width: 2),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(label, textAlign: TextAlign.center, style: AppText.bold.copyWith(fontSize: fontSize, height: 1.25, color: on ? Palette.onAccent : Palette.text)),
          ),
        ),
      ),
    );
  }
}

class TextLink extends StatelessWidget {
  const TextLink(this.label, {super.key, required this.onTap, this.padding = const EdgeInsets.symmetric(vertical: 12)});

  final String label;
  final VoidCallback onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    child: Padding(padding: padding, child: Text(label, style: AppText.link)),
  );
}

class BackPill extends StatelessWidget {
  const BackPill({super.key, required this.onTap, this.text = 'Voltar'});

  final VoidCallback onTap;
  final String text;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    label: text,
    scale: 0.97,
    child: Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      decoration: BoxDecoration(
        color: Palette.paper,
        border: woodBorder,
        borderRadius: BorderRadius.circular(999),
        boxShadow: [cssShadow(4, 10, Palette.shadowBlue)],
      ),
      child: Text('← $text', style: AppText.heavy),
    ),
  );
}

/// Estrela de favorito: preenchida quando marcado.
class FavoriteButton extends StatelessWidget {
  const FavoriteButton({super.key, required this.on, required this.label, required this.onTap});

  final bool on;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    toggled: on,
    label: on ? 'Tirar $label dos salvos' : 'Salvar $label',
    child: Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: on ? Palette.favorite : Palette.paper,
        border: Border.all(color: on ? Palette.favoriteBorder : Palette.wood, width: 2),
      ),
      child: CustomPaint(size: const Size.square(22), painter: _StarPainter(on)),
    ),
  );
}

class _StarPainter extends CustomPainter {
  const _StarPainter(this.on);

  final bool on;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      const StarBorder(points: 5, innerRadiusRatio: 0.4).getOuterPath(Offset.zero & size),
      Paint()
        ..color = on ? Palette.white : Palette.text
        ..style = on ? PaintingStyle.fill : PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_StarPainter old) => old.on != on;
}

/// Aviso em destaque, com título em negrito.
class Notice extends StatelessWidget {
  const Notice({super.key, required this.title, required this.text});

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.symmetric(vertical: 12),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: Palette.warnBg,
      border: Border.all(color: Palette.warnBorder, width: 2),
      borderRadius: BorderRadius.circular(16),
      boxShadow: [cssShadow(4, 10, const Color(0x26145A8C))],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.heavy.copyWith(color: Palette.warnText)),
        const SizedBox(height: 2),
        RichBody(text, style: AppText.body.copyWith(color: Palette.warnText)),
      ],
    ),
  );
}

/// Moldura redonda com o fazendeiro em pixel art.
class Avatar extends StatelessWidget {
  const Avatar({super.key, this.size = 56, this.icon = 40});

  final double size;
  final double icon;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: Palette.cream,
      shape: BoxShape.circle,
      border: Border.all(color: Palette.white, width: 3),
      boxShadow: [cssShadow(4, 10, const Color(0x40002A22))],
    ),
    child: PixelIcon(PixelIconName.person, size: icon),
  );
}

/// Etiqueta branca com estrela, sobre as imagens do Início.
class Pill extends StatelessWidget {
  const Pill(this.label, {super.key, this.iconSize = 18});

  final String label;
  final double iconSize;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    decoration: BoxDecoration(
      color: Palette.white,
      borderRadius: BorderRadius.circular(999),
      boxShadow: [cssShadow(4, 10, Palette.shadowInk)],
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        PixelIcon(PixelIconName.star, size: iconSize),
        const SizedBox(width: 6),
        Flexible(
          child: Text(label, textAlign: TextAlign.center, style: AppText.heavy.copyWith(fontSize: 15.2, height: 1.2, color: Palette.onBg)),
        ),
      ],
    ),
  );
}

/// Campo de texto de papel com borda de madeira.
InputDecoration paperInput({String? hint, double radius = 10, EdgeInsets padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 10)}) {
  OutlineInputBorder border(Color c, double w) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(radius), borderSide: BorderSide(color: c, width: w));
  return InputDecoration(
    hintText: hint,
    hintStyle: AppText.bold.copyWith(color: Palette.textMuted),
    filled: true,
    fillColor: Palette.paper,
    isDense: true,
    counterText: '',
    contentPadding: padding,
    enabledBorder: border(Palette.wood, 2),
    focusedBorder: border(Palette.focus, 3),
  );
}

/// Texto corrido em que `**assim**` vira negrito.
class RichBody extends StatelessWidget {
  const RichBody(this.text, {super.key, this.note, this.style = AppText.body, this.align});

  final String text;

  /// Observação mais clara no fim do texto.
  final String? note;
  final TextStyle style;
  final TextAlign? align;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      style: style,
      children: [
        for (final (i, part) in text.split('**').indexed) TextSpan(text: part, style: i.isOdd ? const TextStyle(fontWeight: FontWeight.w800) : null),
        if (note != null) TextSpan(text: ' ($note)', style: const TextStyle(color: Palette.textMuted)),
      ],
    ),
    textAlign: align,
  );
}

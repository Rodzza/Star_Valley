import 'package:flutter/widgets.dart';

import '../theme/palette.dart';

/// Área tocável que encolhe um pouco ao toque, como na versão web (sem a onda do Material).
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.onTap, required this.child, this.scale = 0.98, this.label, this.selected, this.toggled, this.checked});

  final VoidCallback? onTap;
  final Widget child;
  final double scale;

  /// Texto do leitor de tela quando o conteúdo visível não basta.
  final String? label;
  final bool? selected;
  final bool? toggled;
  final bool? checked;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  bool _focused = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final still = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      label: widget.label,
      selected: widget.selected,
      toggled: widget.toggled,
      checked: widget.checked,
      excludeSemantics: widget.label != null,
      onTap: widget.onTap,
      child: FocusableActionDetector(
        enabled: enabled,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onTap?.call()),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: widget.onTap,
          onTapDown: enabled ? (_) => _set(true) : null,
          onTapUp: enabled ? (_) => _set(false) : null,
          onTapCancel: enabled ? () => _set(false) : null,
          child: AnimatedScale(
            scale: _down && !still ? widget.scale : 1,
            duration: const Duration(milliseconds: 120),
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(border: _focused ? Border.all(color: Palette.focus, width: 3) : null),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

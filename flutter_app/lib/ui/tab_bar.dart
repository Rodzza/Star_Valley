import 'package:flutter/widgets.dart';

import '../theme/palette.dart';
import '../theme/styles.dart';
import 'pressable.dart';
import 'ui_icon.dart';

enum AppTab {
  home('Início', UiIconName.home),
  explore('Explorar', UiIconName.search),
  saved('Salvos', UiIconName.bookmark),
  profile('Perfil', UiIconName.user);

  const AppTab(this.label, this.icon);

  final String label;
  final UiIconName icon;
}

/// Barra de navegação flutuante.
class ValleyTabBar extends StatelessWidget {
  const ValleyTabBar({super.key, required this.current, required this.onGo});

  final AppTab? current;
  final ValueChanged<AppTab> onGo;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: 'Navegação principal',
    child: Container(
      constraints: const BoxConstraints(maxWidth: 532),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        color: Palette.ink,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [cssShadow(12, 28, const Color(0x73002A22))],
      ),
      child: Row(
        children: [
          for (final (i, t) in AppTab.values.indexed) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(child: _Tab(t, t == current, () => onGo(t))),
          ],
        ],
      ),
    ),
  );
}

class _Tab extends StatelessWidget {
  const _Tab(this.tab, this.on, this.onTap);

  final AppTab tab;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = on ? Palette.gold : Palette.tabLabel;
    return Pressable(
      onTap: onTap,
      selected: on,
      scale: 0.95,
      child: Container(
        constraints: const BoxConstraints(minHeight: 57),
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(color: on ? const Color(0x1FFFFFFF) : null, borderRadius: BorderRadius.circular(22)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            UiIcon(tab.icon, color: color),
            const SizedBox(height: 3),
            Text(tab.label, maxLines: 1, style: AppText.bold.copyWith(fontSize: 11.8, color: color)),
          ],
        ),
      ),
    );
  }
}

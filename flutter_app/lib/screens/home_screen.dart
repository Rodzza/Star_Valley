import 'package:material_ui/material_ui.dart';

import '../data/features.dart';
import '../state/app_state.dart';
import '../theme/palette.dart';
import '../theme/styles.dart';
import '../ui/art_image.dart';
import '../ui/components.dart';
import '../ui/feature_list.dart';
import '../ui/pressable.dart';
import '../ui/ui_icon.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onOpen});

  final ValueChanged<Feature> onOpen;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Welcome(state.farmLabel),
        _SearchField(_query),
        ListenableBuilder(
          listenable: _query,
          builder: (_, _) => _query.text.trim().isEmpty ? _browse(state) : _results(_query.text.trim()),
        ),
      ],
    );
  }

  Widget _results(String query) {
    final found = searchFeatures(query);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Resultados'),
        if (found.isNotEmpty)
          FeatureList(features: found, onOpen: widget.onOpen)
        else
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(color: Palette.paper, borderRadius: BorderRadius.circular(16)),
            child: Text('Nenhuma função com “$query”. Tente outra palavra.', style: AppText.bold),
          ),
      ],
    );
  }

  Widget _browse(AppState state) {
    final shortcuts = shortcutsFor(state.interests);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (shortcuts.isNotEmpty) ...[
          const SectionTitle('Seus atalhos'),
          _ShortcutGrid(shortcuts, widget.onOpen),
        ],
        const SizedBox(height: 18),
        for (var row = 0; row < homeTiles.length; row += 4)
          Padding(
            padding: EdgeInsets.only(top: row == 0 ? 0 : 10),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = row; i < row + 4; i++) ...[
                    if (i > row) const SizedBox(width: 10),
                    Expanded(child: _Tile(homeTiles[i].$1, homeTiles[i].$2, () => widget.onOpen(homeTiles[i].$3))),
                  ],
                ],
              ),
            ),
          ),
        const SizedBox(height: 4),
        const SectionTitle('Coleções'),
        _Hero(onTap: () => widget.onOpen(Feature.saveProgress)),
        const SectionTitle('Mais ferramentas'),
        Row(
          children: [
            Expanded(child: _Poster('Plantio', 'verao', Palette.posterGreen, () => widget.onOpen(Feature.cropPlanner))),
            const SizedBox(width: 12),
            Expanded(child: _Poster('Presente certo', 'primavera', Palette.posterGold, () => widget.onOpen(Feature.giftFinder))),
          ],
        ),
      ],
    );
  }
}

/// Título de seção sobre o céu.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 10),
    child: Semantics(header: true, child: Text(text, style: AppText.section)),
  );
}

class _Welcome extends StatelessWidget {
  const _Welcome(this.farm);

  final String farm;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6, bottom: 14),
    child: Row(
      children: [
        const Avatar(),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Bem-vindo!',
                  style: AppText.section.copyWith(fontSize: MediaQuery.sizeOf(context).width >= 380 ? 28.8 : 26.4, height: 1.1),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                farm.toUpperCase(),
                semanticsLabel: farm,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.heavy.copyWith(fontSize: 12.8, letterSpacing: 0.77, color: Palette.onBgMuted),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _SearchField extends StatefulWidget {
  const _SearchField(this.controller);

  final TextEditingController controller;

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  final _focus = FocusNode();

  TextEditingController get controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 54),
    padding: const EdgeInsets.only(left: 7, right: 6),
    decoration: BoxDecoration(
      color: Palette.cream,
      borderRadius: BorderRadius.circular(999),
      boxShadow: _focus.hasFocus
          ? const [BoxShadow(color: Palette.focus, spreadRadius: 3)]
          : [cssShadow(4, 12, const Color(0x2E002A22))],
    ),
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: const BoxDecoration(color: Palette.ink, shape: BoxShape.circle),
          child: const UiIcon(UiIconName.search, size: 20, color: Palette.cream),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Semantics(
            label: 'Buscar uma função',
            child: TextField(
              controller: controller,
              focusNode: _focus,
              textInputAction: TextInputAction.search,
              onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
              style: AppText.bold,
              decoration: InputDecoration.collapsed(
                hintText: 'Buscar uma função…',
                hintStyle: AppText.bold.copyWith(color: Palette.textMuted),
              ),
            ),
          ),
        ),
        ListenableBuilder(
          listenable: controller,
          builder: (_, _) => controller.text.isEmpty
              ? const SizedBox(width: 10)
              : Pressable(
                  onTap: controller.clear,
                  label: 'Limpar busca',
                  child: SizedBox.square(dimension: 44, child: Center(child: Text('×', style: AppText.heavy.copyWith(fontSize: 24, height: 1)))),
                ),
        ),
      ],
    ),
  );
}

/// Atalhos em três colunas iguais. O nome longo quebra em duas linhas, só entre palavras.
class _ShortcutGrid extends StatelessWidget {
  const _ShortcutGrid(this.shortcuts, this.onOpen);

  final List<Feature> shortcuts;
  final ValueChanged<Feature> onOpen;

  static const _columns = 3;
  static const _gap = 8.0;
  static const _padding = 6.0;
  static const _border = 2.0;
  static const _fontSize = 13.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final column = (constraints.maxWidth - _gap * (_columns - 1)) / _columns;
      final fontSize = _fittingSize(context, column - 2 * (_padding + _border));
      return Column(
        children: [
          for (var row = 0; row < shortcuts.length; row += _columns)
            Padding(
              padding: EdgeInsets.only(top: row == 0 ? 0 : _gap),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = row; i < row + _columns; i++) ...[
                      if (i > row) const SizedBox(width: _gap),
                      Expanded(
                        child: i < shortcuts.length
                            ? AppChip(shortcuts[i].title, padding: _padding, fontSize: fontSize, onTap: () => onOpen(shortcuts[i]))
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );

  /// Com a fonte do sistema grande, todos os nomes encolhem juntos até a maior palavra caber na coluna.
  double _fittingSize(BuildContext context, double width) {
    var longest = 0.0;
    for (final f in shortcuts) {
      final painter = TextPainter(
        text: TextSpan(text: f.title, style: AppText.bold.copyWith(fontSize: _fontSize)),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      if (painter.minIntrinsicWidth > longest) longest = painter.minIntrinsicWidth;
      painter.dispose();
    }
    return longest > width ? _fontSize * width / longest * 0.98 : _fontSize;
  }
}

class _Tile extends StatelessWidget {
  const _Tile(this.label, this.art, this.onTap);

  final String label;
  final String art;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    scale: 0.96,
    child: Container(
      constraints: const BoxConstraints(minHeight: 100),
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 9),
      decoration: BoxDecoration(
        color: Palette.tile,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [cssShadow(5, 12, Palette.shadowTile)],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ArtImage(art, height: 56, maxWidth: 70),
          const SizedBox(height: 6),
          // Com a fonte do sistema grande, o rótulo encolhe em vez de cortar.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label, maxLines: 1, style: AppText.bold.copyWith(fontSize: 11.8, height: 1.1, color: Palette.tileLabel)),
          ),
        ],
      ),
    ),
  );
}

class _Hero extends StatelessWidget {
  const _Hero({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    scale: 0.99,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: Palette.tile,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [cssShadow(8, 20, const Color(0x47002A22))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: AspectRatio(
          aspectRatio: 16 / 10,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset('assets/hero-farm.jpg', fit: BoxFit.cover, excludeFromSemantics: true),
              const Positioned(left: 14, right: 14, bottom: 14, child: Align(alignment: Alignment.centerLeft, heightFactor: 1, child: Pill('Perfeição pelo save'))),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Poster extends StatelessWidget {
  const _Poster(this.label, this.art, this.colors, this.onTap);

  final String label;
  final String art;
  final List<Color> colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    child: Container(
      height: 176,
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: const Alignment(-0.32, -1.18), end: const Alignment(0.32, 1.18), colors: colors),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [cssShadow(8, 20, const Color(0x40002A22))],
      ),
      child: Stack(
        children: [
          Positioned(
            top: 22,
            left: 10,
            right: 10,
            child: Center(child: ArtImage(art, height: 104, maxWidth: 150, shadowOffset: 4, shadowBlur: 3, shadowOpacity: 0.3)),
          ),
          Positioned(left: 10, right: 10, bottom: 10, child: Pill(label, iconSize: 16)),
        ],
      ),
    ),
  );
}

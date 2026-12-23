import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../data/calendar.dart';
import '../data/gifts.dart';
import '../data/villagers.dart';
import '../state/app_state.dart';
import '../state/portrait_image.dart';
import '../theme/game_colors.dart';
import '../theme/palette.dart';
import '../theme/styles.dart';
import '../ui/cards.dart';
import '../ui/components.dart';
import '../ui/item_tile.dart';
import '../ui/portrait.dart';
import '../ui/pressable.dart';

enum _Section {
  gifts('Presentes', 20),
  schedule('Horários', 20, soon: true),
  events('Eventos\nde Coração', 26, soon: true),
  marriage('Casamento', 23, soon: true),
  quests('Missões', 18, soon: true);

  const _Section(this.label, this.width, {this.soon = false});

  final String label;

  /// Fatia da barra; a seção aberta ganha um pouco mais.
  final int width;
  final bool soon;
}

/// Painel do morador, em tela cheia, no cenário da região onde ele vive.
class VillagerScreen extends StatefulWidget {
  const VillagerScreen({super.key, required this.villager, required this.onBack, required this.onVillager, required this.onItem});

  final Villager villager;
  final VoidCallback onBack;
  final ValueChanged<String> onVillager;
  final ValueChanged<String> onItem;

  @override
  State<VillagerScreen> createState() => _VillagerScreenState();
}

class _VillagerScreenState extends State<VillagerScreen> {
  _Section _section = _Section.gifts;

  /// Imagem escolhida e a cor do fundo dela, que pinta o painel.
  Uint8List? _photo;
  Color? _photoColor;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final photo = AppScope.of(context).portraits[villagerSlug(widget.villager.name)];
    if (identical(photo, _photo)) return;
    _photo = photo;
    if (photo == null) {
      _photoColor = null;
    } else {
      _readColor(photo);
    }
  }

  Future<void> _readColor(Uint8List photo) async {
    final color = await portraitBackground(photo);
    if (mounted && identical(photo, _photo)) setState(() => _photoColor = color);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final v = widget.villager;
    final name = displayName(v.name);
    final gifts = state.data.gifts.of(v.name);
    final scene = Scene.of(v.location);
    final color = _photoColor;
    final tone = color == null ? scene.tone : (isDarkBackground(color) ? PanelTone.dark : PanelTone.light);
    final loved = gifts?.tastes[Taste.love] ?? const <GiftEntry>[];
    final screen = MediaQuery.sizeOf(context);
    final width = math.min(screen.width, 560.0);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: systemBars(darkBackground: tone == PanelTone.dark),
      child: Container(
        constraints: BoxConstraints(minHeight: screen.height),
        padding: EdgeInsets.only(bottom: 112 + MediaQuery.paddingOf(context).bottom),
        decoration: BoxDecoration(gradient: color == null ? scene.gradient : photoGradient(color)),
        child: Center(
          heightFactor: 1,
          child: SizedBox(
            width: width,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(
                  villager: v,
                  width: width,
                  onBack: widget.onBack,
                  favorite: FavoriteButton(on: state.favoriteVillagers.contains(v.name), label: name, onTap: () => state.toggleVillager(v.name)),
                ),
                _Stage(name: v.name, photo: _photo, loved: loved.take(6).toList(), tone: tone, width: width, onItem: widget.onItem),
                if (loved.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                    child: Text(
                      'Ainda não temos os presentes favoritos de $name.',
                      textAlign: TextAlign.center,
                      style: AppText.bold.copyWith(color: tone.label, shadows: _halo(tone)),
                    ),
                  ),
                const SizedBox(height: 14),
                _About(v, tone: tone, onVillager: widget.onVillager),
                const SizedBox(height: 20),
                _SectionBar(value: _section, width: width, onChanged: (s) => setState(() => _section = s)),
                const SizedBox(height: 14),
                _panel(name, gifts),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _panel(String name, VillagerGifts? gifts) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: Palette.paper, border: woodBorder, borderRadius: BorderRadius.circular(18), boxShadow: panelShadow),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_section.soon)
          RichBody(
            '**Em breve.** Esta seção ainda está sendo preparada.',
            align: TextAlign.center,
            style: AppText.muted.copyWith(fontStyle: FontStyle.italic),
          )
        else if (gifts == null)
          Text('Ainda não temos os gostos de presente deste personagem.', style: AppText.muted)
        else
          _Tastes(name: name, gifts: gifts, onItem: widget.onItem),
        _PortraitPicker(villager: widget.villager.name, hasPhoto: _photo != null),
        Paragraph.small('Fonte: Stardew Valley Wiki (CC BY-SA). Nomes de itens traduzidos sem conferência no jogo.'),
      ],
    ),
  );
}

List<Shadow> _halo(PanelTone tone) => [
  Shadow(color: tone.labelShadow, blurRadius: 2),
  Shadow(color: tone.labelShadow, blurRadius: 2, offset: const Offset(0, 1)),
  Shadow(color: tone.labelShadow, blurRadius: 7),
];

class _Header extends StatelessWidget {
  const _Header({required this.villager, required this.width, required this.onBack, required this.favorite});

  final Villager villager;
  final double width;
  final VoidCallback onBack;
  final Widget favorite;

  static const _seasonArt = {Season.spring: 'primavera', Season.summer: 'verao', Season.fall: 'outono', Season.winter: 'inverno'};

  @override
  Widget build(BuildContext context) {
    final icon = (width * 0.11).clamp(40.0, 56.0);
    final style = AppText.cardTitle.copyWith(fontSize: (width * 0.046).clamp(16.8, 24.8), height: 1.1, color: WoodColors.topText);
    Widget art(String file) => Image.asset(
      'assets/icons/$file.png',
      width: icon,
      height: icon,
      cacheWidth: (icon * MediaQuery.devicePixelRatioOf(context)).round(),
      fit: BoxFit.contain,
      excludeFromSemantics: true,
    );
    // A estrela fica metade na placa e metade no cenário.
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        AnnotatedRegion<SystemUiOverlayStyle>(
          value: systemBars(darkBackground: true),
          child: Container(
            margin: const EdgeInsets.only(bottom: 24),
            padding: EdgeInsets.fromLTRB(2, math.max(12, MediaQuery.paddingOf(context).top), 12, 12),
            decoration: const BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: WoodColors.top),
              boxShadow: [BoxShadow(color: WoodColors.drop, offset: Offset(0, 4))],
            ),
            child: Row(
              children: [
                Pressable(
                  onTap: onBack,
                  label: 'Voltar',
                  child: SizedBox(
                    width: 34,
                    height: 48,
                    child: Center(
                      child: Text(
                        '‹',
                        textScaler: TextScaler.noScaling,
                        style: AppText.body.copyWith(fontSize: 32, height: 1, color: WoodColors.topText),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Row(
                    spacing: 8,
                    children: [
                      art('casa'),
                      Expanded(child: Text('Mora: ${AppScope.of(context).data.catalog.locationLabel(villager.location)}', style: style)),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: Text('Aniversário: ${villager.season.label} ${villager.day}', textAlign: TextAlign.right, style: style),
                      ),
                      art(_seasonArt[villager.season]!),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        favorite,
      ],
    );
  }
}

/// Retrato no meio, presentes amados dos dois lados e a placa com o nome.
class _Stage extends StatelessWidget {
  const _Stage({required this.name, required this.photo, required this.loved, required this.tone, required this.width, required this.onItem});

  final String name;
  final Uint8List? photo;
  final List<GiftEntry> loved;
  final PanelTone tone;
  final double width;
  final ValueChanged<String> onItem;

  @override
  Widget build(BuildContext context) {
    final photo = this.photo;
    final frame = ItemFrameStyle((width * 0.22).clamp(76.0, 104.0), (width * 0.1).clamp(35.2, 51.2), tone);
    final nameStyle = AppText.cardTitle.copyWith(fontSize: (width * 0.038).clamp(13.6, 17.6), height: 1.15, color: tone.label, shadows: _halo(tone));
    Widget column(int side) => Column(
      spacing: (width * 0.02).clamp(6.0, 14.0),
      children: [
        for (final (i, e) in loved.indexed)
          if (i % 2 == side)
            SizedBox(
              width: (width * 0.25).clamp(84.0, 118.0),
              child: ItemTile(e, frame: frame, nameStyle: nameStyle, onTap: () => onItem(e.name)),
            ),
      ],
    );
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: (width * 1.2).clamp(460.0, 640.0) - 24),
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Positioned.fill(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                widthFactor: 0.56,
                heightFactor: 0.94,
                child: ExcludeSemantics(
                  child: photo == null
                      ? _initial()
                      : Image.memory(
                          photo,
                          fit: BoxFit.contain,
                          alignment: Alignment.bottomCenter,
                          gaplessPlayback: true,
                          errorBuilder: (_, _, _) => _initial(),
                        ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 64),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [column(0), column(1)],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 10,
            child: Center(
              child: _Plaque(displayName(name), tone: tone, width: width),
            ),
          ),
        ],
      ),
    );
  }

  Widget _initial() => LayoutBuilder(
    builder: (_, box) => ClipRRect(
      borderRadius: BorderRadius.vertical(top: Radius.elliptical(box.maxWidth * 0.48, box.maxHeight * 0.3), bottom: const Radius.circular(14)),
      child: PortraitInitial(name, fontSize: (width * 0.3).clamp(80.0, 144.0)),
    ),
  );
}

/// Placa de seis lados com o nome.
class _Plaque extends StatelessWidget {
  const _Plaque(this.name, {required this.tone, required this.width});

  final String name;
  final PanelTone tone;
  final double width;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: width * 0.78),
    child: CustomPaint(
      painter: _PlaquePainter(tone),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 8),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Semantics(
            header: true,
            label: name,
            excludeSemantics: true,
            child: Text(
              name.toUpperCase(),
              maxLines: 1,
              style: AppText.h1.copyWith(
                fontWeight: FontWeight.w800,
                fontSize: (width * 0.07).clamp(22.4, 33.6),
                height: 1.55,
                letterSpacing: 0.5,
                color: tone.plaqueText,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _PlaquePainter extends CustomPainter {
  const _PlaquePainter(this.tone);

  final PanelTone tone;

  @override
  void paint(Canvas canvas, Size size) {
    final Size(:width, :height) = size;
    final shape = Path()
      ..addPolygon([
        const Offset(16, 0),
        Offset(width - 16, 0),
        Offset(width, height / 2),
        Offset(width - 16, height),
        Offset(16, height),
        Offset(0, height / 2),
      ], true);
    canvas
      ..drawPath(shape.shift(const Offset(0, 4)), Paint()..color = WoodColors.plaqueShadow)
      ..drawPath(
        shape,
        Paint()
          ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: tone.plaque).createShader(Offset.zero & size),
      );
  }

  @override
  bool shouldRepaint(_PlaquePainter old) => old.tone != tone;
}

/// Texto "Sobre": a descrição escrita à mão ou um texto montado só com os dados.
class _About extends StatefulWidget {
  const _About(this.villager, {required this.tone, required this.onVillager});

  final Villager villager;
  final PanelTone tone;
  final ValueChanged<String> onVillager;

  @override
  State<_About> createState() => _AboutState();
}

class _AboutState extends State<_About> {
  final Map<String, TapGestureRecognizer> _taps = {};

  @override
  void dispose() {
    for (final t in _taps.values) {
      t.dispose();
    }
    super.dispose();
  }

  /// Nome que leva ao painel do morador, quando ele existe na lista.
  TextSpan _name(String name) => AppScope.of(context).data.villager(name) == null
      ? TextSpan(text: displayName(name))
      : TextSpan(
          text: displayName(name),
          style: const TextStyle(fontWeight: FontWeight.w800, decoration: TextDecoration.underline),
          recognizer: _taps.putIfAbsent(name, () => TapGestureRecognizer()..onTap = () => widget.onVillager(name)),
        );

  List<TextSpan> _relatives(String title, List<Relative> list) => [
    if (list.isNotEmpty) TextSpan(text: ' $title: '),
    for (final (i, r) in list.indexed) ...[
      if (i > 0) const TextSpan(text: ', '),
      _name(r.name),
      if (r.role case final role?) TextSpan(text: ' (${AppScope.of(context).data.catalog.roleLabel(role).toLowerCase()})'),
    ],
    if (list.isNotEmpty) const TextSpan(text: '.'),
  ];

  @override
  Widget build(BuildContext context) {
    final v = widget.villager;
    final tone = widget.tone;
    final catalog = AppScope.of(context).data.catalog;
    final romance = switch (v.romance) {
      Romance.bachelor => 'É um dos candidatos a casamento.',
      Romance.bachelorette => 'É uma das candidatas a casamento.',
      null => 'Não é candidato a casamento.',
    };
    final bio = catalog.bios[v.name];
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: tone.box),
        border: Border.all(color: tone.boxBorder, width: 5),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [BoxShadow(color: WoodColors.drop, offset: Offset(0, 6))],
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 15),
        decoration: BoxDecoration(
          border: Border.all(color: tone.boxEdge, width: 3),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Text.rich(
          TextSpan(
            style: AppText.body.copyWith(fontSize: 16.3, height: 1.5, color: tone.boxText),
            children: bio != null
                ? [TextSpan(text: bio)]
                : [
                    TextSpan(
                      text: '${displayName(v.name)} mora em ${catalog.addressLabel(v.address)}, ${catalog.locationLabel(v.location)}. $romance',
                    ),
                    ..._relatives('Família', v.family),
                    ..._relatives('Amigos próximos', v.friends),
                  ],
          ),
        ),
      ),
    );
  }
}

class _SectionBar extends StatelessWidget {
  const _SectionBar({required this.value, required this.width, required this.onChanged});

  final _Section value;
  final double width;
  final ValueChanged<_Section> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 8),
    padding: const EdgeInsets.fromLTRB(5, 0, 5, 5),
    decoration: BoxDecoration(
      gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: WoodColors.tabs),
      border: Border.all(color: WoodColors.tabsBorder, width: 3),
      borderRadius: BorderRadius.circular(999),
      boxShadow: const [BoxShadow(color: Color(0x4D000000), offset: Offset(0, 4))],
    ),
    child: Row(
      spacing: 2,
      children: [for (final s in _Section.values) Expanded(flex: s == value ? s.width + 7 : s.width, child: _tab(s))],
    ),
  );

  Widget _tab(_Section s) {
    final on = s == value;
    return Pressable(
      onTap: () => onChanged(s),
      selected: on,
      label: '${s.label.replaceAll('\n', ' ')}${s.soon ? ', em breve' : ''}',
      child: Column(
        children: [
          SizedBox(
            height: 16,
            child: Icon(s.soon ? Icons.lock : Icons.star, size: s.soon ? 13 : 17, color: on ? WoodColors.tabStar : WoodColors.tab),
          ),
          Container(
            height: 46,
            alignment: Alignment.center,
            padding: EdgeInsets.symmetric(horizontal: on ? 6 : 1),
            decoration: on
                ? BoxDecoration(
                    gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: WoodColors.tabOn),
                    border: Border.all(color: WoodColors.tabOnEdge, width: 2),
                    borderRadius: BorderRadius.circular(999),
                  )
                : null,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                s.label,
                textAlign: TextAlign.center,
                style: AppText.cardTitle.copyWith(
                  fontSize: (width * 0.0295).clamp(10.6, 15.2),
                  height: 1.05,
                  color: on ? WoodColors.tabOnText : WoodColors.tab,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Presentes separados por gosto.
class _Tastes extends StatefulWidget {
  const _Tastes({required this.name, required this.gifts, required this.onItem});

  final String name;
  final VillagerGifts gifts;
  final ValueChanged<String> onItem;

  @override
  State<_Tastes> createState() => _TastesState();
}

class _TastesState extends State<_Tastes> {
  Taste _taste = Taste.love;

  @override
  Widget build(BuildContext context) {
    final items = widget.gifts.tastes[_taste]!;
    final groups = widget.gifts.groups[_taste]!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(color: Palette.tabGroove, borderRadius: BorderRadius.circular(999)),
          child: Row(
            spacing: 6,
            children: [
              for (final t in Taste.values)
                Expanded(
                  child: Pressable(
                    onTap: () => setState(() => _taste = t),
                    label: t.label,
                    selected: t == _taste,
                    child: Container(
                      height: 44,
                      alignment: Alignment.center,
                      decoration: t == _taste
                          ? BoxDecoration(
                              color: Palette.white,
                              borderRadius: BorderRadius.circular(999),
                              boxShadow: [cssShadow(2, 6, const Color(0x33000000))],
                            )
                          : null,
                      child: Text(t.emoji, textScaler: TextScaler.noScaling, style: AppText.body.copyWith(fontSize: 20.8, height: 1.15)),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(_taste.label, style: AppText.heavy),
        const SizedBox(height: 4),
        if (items.isEmpty && groups.isEmpty)
          Text('Nada específico nesta lista.', style: AppText.muted)
        else
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: AutoGrid(minTile: 78, gap: 8, runGap: 12, children: [for (final e in items) ItemTile(e, onTap: () => widget.onItem(e.name))]),
          ),
        if (groups.isNotEmpty) Paragraph.small('Também: ${groups.join(', ')}'),
        if (_taste == Taste.love) Paragraph.small('Itens que todos amam também agradam ${widget.name}, salvo exceções.'),
      ],
    );
  }
}

/// Escolher uma imagem da galeria para o retrato deste morador (fica só no aparelho).
class _PortraitPicker extends StatefulWidget {
  const _PortraitPicker({required this.villager, required this.hasPhoto});

  final String villager;
  final bool hasPhoto;

  @override
  State<_PortraitPicker> createState() => _PortraitPickerState();
}

class _PortraitPickerState extends State<_PortraitPicker> {
  bool _busy = false;
  String _message = '';

  Future<void> _run(Future<String> Function(AppState state) action) async {
    final state = AppScope.of(context);
    setState(() {
      _busy = true;
      _message = '';
    });
    String message;
    try {
      message = await action(state);
    } on PortraitException catch (e) {
      message = e.message;
    } catch (_) {
      message = 'Não foi possível salvar a imagem.';
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _message = message;
      });
    }
  }

  Future<String> _pick(AppState state) async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: portraitMaxSide, maxHeight: portraitMaxSide);
    if (file == null) return '';
    await state.setPortrait(widget.villager, await file.readAsBytes());
    return 'Imagem salva neste celular.';
  }

  Future<String> _remove(AppState state) async {
    await state.removePortrait(widget.villager);
    return 'Imagem removida.';
  }

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 14),
    padding: const EdgeInsets.only(top: 22),
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: Palette.wood)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppButton(
          _busy
              ? 'Salvando…'
              : widget.hasPhoto
              ? '🖼️ Trocar imagem'
              : '🖼️ Usar uma imagem minha para ${displayName(widget.villager)}',
          onTap: _busy ? null : () => _run(_pick),
        ),
        if (widget.hasPhoto && !_busy)
          Align(
            alignment: Alignment.centerLeft,
            child: TextLink('Remover', onTap: () => _run(_remove)),
          )
        else
          const SizedBox(height: 10),
        Paragraph.small('A imagem fica só no seu celular e não é enviada para lugar nenhum.'),
        if (_message.isNotEmpty) Semantics(liveRegion: true, child: Paragraph(_message, style: AppText.body.copyWith(fontSize: 13.1))),
      ],
    ),
  );
}

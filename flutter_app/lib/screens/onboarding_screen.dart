import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/calendar.dart';
import '../data/features.dart';
import '../data/villagers.dart';
import '../state/app_state.dart';
import '../theme/palette.dart';
import '../theme/styles.dart';
import '../ui/art_image.dart';
import '../ui/components.dart';
import '../ui/pressable.dart';
import '../ui/tab_bar.dart';
import '../ui/ui_icon.dart';
import 'calendar_screen.dart';

/// Boas-vindas em 5 telas: apresentação, fazenda e dia, interesses, o dia no jogo, onde fica cada coisa.
/// A tela do assistente flutuante da versão web volta quando ele existir em Flutter.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onFinish});

  final VoidCallback onFinish;

  @override
  State<OnboardingScreen> createState() => OnboardingScreenState();
}

class OnboardingScreenState extends State<OnboardingScreen> {
  static const _steps = 5;

  int _step = 0;
  late final AppState _state;
  late final TextEditingController _farm;
  late final TextEditingController _dayText;
  late List<Interest> _interests;
  late GameDay _day;
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    _state = AppScope.of(context);
    _farm = TextEditingController(text: _state.farmName);
    _interests = List.of(_state.interests);
    _day = _state.day;
    _dayText = TextEditingController(text: '${_day.day}');
  }

  @override
  void dispose() {
    _farm.dispose();
    _dayText.dispose();
    super.dispose();
  }

  /// Voltar do Android: volta uma tela. Devolve false na primeira.
  bool back() {
    if (_step == 0) return false;
    _goTo(_step - 1);
    return true;
  }

  void _goTo(int step) {
    FocusManager.instance.primaryFocus?.unfocus();
    _dayText.text = '${_day.day}';
    setState(() => _step = step);
  }

  void _finish() {
    _state.finishIntro(farmName: _farm.text, interests: _interests, day: _day);
    widget.onFinish();
  }

  void _setDay(GameDay d) => setState(() {
    _day = d;
    _dayText.text = '${d.day}';
  });

  void _typeDay(String text) {
    final n = int.tryParse(text);
    if (n == null) return; // campo vazio enquanto a pessoa digita: mantém o último dia válido
    final day = n.clamp(1, daysInSeason);
    setState(() => _day = GameDay(_day.season, day));
    if (day != n) _dayText.value = TextEditingValue(text: '$day', selection: TextSelection.collapsed(offset: '$day'.length));
  }

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(16, math.max(16, inset.top) + 12, 16, inset.bottom + 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 528),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _top(),
              const SizedBox(height: 12),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Palette.surface,
                    border: woodBorder,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: panelShadow,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _FadeIn(key: ValueKey(_step), child: _page())),
                      // Com a fonte do sistema muito grande, os botões não podem tomar o lugar do conteúdo.
                      Padding(padding: const EdgeInsets.fromLTRB(18, 10, 18, 18), child: MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3, child: _actions())),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _page() => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: switch (_step) {
        0 => _welcome(),
        1 => _farmAndDay(),
        2 => _interestList(),
        3 => _yourDay(),
        _ => _tour(),
      },
    ),
  );

  Widget _top() => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 50),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Semantics(
          label: 'Passo ${_step + 1} de $_steps',
          child: Row(
            spacing: 6,
            children: [
              for (var i = 0; i < _steps; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: i == _step ? 22 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: i == _step ? Palette.accent : (i < _step ? Palette.accent.withValues(alpha: 0.55) : const Color(0x2E000000)),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
            ],
          ),
        ),
        if (_step < _steps - 1) TextLink('Pular', onTap: _finish, padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12)),
      ],
    ),
  );

  Widget _title(String text) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Semantics(header: true, child: Text(text, style: AppText.h1)),
  );

  static final _lead = AppText.body.copyWith(fontSize: 16.3);

  List<Widget> _welcome() => [
    Container(
      foregroundDecoration: BoxDecoration(border: Border.all(color: Palette.wood, width: 3), borderRadius: BorderRadius.circular(14)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: AspectRatio(aspectRatio: 16 / 9, child: Image.asset('assets/hero-farm.jpg', fit: BoxFit.cover, excludeFromSemantics: true)),
      ),
    ),
    _title('Seu caderno do vale'),
    Text('Tudo o que você consulta no meio do jogo, num lugar só e em português.', style: _lead),
    const _Point('moradores', 'O presente certo para cada morador e os aniversários do dia'),
    const _Point('casa', 'O que plantar para lucrar mais, receitas, animais e construções'),
    const _Point('estacoes', 'Os festivais e o que vem pela frente no seu jogo'),
    Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text('Gratuito, sem anúncios. App de fã, não oficial e não endossado pela ConcernedApe.', style: AppText.small),
    ),
  ];

  List<Widget> _farmAndDay() => [
    _title('Sua fazenda'),
    Text('Com o dia do jogo, o app mostra festivais, aniversários e o que plantar na data certa.', style: _lead),
    Text('Nome da fazenda (opcional)', style: AppText.bold),
    Semantics(
      label: 'Nome da fazenda',
      child: TextField(
        controller: _farm,
        maxLength: 40,
        textCapitalization: TextCapitalization.words,
        onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        style: AppText.bold,
        decoration: paperInput(hint: 'Ex.: Fazenda Girassol'),
      ),
    ),
    Padding(padding: const EdgeInsets.only(top: 6), child: Text('Que dia é no seu jogo?', style: AppText.bold)),
    const SizedBox.shrink(),
    Row(
      spacing: 8,
      children: [
        for (final s in Season.values)
          Expanded(child: _SeasonTile(s, on: _day.season == s, onTap: () => _setDay(GameDay(s, _day.day)))),
      ],
    ),
    const SizedBox(height: 2),
    Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 10,
      children: [
        SizedBox(
          width: 56,
          child: AppButton('−', semanticLabel: 'Dia anterior', minHeight: 48, fontSize: 24, padding: 0, onTap: () => _setDay(_day.previous)),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Dia', style: AppText.small),
            const SizedBox(height: 2),
            SizedBox(
              width: 84,
              child: Semantics(
                label: 'Dia',
                child: TextField(
                  controller: _dayText,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(2)],
                  onChanged: _typeDay,
                  onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
                  style: AppText.heavy.copyWith(fontSize: 19.2, height: 1.4, color: Palette.ink),
                  decoration: paperInput(radius: 12),
                ),
              ),
            ),
          ],
        ),
        SizedBox(
          width: 56,
          child: AppButton('+', semanticLabel: 'Próximo dia', minHeight: 48, fontSize: 24, padding: 0, onTap: () => _setDay(_day.next)),
        ),
      ],
    ),
    Text('Ainda não começou? Deixe Primavera, dia 1. Dá para mudar depois.', style: AppText.small),
  ];

  List<Widget> _interestList() => [
    _title('O que te interessa?'),
    Text('Escolha quantos quiser. Eles viram atalhos no Início.', style: _lead),
    Column(
      spacing: 8,
      children: [
        for (final i in Interest.values)
          _InterestOption(
            i,
            on: _interests.contains(i),
            onTap: () => setState(() => _interests.contains(i) ? _interests.remove(i) : _interests.add(i)),
          ),
      ],
    ),
  ];

  List<Widget> _yourDay() {
    final villagers = _state.data.villagers;
    final farm = _farm.text.trim();
    return [
      if (farm.isNotEmpty) Text(farm.toUpperCase(), semanticsLabel: farm, style: AppText.heavy.copyWith(fontSize: 12.8, letterSpacing: 0.77)),
      _title('Seu dia no vale'),
      Text('O app parte do dia que você marcou e avisa o que está chegando.', style: _lead),
      const SizedBox.shrink(),
      DayCard(_day.season, eventsOn(_day.season, _day.day, villagers)),
      Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Semantics(header: true, child: Text('Vem aí', style: AppText.h2)),
      ),
      for (final (ahead, events) in upcomingEvents(_day, villagers)) _Upcoming(ahead, events),
      Text('No Calendário você vê a estação inteira.', style: AppText.small),
    ];
  }

  List<Widget> _tour() => [
    _title('Onde fica cada coisa'),
    Text('A barra de baixo leva você a tudo:', style: _lead),
    const _Place(AppTab.home, 'Seus atalhos, as categorias do jogo e a busca.'),
    const _Place(AppTab.explore, 'Todas as funções, com o que cada uma faz.'),
    const _Place(AppTab.saved, 'O que você marcar com a estrela, sempre à mão.'),
    const _Place(AppTab.profile, 'Suas notas, o backup e o arquivo do seu save.'),
    Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text('Tudo fica guardado só no seu celular, sem criar conta. Para rever esta introdução, abra o Perfil.', style: AppText.small),
    ),
  ];

  Widget _actions() {
    final last = _step == _steps - 1;
    return Row(
      spacing: 10,
      children: [
        if (_step > 0) AppButton('Voltar', kind: AppButtonKind.secondary, padding: 18, onTap: () => _goTo(_step - 1)),
        Expanded(
          child: AppButton(
            last ? 'Explorar o app' : (_step == 0 ? 'Começar' : 'Continuar'),
            onTap: last ? _finish : () => _goTo(_step + 1),
          ),
        ),
      ],
    );
  }
}

/// Conteúdo que entra subindo de leve a cada tela; parado se o Android pedir menos movimento.
class _FadeIn extends StatelessWidget {
  const _FadeIn({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 220),
    curve: Curves.easeOut,
    builder: (_, t, child) => Opacity(
      opacity: t,
      child: Transform.translate(offset: Offset(0, 12 * (1 - t)), child: child),
    ),
    child: child,
  );
}

/// Ilustração do app no quadrinho escuro, como as categorias do Início.
class _ArtTile extends StatelessWidget {
  const _ArtTile(this.art);

  final String art;

  @override
  Widget build(BuildContext context) => Container(
    width: 48,
    height: 48,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: Palette.tile, borderRadius: BorderRadius.circular(14)),
    child: ArtImage(art, height: 36, maxWidth: 40, shadowOffset: 2),
  );
}

/// Linha de papel com uma figura à esquerda.
class _PaperRow extends StatelessWidget {
  const _PaperRow({required this.leading, required this.child});

  final Widget leading;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(color: Palette.paper, borderRadius: BorderRadius.circular(16)),
    child: Row(spacing: 12, children: [leading, Expanded(child: child)]),
  );
}

class _Point extends StatelessWidget {
  const _Point(this.art, this.text);

  final String art;
  final String text;

  @override
  Widget build(BuildContext context) => _PaperRow(
    leading: _ArtTile(art),
    child: Text(text, style: AppText.body.copyWith(height: 1.35)),
  );
}

/// Uma aba do app e o que há nela.
class _Place extends StatelessWidget {
  const _Place(this.tab, this.text);

  final AppTab tab;
  final String text;

  @override
  Widget build(BuildContext context) => _PaperRow(
    leading: Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: Palette.ink, borderRadius: BorderRadius.circular(14)),
      child: UiIcon(tab.icon, color: Palette.gold),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tab.label, style: AppText.heavy.copyWith(height: 1.35)),
        Text(text, style: AppText.body.copyWith(height: 1.35)),
      ],
    ),
  );
}

class _Upcoming extends StatelessWidget {
  const _Upcoming(this.ahead, this.events);

  final int ahead;
  final DayEvents events;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(color: Palette.paper, borderRadius: BorderRadius.circular(16)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(ahead == 1 ? 'Amanhã' : 'Em $ahead dias', style: AppText.small),
        for (final f in events.festivals) Text(f.name, style: AppText.bold.copyWith(height: 1.35)),
        for (final v in events.birthdays) Text('🎂 Aniversário de ${displayName(v.name)}', style: AppText.bold.copyWith(height: 1.35)),
      ],
    ),
  );
}

class _SeasonTile extends StatelessWidget {
  const _SeasonTile(this.season, {required this.on, required this.onTap});

  static const _art = {Season.spring: 'primavera', Season.summer: 'verao', Season.fall: 'outono', Season.winter: 'inverno'};

  final Season season;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    selected: on,
    scale: 0.96,
    child: Container(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
      decoration: BoxDecoration(color: on ? Palette.accent : Palette.tile, borderRadius: BorderRadius.circular(18)),
      foregroundDecoration: on
          ? BoxDecoration(border: Border.all(color: Palette.gold, width: 3), borderRadius: BorderRadius.circular(18))
          : null,
      child: Column(
        children: [
          ArtImage(_art[season]!, height: 46, maxWidth: 58),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              season.label,
              maxLines: 1,
              style: AppText.bold.copyWith(fontSize: 12.8, height: 1.1, color: on ? Palette.onAccent : Palette.tileLabel),
            ),
          ),
        ],
      ),
    ),
  );
}

class _InterestOption extends StatelessWidget {
  const _InterestOption(this.interest, {required this.on, required this.onTap});

  final Interest interest;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    label: interest.label,
    selected: on,
    child: Container(
      constraints: const BoxConstraints(minHeight: 53),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: Palette.paper, border: woodBorder, borderRadius: BorderRadius.circular(12)),
      foregroundDecoration: on
          ? BoxDecoration(border: Border.all(color: Palette.accent, width: 4), borderRadius: BorderRadius.circular(12))
          : null,
      child: Row(
        spacing: 12,
        children: [
          _ArtTile(interest.art),
          Expanded(child: Text(interest.label, style: AppText.bold)),
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: on ? Palette.accent : null,
              border: on ? null : Border.all(color: const Color(0x33000000), width: 2),
            ),
            child: on ? Text('✓', style: AppText.heavy.copyWith(fontSize: 14.4, height: 1, color: Palette.onAccent)) : null,
          ),
        ],
      ),
    ),
  );
}

import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/calendar.dart';
import '../data/features.dart';
import '../state/app_state.dart';
import '../theme/palette.dart';
import '../theme/styles.dart';
import '../ui/components.dart';
import '../ui/pressable.dart';

/// Boas-vindas em 4 telas: apresentação, fazenda e dia, interesses, assistente flutuante.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onFinish});

  final VoidCallback onFinish;

  @override
  State<OnboardingScreen> createState() => OnboardingScreenState();
}

class OnboardingScreenState extends State<OnboardingScreen> {
  static const _steps = 4;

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
                child: SingleChildScrollView(
                  key: ValueKey(_step),
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 10,
                    children: switch (_step) {
                      0 => _welcome(),
                      1 => _farmAndDay(),
                      2 => _interestList(),
                      _ => _assistant(),
                    },
                  ),
                ),
              ),
              _actions(),
            ],
          ),
        ),
      ),
    );
  }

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
    const _Point('🎁', [TextSpan(text: 'O presente certo para cada morador e os aniversários do dia')]),
    const _Point('🌱', [TextSpan(text: 'O que plantar hoje para lucrar mais, receitas, animais e construções')]),
    const _Point('💬', [TextSpan(text: 'Um botão sobre o jogo que mostra o que importa no dia, sem sair dele')]),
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
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final s in Season.values) AppChip(s.label, selected: _day.season == s, onTap: () => _setDay(GameDay(s, _day.day))),
      ],
    ),
    const SizedBox(height: 10),
    Row(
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

  List<Widget> _assistant() => [
    _title('Ajuda sem sair do jogo'),
    Text.rich(
      TextSpan(
        style: _lead,
        children: const [
          TextSpan(text: 'O '),
          TextSpan(text: 'assistente flutuante', style: TextStyle(fontWeight: FontWeight.w700)),
          TextSpan(
            text:
                ' é um botão translúcido sobre o Stardew Valley. Tocando nele, você vê o dia: festival, aniversários, '
                'Carrinho de Viagem e o que plantar.',
          ),
        ],
      ),
    ),
    const _Point('🌙', [
      TextSpan(text: 'Dormiu no jogo? Toque em '),
      TextSpan(text: 'Dormi', style: TextStyle(fontWeight: FontWeight.w700)),
      TextSpan(text: ' e ele passa para o dia seguinte.'),
    ]),
    const _Point('✋', [TextSpan(text: 'Arraste para qualquer canto ou até o ✕ para esconder.')]),
    const _Point('🔒', [TextSpan(text: 'O Android pede a permissão "Exibir sobre outros apps" só quando você ativar.')]),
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

class _Point extends StatelessWidget {
  const _Point(this.emoji, this.text);

  final String emoji;
  final List<InlineSpan> text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(color: Palette.paper, borderRadius: BorderRadius.circular(12)),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(child: Text(emoji, style: const TextStyle(fontSize: 20.8, height: 1.1))),
        const SizedBox(width: 10),
        Expanded(child: Text.rich(TextSpan(style: AppText.body.copyWith(height: 1.35), children: text))),
      ],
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
          Text(interest.emoji, style: const TextStyle(fontSize: 22.4, height: 1.2)),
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

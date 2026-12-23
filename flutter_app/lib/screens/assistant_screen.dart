import 'package:flutter/widgets.dart';

import '../data/calendar.dart';
import '../data/day_overlay.dart';
import '../state/app_state.dart';
import '../state/assistant.dart';
import '../theme/styles.dart';
import '../ui/cards.dart';
import '../ui/components.dart';
import '../ui/day_stepper.dart';

/// Configura o assistente flutuante: dia do jogo, permissão do Android e o botão sobre o jogo.
class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  String _message = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppScope.of(context).syncAssistant();
    });
  }

  Future<void> _show(AppState state) async {
    final result = await state.showAssistant();
    if (!mounted) return;
    setState(
      () => _message = switch (result) {
        ShowResult.shown =>
          'Botão ativado. Abra o jogo: ele aparece sobre a tela. Toque nele para ver o dia e, ao dormir no jogo, toque em Dormi.',
        ShowResult.noPermission => 'Falta permitir "Exibir sobre outros apps" para o Stardew Notes.',
        ShowResult.error => 'Não consegui ativar o botão.',
      },
    );
  }

  Future<void> _hide(AppState state) async {
    await state.hideAssistant();
    if (mounted) setState(() => _message = 'Botão desativado.');
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final supported = state.assistant.supported;
    final granted = state.assistantGranted;
    final running = state.assistantRunning;
    final tips = dayTips(state.day, state.data);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ScreenTitle('Assistente flutuante'),
        const Paragraph(
          'Um botão translúcido que fica sobre o jogo e que você arrasta pelas bordas da tela. Tocando nele, mostra o que '
          'importa no dia: festival, Carrinho de Viagem, aniversariantes e o que eles amam, e o que ainda vale plantar.',
        ),
        if (!supported) const Notice(title: 'Só no app Android', text: 'Aqui dá para ver a prévia, mas o botão só aparece no celular Android.'),
        const Subtitle('1. Que dia é no seu jogo?'),
        ChoiceChips(
          label: 'Estação',
          options: [for (final s in Season.values) (s, s.label)],
          value: state.day.season,
          onChanged: (s) => state.setDay(GameDay(s, state.day.day)),
        ),
        DayStepper(day: state.day, onChanged: state.setDay),
        const SizedBox(height: 8),
        Paragraph.small(
          'Com o botão ativo, você nem precisa voltar aqui: ao dormir no jogo, toque no botão e em **🌙 Dormi**. '
          'Depois de uma pausa, ele pergunta se ainda é o mesmo dia. A data daqui se atualiza sozinha quando você abrir o app. '
          'Para tirar o botão da frente, segure e arraste até o **✕** embaixo da tela: ele volta quando você abrir o '
          'Stardew Notes ou tocar na notificação.',
        ),
        const Subtitle('2. Permita exibir sobre outros apps'),
        Paragraph(
          'Sem essa permissão o Android não deixa o botão aparecer sobre o jogo. Status: ${granted ? 'permitido' : 'não permitido'}.',
          style: AppText.muted,
        ),
        if (!granted && supported) ...[
          const SizedBox(height: 6),
          AppButton('Abrir configuração de permissão', onTap: state.assistant.requestPermission),
        ],
        const Subtitle('3. Ative o botão'),
        Semantics(
          container: true,
          label: 'Prévia do que o botão mostra',
          child: InfoCard(
            children: [
              Text(tips.title, style: AppText.cardTitle),
              for (final line in tips.lines) Padding(padding: const EdgeInsets.only(top: 4), child: Text(line, style: AppText.body)),
            ],
          ),
        ),
        const SizedBox(height: 6),
        AppButton(running ? 'Atualizar botão' : 'Mostrar botão sobre o jogo', onTap: granted ? () => _show(state) : null),
        if (running) Align(alignment: Alignment.centerLeft, child: TextLink('Esconder botão', onTap: () => _hide(state))),
        if (_message.isNotEmpty) Semantics(liveRegion: true, child: Paragraph(_message)),
      ],
    );
  }
}

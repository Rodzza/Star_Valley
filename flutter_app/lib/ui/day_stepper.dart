import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/calendar.dart';
import '../theme/palette.dart';
import '../theme/styles.dart';
import 'components.dart';

/// Dia do jogo: − e + viram a estação, e o número pode ser digitado.
class DayStepper extends StatefulWidget {
  const DayStepper({super.key, required this.day, required this.onChanged});

  final GameDay day;
  final ValueChanged<GameDay> onChanged;

  @override
  State<DayStepper> createState() => _DayStepperState();
}

class _DayStepperState extends State<DayStepper> {
  late final _text = TextEditingController(text: '${widget.day.day}');

  @override
  void didUpdateWidget(DayStepper old) {
    super.didUpdateWidget(old);
    if (widget.day != old.day && int.tryParse(_text.text) != widget.day.day) _text.text = '${widget.day.day}';
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _typed(String text) {
    final n = int.tryParse(text);
    if (n == null) return; // campo vazio enquanto a pessoa digita: mantém o último dia válido
    final day = n.clamp(1, daysInSeason);
    if (day != n) _text.value = TextEditingValue(text: '$day', selection: TextSelection.collapsed(offset: '$day'.length));
    widget.onChanged(GameDay(widget.day.season, day));
  }

  Widget _step(String label, String semanticLabel, GameDay day) => SizedBox(
    width: 56,
    child: AppButton(label, semanticLabel: semanticLabel, minHeight: 48, fontSize: 24, padding: 0, onTap: () => widget.onChanged(day)),
  );

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.end,
    spacing: 10,
    children: [
      _step('−', 'Dia anterior', widget.day.previous),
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
                controller: _text,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(2)],
                onChanged: _typed,
                onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
                style: AppText.heavy.copyWith(fontSize: 19.2, height: 1.4, color: Palette.ink),
                decoration: paperInput(radius: 12),
              ),
            ),
          ),
        ],
      ),
      _step('+', 'Próximo dia', widget.day.next),
    ],
  );
}

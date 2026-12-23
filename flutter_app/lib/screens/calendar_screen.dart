import 'package:flutter/widgets.dart';

import '../data/calendar.dart';
import '../data/villagers.dart';
import '../state/app_state.dart';
import '../theme/palette.dart';
import '../theme/styles.dart';
import '../ui/components.dart';
import '../ui/pressable.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  Season _season = Season.spring;
  int _day = 1;

  @override
  Widget build(BuildContext context) {
    final events = seasonEvents(_season, AppScope.of(context).data.villagers);
    final today = events[_day - 1];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text('Calendário', style: AppText.h1)),
        const SizedBox(height: 10),
        Row(
          children: [
            for (final s in Season.values) ...[
              if (s != Season.spring) const SizedBox(width: 8),
              Expanded(
                flex: s == Season.spring ? 80 : 69,
                child: AppChip(s.label, padding: 2, fontSize: 14.4, selected: s == _season, onTap: () => setState(() => _season = s)),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        ExcludeSemantics(
          child: Row(
            children: [
              for (final w in weekdays)
                Expanded(
                  child: Text(w, textAlign: TextAlign.center, maxLines: 1, style: AppText.heavy.copyWith(fontSize: 11.8, color: Palette.textMuted)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 7),
        for (var week = 0; week < 4; week++)
          Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Row(
              children: [
                for (var i = 0; i < 7; i++) ...[
                  if (i > 0) const SizedBox(width: 5),
                  Expanded(child: _DayCell(_season, events[week * 7 + i], week * 7 + i + 1 == _day, () => setState(() => _day = week * 7 + i + 1))),
                ],
              ],
            ),
          ),
        const SizedBox(height: 5),
        Wrap(
          spacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const _Mark(Palette.birthday),
            Text('Aniversário', style: AppText.small),
            const _Mark(Palette.festival, border: true),
            Text('Festival', style: AppText.small),
          ],
        ),
        const SizedBox(height: 12),
        DayCard(_season, today),
        const SizedBox(height: 22),
        Semantics(header: true, child: Text('Neste mês', style: AppText.h2)),
        const SizedBox(height: 8),
        for (final d in events.where((d) => !d.isEmpty))
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Pressable(
                onTap: () => setState(() => _day = d.day),
                label: 'Ver o dia ${d.day}',
                child: Container(
                  constraints: const BoxConstraints(minWidth: 56, minHeight: 43),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Text('Dia ${d.day}', style: AppText.link.copyWith(fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Text([...d.festivals.map((f) => f.name), ...d.birthdays.map((v) => '🎂 ${displayName(v.name)}')].join(' · '), style: AppText.body),
                ),
              ),
            ],
          ),
        const SizedBox(height: 6),
        Text('Aniversários: Stardew Valley Wiki (CC BY-SA). Datas dos festivais digitadas à mão: confira no jogo.', style: AppText.small),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell(this.season, this.events, this.selected, this.onTap);

  final Season season;
  final DayEvents events;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = [
      '${events.day} de ${season.label}',
      ...events.festivals.map((f) => f.name),
      ...events.birthdays.map((v) => 'aniversário de ${displayName(v.name)}'),
    ].join(', ');
    return Pressable(
      onTap: onTap,
      label: label,
      selected: selected,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: selected ? Palette.accent : Palette.surfaceAlt,
          border: Border.all(color: selected ? Palette.accent : Palette.wood, width: 2),
          borderRadius: BorderRadius.circular(12),
          // Anel verde com um respiro da cor do painel em volta do dia escolhido.
          boxShadow: selected
              ? const [BoxShadow(color: Palette.accent, spreadRadius: 4), BoxShadow(color: Palette.surface, spreadRadius: 2)]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${events.day}',
              textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
              style: AppText.heavy.copyWith(fontSize: 15.2, height: 1, color: selected ? Palette.onAccent : Palette.text),
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 8,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 3,
                children: [
                  if (events.festivals.isNotEmpty) const _Mark(Palette.festival, border: true),
                  if (events.birthdays.isNotEmpty) const _Mark(Palette.birthday),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Mark extends StatelessWidget {
  const _Mark(this.color, {this.border = false});

  final Color color;
  final bool border;

  @override
  Widget build(BuildContext context) => Container(
    width: 8,
    height: 8,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: border ? Border.all(color: Palette.textMuted) : null),
  );
}

/// O que acontece num dia: festivais e aniversários.
class DayCard extends StatelessWidget {
  const DayCard(this.season, this.events, {super.key});

  final Season season;
  final DayEvents events;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(color: Palette.surfaceAlt, border: woodBorder, borderRadius: BorderRadius.circular(22)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${weekdayOf(events.day)}, ${events.day} de ${season.label}', textAlign: TextAlign.center, style: AppText.h2),
          const SizedBox(height: 8),
          if (events.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text('Nada marcado neste dia.', textAlign: TextAlign.center, style: AppText.muted.copyWith(fontStyle: FontStyle.italic)),
            ),
          for (final f in events.festivals)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Text.rich(TextSpan(style: AppText.body, children: [TextSpan(text: f.name, style: AppText.bold), TextSpan(text: ' — ${f.place}', style: AppText.muted)])),
            ),
          for (final v in events.birthdays)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Text.rich(TextSpan(style: AppText.body, children: [const TextSpan(text: '🎂 Aniversário de '), TextSpan(text: displayName(v.name), style: AppText.bold)])),
            ),
        ],
      ),
    ),
  );
}

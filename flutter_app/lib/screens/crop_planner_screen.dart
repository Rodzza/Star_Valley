import 'package:flutter/widgets.dart';

import '../data/calendar.dart';
import '../data/crops.dart';
import '../data/text.dart';
import '../state/app_state.dart';
import '../theme/palette.dart';
import '../theme/styles.dart';
import '../ui/cards.dart';
import '../ui/components.dart';
import '../ui/pressable.dart';

class CropPlannerScreen extends StatefulWidget {
  const CropPlannerScreen({super.key});

  @override
  State<CropPlannerScreen> createState() => _CropPlannerScreenState();
}

class _CropPlannerScreenState extends State<CropPlannerScreen> {
  Season _season = Season.spring;
  int _day = 1;

  @override
  Widget build(BuildContext context) {
    final plans = plantableCrops(AppScope.of(context).data.crops, _season, _day);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ScreenTitle('Planejador de plantio'),
        const Notice(
          title: 'Dados de comunidade',
          text:
              'Valores vindos da Stardew Valley Wiki (CC BY-SA) e ainda não conferidos no jogo. Considera 1 item por colheita. '
              'Veja os créditos em Fontes e licenças.',
        ),
        const Subtitle('Estação', top: 10),
        ChoiceChips(
          label: 'Estação',
          options: [for (final s in Season.values) (s, s.label)],
          value: _season,
          onChanged: (s) => setState(() => _season = s),
        ),
        const Subtitle('Dia de hoje no jogo', top: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: NumberField(label: 'Dia do mês no jogo', value: _day, min: 1, max: daysInSeason, onChanged: (d) => setState(() => _day = d)),
        ),
        const Subtitle('Dá tempo de colher'),
        if (_season == Season.winter)
          Paragraph('No inverno não se planta ao ar livre.', style: AppText.muted)
        else if (plans.isEmpty)
          Paragraph('Nenhuma cultura desta estação termina a tempo se plantada neste dia.', style: AppText.muted),
        for (final p in plans) _CropCard(p, key: ValueKey(p.crop.name)),
        Paragraph('Valores sem qualidade, profissões nem fertilizante.', style: AppText.muted),
      ],
    );
  }
}

class _CropCard extends StatefulWidget {
  const _CropCard(this.plan, {super.key});

  final CropPlan plan;

  @override
  State<_CropCard> createState() => _CropCardState();
}

class _CropCardState extends State<_CropCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.plan;
    return InfoCard(
      children: [
        Text(p.crop.label, style: AppText.cardTitle),
        Text(p.harvests == 1 ? 'Colhe no dia ${p.firstDay}' : '${p.harvests} colheitas, do dia ${p.firstDay} ao ${p.lastDay}', style: AppText.muted),
        Text('Lucro: ${formatInt(p.profit)} g · ${p.goldPerDay.toStringAsFixed(1).replaceAll('.', ',')} g por dia', style: AppText.body),
        const SizedBox(height: 8),
        Pressable(
          onTap: () => setState(() => _open = !_open),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(
              '${_open ? '▾' : '▸'} Preço e energia por qualidade',
              semanticsLabel: 'Preço e energia por qualidade, ${_open ? 'aberto' : 'fechado'}',
              style: AppText.heavy.copyWith(color: Palette.accentText),
            ),
          ),
        ),
        if (_open) _table(p.crop),
        if (_open && p.crop.energy == null) Paragraph.small('Não pode ser comida.'),
      ],
    );
  }

  Widget _table(Crop crop) {
    TableRow row(List<String> cells, {bool head = false}) => TableRow(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.lineStrong)),
      ),
      children: [
        for (final (i, c) in cells.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Text(
              c,
              textAlign: i == 0 ? TextAlign.left : TextAlign.right,
              style: (head || i == 0 ? AppText.bold : AppText.body).copyWith(fontSize: 14.7),
            ),
          ),
      ],
    );
    return Table(
      columnWidths: const {0: FlexColumnWidth(1.3)},
      children: [
        row(const ['Qualidade', 'Venda', 'Energia', 'Vida'], head: true),
        for (final r in qualityTable(crop)) row([r.label, '${formatInt(r.sell)} g', '${r.energy ?? '—'}', '${r.health ?? '—'}']),
      ],
    );
  }
}

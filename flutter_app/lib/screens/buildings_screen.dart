import 'package:flutter/widgets.dart';

import '../data/catalog.dart';
import '../data/text.dart';
import '../state/app_state.dart';
import '../theme/styles.dart';
import '../ui/cards.dart';
import '../ui/components.dart';

/// Os grupos têm o mesmo nome dos ids em `buildings.ts`.
enum _Filter {
  all('Todas'),
  animais('🐔 Animais'),
  fazenda('🌾 Fazenda'),
  casa('🏠 Casa'),
  vila('🛤️ Vila'),
  magia('🧙 Mago'),
  missing('Faltando');

  const _Filter(this.label);

  final String label;

  bool accepts(Building b, Set<String> done) => switch (this) {
    all => true,
    missing => !done.contains(b.id),
    _ => b.group == name,
  };
}

class BuildingsScreen extends StatefulWidget {
  const BuildingsScreen({super.key});

  @override
  State<BuildingsScreen> createState() => _BuildingsScreenState();
}

class _BuildingsScreenState extends State<BuildingsScreen> {
  _Filter _filter = _Filter.all;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final all = state.data.catalog.buildings;
    final done = state.doneBuildings;
    final query = normalize(_query.trim());
    final list = [
      for (final b in all)
        if (_filter.accepts(b, done) && b.searchText.contains(query)) b,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ScreenTitle('Projetos e construções'),
        const Paragraph('Tudo o que dá para construir na fazenda e na vila, quanto custa e o que cada coisa faz.'),
        const Notice(
          title: '🔨 Carpintaria da Robin',
          text:
              'Fica na montanha, ao norte da vila. Você escolhe a construção, entrega o ouro e os materiais, e a Robin vai até a fazenda '
              'trabalhar. Durante a obra ela não aceita outro pedido. A carpintaria fecha às terças e quando a Robin está numa festa.',
        ),
        Paragraph.small(
          '🧙 As construções mágicas são feitas pelo Mago, na torre dele na Floresta Cindersap, e ficam prontas na hora. O livro dele '
          'só abre depois que ele te ensina a entender os Junimos, durante a história do Centro Comunitário.',
        ),
        SearchField(label: 'Buscar construção', hint: 'Buscar construção ou material', onChanged: (q) => setState(() => _query = q)),
        ChoiceChips(
          label: 'Filtrar por tipo',
          options: [for (final f in _Filter.values) (f, f.label)],
          value: _filter,
          onChanged: (f) => setState(() => _filter = f),
        ),
        Semantics(liveRegion: true, child: Paragraph.small('${done.length} de ${all.length} feitas · mostrando ${list.length}')),
        for (final b in list)
          InfoCard(
            key: ValueKey(b.id),
            faded: done.contains(b.id),
            children: [
              CardHead(
                emoji: b.emoji,
                title: b.label,
                done: done.contains(b.id),
                trailing: CheckLine(
                  'Construí',
                  semanticLabel: 'Construí: ${b.label}',
                  fontSize: 13.6,
                  value: done.contains(b.id),
                  onChanged: (_) => state.toggleBuilding(b.id),
                ),
              ),
              const SizedBox(height: 6),
              Text(b.effect, style: AppText.body),
              const SizedBox(height: 3),
              CardLine('💰 **${formatInt(b.gold)}g**${b.materials.isEmpty ? '' : ' + ${b.materials}'}'),
              CardLine(
                '${b.byWizard ? '🧙 Mago' : '🔨 Robin'} · '
                '${b.days == 0 ? 'fica pronto na hora' : '${plural(b.days, 'dia', 'dias')} de obra'} · ${b.groupLabel}',
              ),
              if (b.requires case final requires?) CardLine('🔒 Precisa: $requires.'),
            ],
          ),
        if (list.isEmpty) Paragraph('Nenhuma construção encontrada.', style: AppText.muted),
        const SizedBox(height: 10),
        Paragraph.small('Fonte: Stardew Valley Wiki e guias da versão 1.6.'),
      ],
    );
  }
}

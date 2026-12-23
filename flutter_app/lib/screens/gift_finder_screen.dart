import 'package:flutter/widgets.dart';

import '../data/gifts.dart';
import '../state/app_state.dart';
import '../theme/styles.dart';
import '../ui/cards.dart';
import '../ui/components.dart';

const _maxPicked = 3;

class GiftFinderScreen extends StatefulWidget {
  const GiftFinderScreen({super.key});

  @override
  State<GiftFinderScreen> createState() => _GiftFinderScreenState();
}

class _GiftFinderScreenState extends State<GiftFinderScreen> {
  final Set<String> _picked = {};

  @override
  Widget build(BuildContext context) {
    final gifts = AppScope.of(context).data.gifts;
    final chosen = gifts.villagers.where((v) => _picked.contains(v.name)).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ScreenTitle('Presente certo'),
        const Text('Escolha até $_maxPicked moradores e veja os itens que todos eles amam.', style: AppText.body),
        Subtitle('Moradores (${_picked.length}/$_maxPicked)'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final v in gifts.villagers)
              AppChip(
                v.name,
                selected: _picked.contains(v.name),
                onTap: _picked.length < _maxPicked || _picked.contains(v.name)
                    ? () => setState(() => _picked.contains(v.name) ? _picked.remove(v.name) : _picked.add(v.name))
                    : null,
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (chosen.isEmpty) Paragraph('Toque nos nomes acima para começar.', style: AppText.muted) else ..._result(gifts, chosen),
        const Notice(
          title: 'Sobre os dados',
          text:
              'Gostos vindos da Stardew Valley Wiki (CC BY-SA), em inglês e ainda não conferidos no jogo. Itens de categorias inteiras '
              '(como "todos os ovos") não são listados. Veja os créditos em Fontes e licenças.',
        ),
      ],
    );
  }

  List<Widget> _result(GiftData gifts, List<VillagerGifts> chosen) {
    final loved = gifts.lovedByAll(chosen);
    final near = loved.isEmpty ? gifts.allButOne(chosen) : const <NearMiss>[];
    final everyone = {for (final e in gifts.universal[Taste.love]!) e.name};
    final groups = [
      for (final v in chosen)
        for (final g in v.groups[Taste.love]!) '${v.name}: $g',
    ];
    return [
      Subtitle(chosen.length == 1 ? '${chosen.single.name} ama' : 'Todos amam'),
      if (loved.isEmpty) Paragraph('Nenhum item da lista é amado por todos os escolhidos.', style: AppText.muted),
      for (final item in loved) Bullet(item, note: everyone.contains(item) ? 'amado por todos' : null),
      if (near.isNotEmpty) const Subtitle('Quase: todos menos um'),
      for (final n in near) Bullet(n.item, note: '${n.villager}: ${n.taste?.label.toLowerCase() ?? 'sem dado'}'),
      const SizedBox(height: 6),
      if (groups.isNotEmpty) Notice(title: 'Grupos que não entram na lista', text: groups.join(' · ')),
    ];
  }
}

import 'package:flutter/widgets.dart';

import '../data/gifts.dart';
import '../data/villagers.dart';
import '../state/app_state.dart';
import '../theme/styles.dart';
import '../ui/cards.dart';
import '../ui/item_tile.dart';
import 'villagers_screen.dart';

/// Quem ama, gosta ou odeia um item.
class ItemScreen extends StatelessWidget {
  const ItemScreen({super.key, required this.name, required this.onVillager});

  /// Nome em inglês, como na wiki.
  final String name;
  final ValueChanged<String> onVillager;

  @override
  Widget build(BuildContext context) {
    final data = AppScope.of(context).data;
    final label = data.catalog.itemLabel(name);
    final people = data.gifts.peopleByTaste(name, displayName);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: 14,
          children: [
            ItemFrame(data.catalog.itemEmoji(name), size: 76, emojiSize: 38.4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(header: true, child: Text(label, style: AppText.h1)),
                  if (label != name) Text('Na wiki: $name', style: AppText.small),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (people.values.every((p) => p.isEmpty))
          Paragraph('A wiki não lista nenhum morador com gosto definido para este item.', style: AppText.muted),
        for (final t in Taste.values)
          if (people[t]!.isNotEmpty)
            InfoCard(
              children: [
                Semantics(
                  header: true,
                  child: Text.rich(
                    TextSpan(
                      text: '${t.emoji} ${t.label} ',
                      style: AppText.h2,
                      children: [TextSpan(text: '(${people[t]!.length})', style: AppText.small)],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                AutoGrid(children: [for (final n in people[t]!) VillagerCard(n, portrait: 52, fontSize: 13.6, onTap: () => onVillager(n))]),
              ],
            ),
        Paragraph.small('Inclui gostos universais e as exceções de cada morador. Fonte: Stardew Valley Wiki (CC BY-SA).'),
      ],
    );
  }
}

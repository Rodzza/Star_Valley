import 'package:flutter/widgets.dart';

import '../data/features.dart';
import '../data/villagers.dart';
import '../state/app_state.dart';
import '../theme/palette.dart';
import '../theme/styles.dart';
import '../ui/components.dart';
import '../ui/feature_list.dart';
import '../ui/portrait.dart';
import '../ui/pressable.dart';
import 'explore_screen.dart';
import 'home_screen.dart';

class SavedScreen extends StatelessWidget {
  const SavedScreen({super.key, required this.onOpen, required this.onVillager});

  final ValueChanged<Feature> onOpen;
  final ValueChanged<String> onVillager;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final villagers = state.favoriteVillagers;
    final features = state.favoriteFeatures;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageTitle('Salvos'),
        if (villagers.isEmpty && features.isEmpty)
          const Notice(
            title: 'Nada salvo ainda',
            text: 'Toque na ☆ no topo de uma função ou no painel de um morador para guardar aqui e achar mais rápido.',
          ),
        if (villagers.isNotEmpty) ...[
          const SectionTitle('Moradores'),
          LayoutBuilder(
            builder: (_, box) {
              final columns = ((box.maxWidth + 10) / 94).floor().clamp(1, 6);
              final width = (box.maxWidth - 10 * (columns - 1)) / columns;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [for (final v in villagers) SizedBox(width: width, child: _VillagerCard(v, () => onVillager(v)))],
              );
            },
          ),
        ],
        if (features.isNotEmpty) ...[
          const SectionTitle('Funções'),
          FeatureList(features: features, onOpen: onOpen),
        ],
      ],
    );
  }
}

class _VillagerCard extends StatelessWidget {
  const _VillagerCard(this.name, this.onTap);

  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      decoration: BoxDecoration(color: Palette.paper, border: woodBorder, borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          Portrait(name, size: 64),
          const SizedBox(height: 4),
          Text(displayName(name), textAlign: TextAlign.center, style: AppText.bold.copyWith(fontSize: 13.6)),
        ],
      ),
    ),
  );
}

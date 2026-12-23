import 'package:flutter/widgets.dart';

import '../data/villagers.dart';
import '../state/app_state.dart';
import '../theme/palette.dart';
import '../theme/styles.dart';
import '../ui/cards.dart';
import '../ui/portrait.dart';
import '../ui/pressable.dart';

class VillagersScreen extends StatelessWidget {
  const VillagersScreen({super.key, required this.onVillager});

  final ValueChanged<String> onVillager;

  @override
  Widget build(BuildContext context) {
    final all = AppScope.of(context).data.villagers;
    Widget grid(Romance? romance) => Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 4),
      child: AutoGrid(
        columns: 3,
        children: [
          for (final v in all)
            if (v.romance == romance) VillagerCard(v.name, onTap: () => onVillager(v.name)),
        ],
      ),
    );
    Widget group(String text) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Semantics(
        header: true,
        child: Text(text, style: AppText.bold.copyWith(fontSize: 16.8, color: Palette.textMuted)),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ScreenTitle('Moradores'),
        Text('Toque em um personagem para ver aniversário, onde mora, família e presentes.', style: AppText.muted),
        const Subtitle('Candidatos de casamento'),
        group('Homens'),
        grid(Romance.bachelor),
        group('Mulheres'),
        grid(Romance.bachelorette),
        const Subtitle('NPCs não casáveis'),
        grid(null),
      ],
    );
  }
}

/// Retrato com o nome, que abre o painel do morador.
class VillagerCard extends StatelessWidget {
  const VillagerCard(this.name, {super.key, required this.onTap, this.portrait = 72, this.fontSize = 15.2});

  final String name;
  final VoidCallback onTap;
  final double portrait;
  final double fontSize;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    scale: 0.96,
    child: Container(
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 10),
      decoration: BoxDecoration(color: Palette.surfaceAlt, border: woodBorder, borderRadius: BorderRadius.circular(20)),
      child: Column(
        spacing: 6,
        children: [
          Portrait(name, size: portrait),
          Text(
            displayName(name),
            textAlign: TextAlign.center,
            style: AppText.heavy.copyWith(fontSize: fontSize, height: 1.1),
          ),
        ],
      ),
    ),
  );
}

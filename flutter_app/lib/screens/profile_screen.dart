import 'package:flutter/widgets.dart';

import '../data/features.dart';
import '../theme/palette.dart';
import '../theme/styles.dart';
import '../ui/components.dart';
import 'explore_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.onOpen, required this.onAccount, required this.onCredits, required this.onReviewIntro});

  final ValueChanged<Feature> onOpen;
  final VoidCallback onAccount;
  final VoidCallback onCredits;
  final VoidCallback onReviewIntro;

  @override
  Widget build(BuildContext context) {
    Widget option(String label, VoidCallback onTap) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: AppButton(label, kind: AppButtonKind.secondary, onTap: onTap),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageTitle('Perfil'),
        Panel(
          children: [
            Row(
              children: [
                const Avatar(size: 76, icon: 52),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Tudo liberado', style: AppText.h2),
                      Text('O Stardew Notes é gratuito: sem anúncios e sem compras.', style: AppText.muted),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            option('Minha conta', onAccount),
            option('Minhas notas', () => onOpen(Feature.notes)),
            option('Backup e restauração', () => onOpen(Feature.backup)),
            option('Importar ou ver meu save', () => onOpen(Feature.saveProgress)),
            option('Rever a introdução', onReviewIntro),
            Align(alignment: Alignment.centerLeft, child: TextLink('Sobre, fontes e licenças', onTap: onCredits)),
          ],
        ),
        Container(
          margin: const EdgeInsets.fromLTRB(8, 16, 8, 0),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(color: Palette.paper, borderRadius: BorderRadius.circular(38)),
          child: Text(
            'Aplicativo feito por fã, não oficial e não endossado pela ConcernedApe. Stardew Valley é marca da ConcernedApe LLC.',
            textAlign: TextAlign.center,
            style: AppText.small,
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/widgets.dart';

import '../data/features.dart';
import '../theme/palette.dart';
import '../theme/styles.dart';
import '../ui/feature_list.dart';

class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key, required this.onOpen});

  final ValueChanged<Feature> onOpen;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const PageTitle('Explorar'),
      const SizedBox(height: 4),
      Text('Todas as funções do app, com o que cada uma pede.', style: AppText.bold.copyWith(color: Palette.onBgMuted)),
      const SizedBox(height: 12),
      FeatureList(features: Feature.values, onOpen: onOpen),
    ],
  );
}

/// Título das abas, direto sobre o céu.
class PageTitle extends StatelessWidget {
  const PageTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Semantics(header: true, child: Text(text, style: AppText.pageTitle)),
  );
}

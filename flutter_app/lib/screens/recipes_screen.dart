import 'package:flutter/widgets.dart';

import '../data/catalog.dart';
import '../data/text.dart';
import '../state/app_state.dart';
import '../theme/styles.dart';
import '../ui/cards.dart';
import '../ui/components.dart';

enum _Filter {
  all('Todas'),
  tv('📺 TV'),
  npc('💌 Moradores'),
  skill('⭐ Habilidade'),
  shop('🛒 Loja'),
  missing('Faltando');

  const _Filter(this.label);

  final String label;

  bool accepts(Recipe r, Set<String> learned) => switch (this) {
    all => true,
    missing => !learned.contains(r.name),
    tv => r.sources.any((s) => s.origin == RecipeOrigin.tv),
    npc => r.sources.any((s) => s.origin == RecipeOrigin.mail || s.origin == RecipeOrigin.event),
    skill => r.sources.any((s) => s.origin == RecipeOrigin.skill),
    shop => r.sources.any((s) => s.origin == RecipeOrigin.shop),
  };
}

class RecipesScreen extends StatefulWidget {
  const RecipesScreen({super.key});

  @override
  State<RecipesScreen> createState() => _RecipesScreenState();
}

class _RecipesScreenState extends State<RecipesScreen> {
  _Filter _filter = _Filter.all;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final catalog = state.data.catalog;
    final learned = state.learnedRecipes;
    final query = normalize(_query.trim());
    final list = [
      for (final r in catalog.recipes)
        if (_filter.accepts(r, learned) && r.searchText.contains(query)) r,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ScreenTitle('Receitas'),
        const Paragraph('Pratos que você cozinha na cozinha de casa. Eles dão energia e alguns dão bônus, como sorte e velocidade.'),
        const Notice(
          title: '📺 Aprendendo pela TV',
          text:
              'Ligue a TV de casa e escolha o canal **A Rainha do Molho**. Todo **domingo** passa uma receita nova; assistindo, você '
              'aprende na hora. Nas **quartas** passa uma reprise de uma receita que já foi ao ar e que você ainda não aprendeu. O '
              'programa tem dois anos de receitas, então perder um domingo não é o fim do mundo.',
        ),
        Paragraph.small('Para cozinhar, você precisa da cozinha: é a primeira reforma da casa, feita pela Robin na carpintaria.'),
        Paragraph.small(
          'Muitas receitas vêm de moradores: depois de certo nível de amizade, eles mandam a receita pelo correio (💌). Só o Biscoito '
          'vem de um evento de coração (🎬), com a Evelyn. Nenhuma receita depende de missão.',
        ),
        SearchField(label: 'Buscar receita', hint: 'Buscar prato, ingrediente ou morador', onChanged: (q) => setState(() => _query = q)),
        ChoiceChips(
          label: 'Filtrar por forma de aprender',
          options: [for (final f in _Filter.values) (f, f.label)],
          value: _filter,
          onChanged: (f) => setState(() => _filter = f),
        ),
        Semantics(liveRegion: true, child: Paragraph.small('${learned.length} de ${catalog.recipes.length} aprendidas · mostrando ${list.length}')),
        for (final r in list)
          InfoCard(
            key: ValueKey(r.name),
            faded: learned.contains(r.name),
            children: [
              CardHead(
                emoji: catalog.itemEmoji(r.name),
                title: r.label,
                done: learned.contains(r.name),
                trailing: CheckLine(
                  'Aprendi',
                  semanticLabel: 'Aprendi: ${r.label}',
                  fontSize: 13.6,
                  value: learned.contains(r.name),
                  onChanged: (_) => state.toggleRecipe(r.name),
                ),
              ),
              const SizedBox(height: 6),
              Text.rich(
                TextSpan(
                  style: AppText.body,
                  children: [
                    TextSpan(text: 'Ingredientes: ', style: AppText.small),
                    TextSpan(text: r.ingredients),
                  ],
                ),
              ),
              const SizedBox(height: 3),
              for (final s in r.sources) CardLine('${s.icon} ${s.text}'),
            ],
          ),
        if (list.isEmpty) Paragraph('Nenhuma receita encontrada.', style: AppText.muted),
        const SizedBox(height: 10),
        Paragraph.small('Fonte: Stardew Valley Wiki (versão 1.6).'),
      ],
    );
  }
}

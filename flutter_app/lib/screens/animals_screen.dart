import 'package:flutter/widgets.dart';

import '../data/catalog.dart';
import '../data/text.dart';
import '../state/app_state.dart';
import '../theme/palette.dart';
import '../theme/styles.dart';
import '../ui/cards.dart';
import '../ui/components.dart';

String _gold(num n) => '${formatInt(n)}g';

class AnimalsScreen extends StatefulWidget {
  const AnimalsScreen({super.key});

  @override
  State<AnimalsScreen> createState() => _AnimalsScreenState();
}

class _AnimalsScreenState extends State<AnimalsScreen> {
  /// "coop", "barn" ou nulo para todos.
  String? _home;
  bool _artisan = false;

  @override
  Widget build(BuildContext context) {
    final catalog = AppScope.of(context).data.catalog;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ScreenTitle('Animais'),
        const Paragraph('Os animais da fazenda: onde vivem, quanto custam, o que dão e quanto rendem por dia.'),
        const Notice(
          title: '🐮 Rancho da Marnie',
          text:
              'A Marnie vende os animais e o feno, ao sul da fazenda. Primeiro construa o galinheiro ou estábulo certo com a Robin. Cada '
              'animal precisa de feno no comedouro (ou de grama no pasto), de carinho diário e, no inverno, de um aquecedor para ficar feliz.',
        ),
        ChoiceChips<String?>(
          label: 'Filtrar por construção',
          options: const [(null, 'Todos'), ('coop', '🐔 Galinheiro'), ('barn', '🐄 Estábulo')],
          value: _home,
          onChanged: (h) => setState(() => _home = h),
        ),
        CheckLine('Tenho a profissão Artesão (+40%)', value: _artisan, onChanged: (v) => setState(() => _artisan = v)),
        const SizedBox(height: 6),
        for (final a in catalog.animals)
          if (_home == null || a.home == _home) _card(a),
        const Subtitle('💰 Melhores estratégias para lucrar'),
        for (final s in catalog.strategies)
          InfoCard(
            children: [
              Text(s.title, style: AppText.cardTitle),
              const SizedBox(height: 4),
              Text(s.text, style: AppText.body),
            ],
          ),
        const SizedBox(height: 10),
        Paragraph.small('Valores-base, com qualidade normal. Fonte: Stardew Valley Wiki (versão 1.6).'),
      ],
    );
  }

  Widget _card(FarmAnimal a) {
    final AnimalProduct(name: product, :value) = a.product;
    return InfoCard(
      key: ValueKey(a.label),
      children: [
        CardHead(
          emoji: a.emoji,
          title: a.label,
          trailing: Text(a.price == null ? 'Não se compra' : _gold(a.price!), style: AppText.heavy.copyWith(fontSize: 14.4)),
        ),
        const SizedBox(height: 3),
        CardLine('🏠 Precisa de: ${a.building}.'),
        if (a.howToGet case final how?) CardLine('🥚 $how'),
        CardLine('📦 $product: **${_gold(value)}**${a.everyDays == 1 ? ' todo dia' : ' a cada ${a.everyDays} dias'}', note: a.product.note),
        if (a.extra case final extra?) CardLine('✨ ${extra.name}: **${_gold(extra.value)}**', note: extra.note),
        if (a.artisan case final made?) CardLine('🏭 ${made.machine} → ${made.name}: **${_gold(made.value * (_artisan ? artisanBonus : 1))}**'),
        Container(
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.only(top: 6),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: Palette.lineStrong)),
          ),
          child: Text(
            'Rende por dia: ${_gold(a.rawPerDay)} cru${a.artisan == null ? '' : ' · ${_gold(a.artisanPerDay(profession: _artisan))} processado'}',
            style: AppText.bold.copyWith(fontSize: 14.7),
          ),
        ),
      ],
    );
  }
}

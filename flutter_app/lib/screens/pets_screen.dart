import 'package:material_ui/material_ui.dart';

import '../data/catalog.dart';
import '../data/pet_care.dart';
import '../data/progress.dart';
import '../data/text.dart';
import '../state/app_state.dart';
import '../theme/styles.dart';
import '../ui/cards.dart';
import '../ui/components.dart';
import '../ui/pressable.dart';

enum _Tab {
  mine('Meus pets'),
  how('Como conseguir'),
  friendship('Amizade'),
  gifts('Presentes');

  const _Tab(this.label);

  final String label;
}

class PetsScreen extends StatefulWidget {
  const PetsScreen({super.key});

  @override
  State<PetsScreen> createState() => _PetsScreenState();
}

class _PetsScreenState extends State<PetsScreen> {
  _Tab _tab = _Tab.mine;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const ScreenTitle('Pets'),
      ChoiceChips(label: 'Seções', options: [for (final t in _Tab.values) (t, t.label)], value: _tab, onChanged: (t) => setState(() => _tab = t)),
      switch (_tab) {
        _Tab.mine => const _MyPets(),
        _Tab.how => const _HowToGet(),
        _Tab.friendship => const _Friendship(),
        _Tab.gifts => const _Gifts(),
      },
      const SizedBox(height: 10),
      Paragraph.small('Fonte: Stardew Valley Wiki (versão 1.6).'),
    ],
  );
}

class _KindChips extends StatelessWidget {
  const _KindChips({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => ChoiceChips(
    label: 'Tipo de pet',
    options: [for (final k in AppScope.of(context).data.catalog.pets) (k.id, '${k.emoji} ${k.label}')],
    value: value,
    onChanged: onChanged,
  );
}

class _MyPets extends StatefulWidget {
  const _MyPets();

  @override
  State<_MyPets> createState() => _MyPetsState();
}

class _MyPetsState extends State<_MyPets> {
  final _name = TextEditingController();
  String _kind = 'cat';
  bool _bowl = true;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _add() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final state = AppScope.of(context);
    state.savePets([...state.pets, MyPet(id: '${DateTime.now().millisecondsSinceEpoch}', name: name, kind: _kind)]);
    _name.clear();
    FocusManager.instance.primaryFocus?.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final kinds = {for (final k in state.data.catalog.pets) k.id: k};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.pets.isEmpty) Paragraph('Adicione seu pet para acompanhar a amizade.', style: AppText.muted),
        for (final p in state.pets)
          if (kinds[p.kind] case final kind?) _card(state, p, kind),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: CheckLine('Encho a tigela de água todo dia', value: _bowl, onChanged: (v) => setState(() => _bowl = v)),
        ),
        const Subtitle('Adicionar pet'),
        _KindChips(value: _kind, onChanged: (k) => setState(() => _kind = k)),
        Semantics(
          label: 'Nome do pet',
          child: TextField(
            controller: _name,
            maxLength: maxPetName,
            textCapitalization: TextCapitalization.words,
            onSubmitted: (_) => _add(),
            onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
            style: AppText.body,
            decoration: paperInput(hint: 'Nome do pet').copyWith(hintStyle: AppText.muted),
          ),
        ),
        const SizedBox(height: 10),
        ListenableBuilder(
          listenable: _name,
          builder: (_, _) => AppButton('Adicionar', onTap: _name.text.trim().isEmpty ? null : _add),
        ),
        const SizedBox(height: 10),
      ],
    );
  }

  Widget _card(AppState state, MyPet p, PetKind kind) {
    final days = petDaysToMax(p.hearts, fillsBowl: _bowl);
    return InfoCard(
      key: ValueKey(p.id),
      children: [
        CardHead(
          emoji: kind.emoji,
          title: p.name,
          trailing: Pressable(
            onTap: () => state.savePets([
              for (final x in state.pets)
                if (x.id != p.id) x,
            ]),
            label: 'Remover ${p.name}',
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 11),
              child: Text('Remover', style: AppText.link.copyWith(fontSize: 13.6)),
            ),
          ),
        ),
        Wrap(
          spacing: 2,
          children: [
            for (var n = 1; n <= maxPetHearts; n++)
              Pressable(
                onTap: () => state.savePets([for (final x in state.pets) x.id == p.id ? x.withHearts(p.hearts == n ? n - 1 : n) : x]),
                label: '${plural(n, 'coração', 'corações')} de ${p.name}',
                selected: p.hearts >= n,
                scale: 0.9,
                child: SizedBox.square(
                  dimension: 44,
                  child: Center(
                    child: Text(
                      p.hearts >= n ? '❤️' : '🤍',
                      textScaler: TextScaler.noScaling,
                      style: AppText.body.copyWith(fontSize: 24, height: 1.1),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          days == 0
              ? 'Amizade máxima! Ao fazer o primeiro carinho do dia, $petGiftChance% de chance de ganhar um presente.'
              : 'Faltam cerca de ${gameDaysLabel(days)} para a amizade máxima.',
          style: AppText.body.copyWith(fontSize: 13.1),
        ),
      ],
    );
  }
}

class _HowToGet extends StatelessWidget {
  const _HowToGet();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Subtitle('O primeiro pet', top: 12),
      const Paragraph(
        'A Marnie aparece na porta de casa com um gato ou cachorro, conforme o que você escolheu ao criar o personagem. Isso acontece na '
        'primeira **quarta ou sexta de sol da Primavera** depois de você ter ganhado **1.000g**, se sair de casa entre **6h e 9h30**. Se '
        'não der certo, ela vem até o **dia 20 da Primavera** de qualquer jeito.',
      ),
      Paragraph.small('Aceitar é opcional. O nome escolhido na hora não pode ser trocado depois.'),
      const Subtitle('Mais pets'),
      const Paragraph(
        'Compre licenças na **Fazenda da Marnie** depois de chegar à **amizade máxima** com o pet atual, ou no **Ano 2** se ainda não tiver nenhum.',
      ),
      for (final k in AppScope.of(context).data.catalog.pets)
        InfoCard(
          children: [
            Text.rich(
              TextSpan(
                text: '${k.emoji} ${k.label}',
                style: AppText.cardTitle,
                children: [TextSpan(text: ' · ${k.styles} visuais', style: AppText.small)],
              ),
            ),
            const SizedBox(height: 4),
            Text(k.howToGet, style: AppText.body),
            const SizedBox(height: 4),
            Text(k.hat ? 'Pode usar chapéu.' : 'Não usa chapéu.', style: AppText.small),
          ],
        ),
      const Notice(
        title: 'Uma tigela por pet',
        text:
            'Cada pet extra precisa da própria tigela, construída na carpintaria da Robin. Sem tigela, ele perde $petNoBowlPenalty pontos de '
            'amizade por noite e não sai de casa.',
      ),
    ],
  );
}

class _Friendship extends StatelessWidget {
  const _Friendship();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Bullet('**Carinho:** +$petCuddlePoints pontos, uma vez por dia.'),
      const Bullet('**Tigela com água:** +$petBowlPoints pontos na manhã seguinte. A chuva enche sozinha; o regador automático não enche.'),
      const Bullet('**Máximo:** $petMaxPoints pontos = $maxPetHearts corações ($petHeartPoints por coração).'),
      const Bullet('**Sem tigela:** −$petNoBowlPenalty pontos por noite.'),
      const Bullet('Ignorar o pet ou acertá-lo com o estilingue não tira amizade.'),
      const Bullet('Perto do máximo (999 pontos), o pet vale **1 ponto na avaliação do Vovô**.'),
      const SizedBox(height: 6),
      Notice(
        title: 'Do zero ao máximo',
        text:
            '${gameDaysLabel(petDaysToMax(0, fillsBowl: false))} só com carinho, ou '
            '${gameDaysLabel(petDaysToMax(0, fillsBowl: true))} com carinho e tigela todo dia.',
      ),
    ],
  );
}

class _Gifts extends StatefulWidget {
  const _Gifts();

  @override
  State<_Gifts> createState() => _GiftsState();
}

class _GiftsState extends State<_Gifts> {
  String _kind = 'cat';

  @override
  Widget build(BuildContext context) {
    final kind = AppScope.of(context).data.catalog.pets.firstWhere((k) => k.id == _kind);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Paragraph(
          'Com amizade máxima, o primeiro carinho do dia tem **$petGiftChance%** de chance de o pet trazer um presente. Se trouxer, a chance '
          'de cada item é:',
        ),
        _KindChips(value: _kind, onChanged: (k) => setState(() => _kind = k)),
        for (final g in kind.gifts) ValueRow(g.item, '${formatDecimal(g.chance)}%'),
      ],
    );
  }
}

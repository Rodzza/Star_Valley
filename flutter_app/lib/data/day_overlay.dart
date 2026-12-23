import 'calendar.dart';
import 'crops.dart';
import 'game_data.dart';
import 'gifts.dart';
import 'villagers.dart';

/// Texto que o assistente flutuante mostra em um dia do jogo.
typedef DayTips = ({String title, List<String> lines});

/// Sementes que não se compram normalmente (Semente Rara, só no Carrinho de Viagem): fora da sugestão do dia.
const _rareSeeds = {'Sweet Gem Berry'};

/// Quantos dias vão para o botão de uma vez: duas estações de "Dormi" sem abrir o app.
const daysAhead = 56;

typedef CartVisit = ({String where, String hours});

/// Carrinho de Viagem (Stardew Valley Wiki, versão 1.6): sexta e domingo, 6h às 20h, na Floresta
/// Cindersap. Também todo dia no Festival do Deserto e no Mercado Noturno.
CartVisit? cartOn(GameDay d) {
  final festivalDays = d.day >= 15 && d.day <= 17;
  if (festivalDays && d.season == Season.spring) return (where: 'Festival do Deserto', hours: '12h às 2h');
  if (festivalDays && d.season == Season.winter) return (where: 'Mercado Noturno, na praia', hours: '17h às 2h');
  return switch (weekdayOf(d.day)) {
    'Sex' || 'Dom' => (where: 'Floresta Cindersap, ao sul da fazenda', hours: '6h às 20h'),
    _ => null,
  };
}

/// Próximo dia, a partir de amanhã, em que o carrinho aparece.
GameDay nextCart(GameDay d) {
  var day = d.next;
  while (cartOn(day) == null) {
    day = day.next;
  }
  return day;
}

String dayTitle(GameDay d) => '${weekdayOf(d.day)}, ${d.day} de ${d.season.label}';

/// O dia [steps] dias depois de [d].
GameDay advanceDays(GameDay d, int steps) {
  var day = d;
  for (var i = 0; i < steps; i++) {
    day = day.next;
  }
  return day;
}

/// Próximo aniversário a partir de amanhã, dentro da mesma estação.
Villager? _nextBirthday(GameDay d, List<Villager> villagers) {
  Villager? best;
  for (final v in villagers) {
    if (v.season != d.season || v.day <= d.day) continue;
    if (best == null || v.day < best.day) best = v;
  }
  return best;
}

DayTips dayTips(GameDay d, GameData data) {
  final today = eventsOn(d.season, d.day, data.villagers);
  final tomorrow = eventsOn(d.next.season, d.next.day, data.villagers);

  String birthday(Villager v) {
    final loves = data.gifts.of(v.name)?.tastes[Taste.love] ?? const <GiftEntry>[];
    final tip = loves.take(3).map((e) => data.catalog.itemLabel(e.name)).join(', ');
    return '🎂 Aniversário de ${displayName(v.name)}${tip.isEmpty ? '' : '. Ama: $tip'}';
  }

  String cart() {
    if (cartOn(d) case (:final where, :final hours)) return '🛒 Carrinho de Viagem hoje: $where, $hours';
    final next = nextCart(d);
    return '🛒 Próximo Carrinho de Viagem: ${next.season == d.season ? '${weekdayOf(next.day)}, dia ${next.day}' : dayTitle(next)}';
  }

  String planting() {
    if (d.season == Season.winter) return '❄️ Inverno: nada cresce ao ar livre (só na estufa ou na Ilha Gengibre).';
    final best = plantableCrops(data.crops, d.season, d.day).where((p) => !_rareSeeds.contains(p.crop.name)).take(3);
    if (best.isEmpty) return '🌱 Não dá mais tempo de colher nada plantado hoje nesta estação.';
    return '🌱 Plantando hoje, vale mais: ${best.map((p) => '${p.crop.label} (${p.goldPerDay.round()} g/dia)').join(', ')}';
  }

  final next = _nextBirthday(d, data.villagers);
  return (
    title: dayTitle(d),
    lines: [
      for (final f in today.festivals) '🎉 Hoje: ${f.name} (${f.place})',
      for (final f in tomorrow.festivals)
        if (!today.festivals.contains(f)) '📅 Amanhã: ${f.name}',
      if (today.birthdays.isNotEmpty)
        for (final v in today.birthdays) birthday(v)
      else if (next != null)
        '🎂 Próximo aniversário: ${displayName(next.name)}, dia ${next.day}',
      cart(),
      planting(),
      'Mude o dia no Stardew Notes para atualizar.',
    ],
  );
}

/// O dia marcado e os seguintes, para o botão avançar com "Dormi" sem o app aberto.
List<DayTips> upcomingTips(GameDay from, GameData data) {
  var day = from;
  final out = <DayTips>[];
  for (var i = 0; i < daysAhead; i++, day = day.next) {
    out.add(dayTips(day, data));
  }
  return out;
}

import 'villagers.dart';

enum Season {
  spring('Primavera'),
  summer('Verão'),
  fall('Outono'),
  winter('Inverno');

  const Season(this.label);

  final String label;
}

const weekdays = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];
const daysInSeason = 28;

/// Toda estação começa numa segunda-feira: dia 1 = Seg, dia 8 = Seg...
String weekdayOf(int day) => weekdays[(day - 1) % 7];

class GameDay {
  const GameDay(this.season, this.day);

  final Season season;
  final int day;

  /// Dia seguinte, virando a estação depois do dia 28.
  GameDay get next => day >= daysInSeason ? GameDay(Season.values[(season.index + 1) % 4], 1) : GameDay(season, day + 1);
  GameDay get previous => day > 1 ? GameDay(season, day - 1) : GameDay(Season.values[(season.index + 3) % 4], daysInSeason);

  @override
  bool operator ==(Object other) => other is GameDay && other.season == season && other.day == day;
  @override
  int get hashCode => Object.hash(season, day);
  @override
  String toString() => '$day de ${season.label}';
}

class Festival {
  const Festival(this.name, this.season, this.from, this.to, this.place);

  final String name;
  final Season season;
  final int from;
  final int to;
  final String place;
}

/// Festivais do jogo, digitados à mão (mesma lista de `src/data/festivals.ts`).
const festivals = <Festival>[
  Festival('Festival dos Ovos', Season.spring, 13, 13, 'Vila Pelicanos'),
  Festival('Festival do Deserto', Season.spring, 15, 17, 'Deserto Calico'),
  Festival('Dança das Flores', Season.spring, 24, 24, 'Floresta Cindersap'),
  Festival('Luau', Season.summer, 11, 11, 'Praia'),
  Festival('Torneio de Trutas', Season.summer, 20, 21, 'Floresta Cindersap'),
  Festival('Dança das Águas-vivas do Luar', Season.summer, 28, 28, 'Praia'),
  Festival('Feira do Vale Stardew', Season.fall, 16, 16, 'Vila Pelicanos'),
  Festival('Véspera dos Espíritos', Season.fall, 27, 27, 'Vila Pelicanos'),
  Festival('Festival do Gelo', Season.winter, 8, 8, 'Floresta Cindersap'),
  Festival('Festival da Lula', Season.winter, 12, 13, 'Praia'),
  Festival('Mercado Noturno', Season.winter, 15, 17, 'Praia'),
  Festival('Festa da Estrela de Inverno', Season.winter, 25, 25, 'Vila Pelicanos'),
];

class DayEvents {
  const DayEvents(this.day, this.festivals, this.birthdays);

  final int day;
  final List<Festival> festivals;
  final List<Villager> birthdays;

  bool get isEmpty => festivals.isEmpty && birthdays.isEmpty;
}

DayEvents eventsOn(Season season, int day, List<Villager> villagers) => DayEvents(
  day,
  festivals.where((f) => f.season == season && day >= f.from && day <= f.to).toList(),
  villagers.where((v) => v.season == season && v.day == day).toList(),
);

/// Próximos dias com algo marcado, depois de [from], com quantos dias faltam.
List<(int, DayEvents)> upcomingEvents(GameDay from, List<Villager> villagers, {int count = 3}) {
  final found = <(int, DayEvents)>[];
  var day = from;
  for (var ahead = 1; ahead < daysInSeason * Season.values.length && found.length < count; ahead++) {
    day = day.next;
    final events = eventsOn(day.season, day.day, villagers);
    if (!events.isEmpty) found.add((ahead, events));
  }
  return found;
}

/// Todos os dias da estação, em ordem.
List<DayEvents> seasonEvents(Season season, List<Villager> villagers) => [
  for (var d = 1; d <= daysInSeason; d++) eventsOn(season, d, villagers),
];

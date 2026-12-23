import 'text.dart';

const petMaxPoints = 1000;
const petHeartPoints = 200;
const petCuddlePoints = 12;
const petBowlPoints = 6;
const petNoBowlPenalty = 10;
const petGiftChance = 20;

/// Dias até a amizade máxima. Carinho dá 12 por dia; encher a tigela soma 6.
int petDaysToMax(int hearts, {required bool fillsBowl}) {
  final missing = petMaxPoints - hearts.clamp(0, 5) * petHeartPoints;
  return (missing / (petCuddlePoints + (fillsBowl ? petBowlPoints : 0))).ceil();
}

/// "84 dias (3 estações)".
String gameDaysLabel(int days) {
  if (days <= 0) return 'já está no máximo';
  final seasons = days ~/ 28, rest = days % 28;
  final restLabel = plural(rest, 'dia', 'dias');
  if (seasons == 0) return restLabel;
  return '$days dias (${[plural(seasons, 'estação', 'estações'), if (rest > 0) restLabel].join(' e ')})';
}

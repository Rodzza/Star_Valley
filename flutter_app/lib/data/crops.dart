import 'calendar.dart';

class Crop {
  const Crop({
    required this.name,
    required this.label,
    required this.seasons,
    required this.growthDays,
    required this.seedPrice,
    required this.sellPrice,
    this.regrowDays = 0,
    this.yieldPerHarvest = 1,
    this.energy,
  });

  factory Crop.fromJson(Map<String, dynamic> j, String label) => Crop(
    name: j['name'] as String,
    label: label,
    seasons: [for (final s in j['seasons'] as List) Season.values.byName(s as String)],
    growthDays: j['growthDays'] as int,
    seedPrice: j['seedPrice'] as int,
    sellPrice: j['sellPrice'] as int,
    regrowDays: j['regrowDays'] as int? ?? 0,
    yieldPerHarvest: j['yieldPerHarvest'] as num? ?? 1,
    energy: j['energy'] as int?,
  );

  final String name;
  final String label;
  final List<Season> seasons;
  final int growthDays;
  final int seedPrice;
  final int sellPrice;

  /// Dias entre colheitas das culturas que rebrotam; 0 = colhe uma vez.
  final int regrowDays;
  final num yieldPerHarvest;

  /// Ausente nas culturas que não se pode comer.
  final int? energy;
}

class CropPlan {
  const CropPlan(this.crop, this.harvests, this.firstDay, this.lastDay, this.profit, this.goldPerDay);

  final Crop crop;
  final int harvests;
  final int firstDay;
  final int lastDay;

  /// Receita menos a semente. Sem qualidade, profissões nem fertilizante.
  final num profit;
  final double goldPerDay;
}

/// Plantar no dia D uma cultura de N dias: primeira colheita em D + N. Só conta até o dia 28.
CropPlan? planCrop(Crop crop, int plantDay) {
  if (plantDay < 1 || plantDay > daysInSeason) return null;
  final first = plantDay + crop.growthDays;
  if (first > daysInSeason) return null;
  final extra = crop.regrowDays > 0 ? (daysInSeason - first) ~/ crop.regrowDays : 0;
  final last = first + extra * crop.regrowDays;
  final profit = (1 + extra) * crop.sellPrice * crop.yieldPerHarvest - crop.seedPrice;
  return CropPlan(crop, 1 + extra, first, last, profit, profit / (last - plantDay));
}

/// Culturas que ainda dão tempo de colher, da mais lucrativa por dia para a menos.
List<CropPlan> plantableCrops(List<Crop> crops, Season season, int plantDay) => season == Season.winter
    ? const []
    : ([
        for (final c in crops)
          if (c.seasons.contains(season)) ?planCrop(c, plantDay),
      ]..sort((a, b) => b.goldPerDay.compareTo(a.goldPerDay)));

typedef QualityRow = ({String label, int sell, int? energy, int? health});

/// Preço, energia e vida em cada qualidade, arredondando para baixo como o jogo. Porcentagens em
/// inteiros, para não errar no ponto flutuante.
List<QualityRow> qualityTable(Crop crop) => [
  for (final (label, sell, eat) in const [('Normal', 100, 100), ('Prata', 125, 140), ('Ouro', 150, 180), ('Irídio', 200, 260)])
    (
      label: label,
      sell: crop.sellPrice * sell ~/ 100,
      energy: (crop.energy ?? 0) > 0 ? crop.energy! * eat ~/ 100 : null,
      health: (crop.energy ?? 0) > 0 ? crop.energy! * 45 * eat ~/ 10000 : null,
    ),
];

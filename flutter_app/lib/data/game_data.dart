import 'dart:convert';

import 'package:flutter/services.dart';

import 'villagers.dart';

/// Página da wiki de onde veio um dado (exigido pela atribuição CC BY-SA).
class WikiSource {
  const WikiSource(this.name, this.url, this.historyUrl, this.revisedAt);

  static WikiSource? tryParse(String name, Object? json) => json is Map<String, dynamic>
      ? WikiSource(name, json['url'] as String, json['historyUrl'] as String, (json['revisedAt'] as String).substring(0, 10))
      : null;

  final String name;
  final String url;
  final String historyUrl;
  final String revisedAt;
}

/// Dados do jogo guardados dentro do app (`assets/dados`, cópia de `src/data`).
class GameData {
  const GameData({required this.villagers, required this.cropSources, required this.giftSources});

  final List<Villager> villagers;
  final List<WikiSource> cropSources;
  final List<WikiSource> giftSources;

  static Future<GameData> load([AssetBundle? bundle]) async {
    final b = bundle ?? rootBundle;
    Future<Map<String, dynamic>> read(String f) async => jsonDecode(await b.loadString('assets/dados/$f.json')) as Map<String, dynamic>;
    final [villagers, crops, gifts] = await Future.wait([read('villagers'), read('crops'), read('gifts')]);
    List<WikiSource> sources(Object? list) => [
      for (final e in (list as List).cast<Map<String, dynamic>>()) ?WikiSource.tryParse(e['name'] as String, e['source']),
    ];
    return GameData(
      villagers: [for (final v in villagers['villagers'] as List) Villager.fromJson(v as Map<String, dynamic>)],
      cropSources: sources(crops['crops']),
      giftSources: [?WikiSource.tryParse('Gifts (gostos universais)', gifts['universalSource']), ...sources(gifts['villagers'])],
    );
  }
}

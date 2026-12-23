import 'dart:convert';

import 'package:flutter/services.dart';

import 'catalog.dart';
import 'crops.dart';
import 'gifts.dart';
import 'text.dart';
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

/// Dados do jogo guardados dentro do app (`assets/dados`, gerados a partir de `src/data`).
class GameData {
  const GameData({
    required this.villagers,
    required this.gifts,
    required this.crops,
    required this.catalog,
    required this.cropSources,
    required this.giftSources,
  });

  factory GameData.fromJson({required Json villagers, required Json crops, required Json gifts, required Json catalog}) {
    List<WikiSource> sources(Object? list) => [
      for (final e in (list as List).cast<Json>()) ?WikiSource.tryParse(e['name'] as String, e['source']),
    ];
    final texts = Catalog.fromJson(catalog);
    return GameData(
      villagers: [for (final v in villagers['villagers'] as List) Villager.fromJson(v as Json)]
        ..sort((a, b) => compareText(displayName(a.name), displayName(b.name))),
      gifts: GiftData.fromJson(gifts),
      crops: [for (final c in (crops['crops'] as List).cast<Json>()) Crop.fromJson(c, texts.cropLabel(c['name'] as String))],
      catalog: texts,
      cropSources: sources(crops['crops']),
      giftSources: [?WikiSource.tryParse('Gifts (gostos universais)', gifts['universalSource']), ...sources(gifts['villagers'])],
    );
  }

  /// Em ordem alfabética do nome exibido.
  final List<Villager> villagers;
  final GiftData gifts;
  final List<Crop> crops;
  final Catalog catalog;
  final List<WikiSource> cropSources;
  final List<WikiSource> giftSources;

  Villager? villager(String name) => villagers.where((v) => v.name == name).firstOrNull;

  static Future<GameData> load([AssetBundle? bundle]) async {
    final b = bundle ?? rootBundle;
    Future<Json> read(String f) async => jsonDecode(await b.loadString('assets/dados/$f.json')) as Json;
    final [villagers, crops, gifts, catalog] = await Future.wait([read('villagers'), read('crops'), read('gifts'), read('catalogo')]);
    return GameData.fromJson(villagers: villagers, crops: crops, gifts: gifts, catalog: catalog);
  }
}

import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:stardew_notes/data/calendar.dart';
import 'package:stardew_notes/data/features.dart';
import 'package:stardew_notes/data/game_data.dart';
import 'package:stardew_notes/theme/game_colors.dart';
import 'package:stardew_notes/theme/palette.dart';
import 'package:stardew_notes/ui/pixel_icon.dart';
import 'package:stardew_notes/ui/portrait.dart';

import 'helpers.dart';

/// A versão em Flutter não pode se afastar da identidade e dos dados da versão web.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('cores iguais às da versão web', () {
    final css = '${webFile('styles/tokens.ts')}\n${webFile('styles/global.css')}'.toLowerCase();
    Color? find(RegExp r) {
      final m = r.firstMatch(css);
      return m == null ? null : Color(int.parse('ff${m[1]}', radix: 16));
    }

    const tokens = {
      'bg': Palette.bg, 'onbg': Palette.onBg, 'onbgmuted': Palette.onBgMuted, 'surface': Palette.surface,
      'surfacealt': Palette.surfaceAlt, 'text': Palette.text, 'textmuted': Palette.textMuted, 'accent': Palette.accent,
      'accenttext': Palette.accentText, 'warnbg': Palette.warnBg, 'warntext': Palette.warnText, 'border': Palette.wood,
    };
    tokens.forEach((name, color) => expect(find(RegExp("\\b$name: '#([0-9a-f]{6})'")), color, reason: name));
    const vars = {
      'wood': Palette.wood, 'gold': Palette.gold, 'paper': Palette.paper, 'ink': Palette.ink,
      'tile': Palette.tile, 'tile-label': Palette.tileLabel, 'cream': Palette.cream, 'heading': Palette.onBg,
    };
    vars.forEach((name, color) => expect(find(RegExp('--$name: #([0-9a-f]{6})')), color, reason: name));
  });

  test('todo texto tem contraste de pelo menos 4,5:1', () {
    for (final (name, fg, bg) in [...Palette.textPairs, ...gameTextPairs]) {
      expect(contrastRatio(fg, bg), greaterThanOrEqualTo(4.5), reason: name);
    }
  });

  test('funções com os mesmos ids, títulos, descrições e ordem', () {
    final web = RegExp(r"id: '(\w+)',\s*title: '([^']+)',\s*description: '([^']+)'").allMatches(webFile('features/registry.ts'));
    expect([for (final m in web) (m[1], m[2], m[3])], [for (final f in Feature.values) (f.name, f.title, f.description)]);
  });

  test('festivais iguais', () {
    final web = RegExp(r"name: '([^']+)', season: '(\w+)', from: (\d+), to: (\d+), place: '([^']+)'").allMatches(webFile('data/festivals.ts'));
    expect(
      [for (final m in web) '${m[1]}|${m[2]}|${m[3]}|${m[4]}|${m[5]}'],
      [for (final f in festivals) '${f.name}|${f.season.name}|${f.from}|${f.to}|${f.place}'],
    );
  });

  test('dados e ilustrações são cópias fiéis', () {
    for (final f in ['villagers', 'crops', 'gifts', 'perfectionLists']) {
      expect(File('assets/dados/$f.json').readAsStringSync(), webFile('data/$f.json'), reason: f);
    }
    for (final f in Directory('assets/icons').listSync().whereType<File>()) {
      expect(f.readAsBytesSync(), File('../src/${f.path}').readAsBytesSync(), reason: f.path);
    }
  });

  test('os dados do app carregam por inteiro', () async {
    final data = await GameData.load();
    expect(data.villagers.length, greaterThan(30));
    expect(data.cropSources, isNotEmpty);
    expect(data.giftSources.first.name, 'Gifts (gostos universais)');
    expect((data.catalog.recipes.length, data.catalog.buildings.length, data.catalog.skills.length), (81, 28, 5));
    for (final v in data.gifts.villagers) {
      expect(data.villager(v.name), isNotNull, reason: v.name);
    }
  });

  test('ícones em grade 12x12, iguais aos da versão web', () {
    final web = webFile('ui/PixelIcon.tsx');
    for (final name in PixelIconName.values) {
      final grid = iconGrids[name]!;
      expect(grid.length, 12, reason: name.name);
      expect(grid.every((r) => r.length == 12), isTrue, reason: name.name);
      final m = RegExp('  ${name.name}: \\[(.*?)\\]', dotAll: true).firstMatch(web)!;
      expect(RegExp("'([^']+)'").allMatches(m[1]!).map((r) => r[1]), grid, reason: name.name);
    }
  });

  test('cada morador mantém a cor do avatar', () {
    // Valores calculados com a função `hue` de src/ui/Portrait.tsx.
    expect([portraitHue('Abigail'), portraitHue('Leah'), portraitHue('Wizard')], [141, 168, 235]);
  });
}

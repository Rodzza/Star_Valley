import 'dart:convert';
import 'dart:io';

import 'package:stardew_notes/save/perfection.dart';

final lists = PerfectionLists(jsonDecode(File('assets/dados/perfectionLists.json').readAsStringSync()) as Map<String, dynamic>);

String dict(Iterable<(String, String)> entries) =>
    [for (final (k, v) in entries) '<item><key><string>$k</string></key><value>$v</value></item>'].join();
String ints(int n) => '<int>$n</int>';
const fishValue = '<ArrayOfInt><int>3</int><int>20</int></ArrayOfInt>';

String _friend(int points, String status) => '<Friendship><Points>$points</Points><Status>$status</Status></Friendship>';

/// O mesmo save de exemplo de `src/save/parseSave.test.ts`.
String mainSave({int fish = 10, int cooked = 20, int crafted = 30, int shipped = 77, bool complete = false}) {
  String take(List<String> list, int n, String value, [String prefix = '']) => dict(list.take(n).map((id) => ('$prefix$id', value)));
  final monsters = complete
      ? dict([
          for (final g in lists.monsterGoals.entries)
            (lists.monsterCategories.entries.firstWhere((c) => c.value == g.key).key, ints(g.value)),
        ])
      : dict([('Green Slime', ints(5))]);
  final mail = complete ? stardropFlags : ['CF_Fair', 'museumComplete'];
  return '''<?xml version="1.0" encoding="utf-8"?>
<SaveGame xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
  <player>
    <items><Item><name>Axe</name></Item></items>
    <name>Rodrigo</name>
    <farmName>Vale &amp; Cia</farmName>
    <farmingLevel>10</farmingLevel><miningLevel>10</miningLevel><combatLevel>5</combatLevel>
    <foragingLevel>10</foragingLevel><fishingLevel>10</fishingLevel><luckLevel>0</luckLevel>
    <questLog>
      <Quest xsi:type="FishingQuest">
        <questTitle>Catch a Pufferfish</questTitle>
        <questDescription>Caitlin needs a Pufferfish.</questDescription>
        <currentObjective>Catch Pufferfish</currentObjective>
        <daysLeft>3</daysLeft>
      </Quest>
      <Quest xsi:type="Quest"><questTitle>Introductions</questTitle><questDescription>Meet people.</questDescription></Quest>
    </questLog>
    <mailReceived>${mail.map((m) => '<string>$m</string>').join()}<string>other</string></mailReceived>
    <stats><specificMonstersKilled>$monsters</specificMonstersKilled></stats>
    <fishCaught>${take(lists.fish, fish, fishValue, '(O)')}</fishCaught>
    <recipesCooked>${take(lists.cooking, cooked, ints(1))}</recipesCooked>
    <craftingRecipes>${take(lists.crafting, crafted, ints(2))}${dict([('Never', ints(0))])}</craftingRecipes>
    <basicShipped>${take(lists.shipped, shipped, ints(5))}</basicShipped>
    <friendshipData>${dict([
    ('Pierre', _friend(2500, 'Friendly')),
    ('Abigail', _friend(2000, 'Friendly')),
    ('Penny', _friend(2000, 'Dating')),
    ('Sam', _friend(900, 'Friendly')),
  ])}</friendshipData>
  </player>
  <currentSeason>fall</currentSeason><dayOfMonth>12</dayOfMonth><year>2</year>
  <goldenWalnutsFound>65</goldenWalnutsFound><perfectionWaivers>2</perfectionWaivers>
  <locations><GameLocation><buildings>
    <Building><buildingType>Earth Obelisk</buildingType></Building>
    <Building><buildingType>Gold Clock</buildingType></Building>
    <Building><buildingType>Barn</buildingType></Building>
  </buildings></GameLocation></locations>
</SaveGame>''';
}

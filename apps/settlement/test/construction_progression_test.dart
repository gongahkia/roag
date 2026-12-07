import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/construction_progression.dart';
import 'package:roag_settlement/construction_catalogue.dart';
import 'package:roag_settlement/world_creation.dart';
import 'package:roag_settlement/technology.dart';

void main() {
  SettlementRegion fresh([PlayMode mode = PlayMode.survival]) => WorldDraft(
    '202',
    EnvironmentPreset.plains,
    mode,
    true,
  ).createRegion(guidedConstruction: true);
  test('guided tools belong to construction families and the old Creative catalogue has no duplicates', () {
    final covered = {
      ...ConstructionProgression.starter,
      ...ConstructionProgression.direct.keys,
      ...ConstructionProgression.sources.keys,
      Tool.mineDepot,
      Tool.mineTrack,
    };
    expect(
      covered,
      Tool.values.toSet().difference({
        ...Technology.districtClinics.tools,
        ...Technology.mountainSurveying.tools,
        ...Technology.retainingWorks.tools,
        Tool.councilHouse,
      }),
    );
    final r = fresh(PlayMode.creative),
        tools = ConstructionCatalogue.available(r).values
            .expand((e) => e)
            .toList();
    expect(tools.toSet(), Tool.values.toSet());
    expect(tools.length, Tool.values.length);
    expect(Tool.values.every(r.toolAvailable), isTrue);
  });
  test('new Survival starts compact and discoveries unlock complete themed families', () {
    final r = fresh();
    expect(r.constructionVersion, 1);
    expect(
      Tool.values.where(r.toolAvailable).toSet(),
      ConstructionProgression.starter,
    );
    expect(
      ConstructionCatalogue.available(r)['Start here'],
      ConstructionCatalogue.basics,
    );
    expect(r.toolAvailable(Tool.rowHouse), isFalse);
    r.discoveries.add(Discovery.commons);
    expect(r.toolAvailable(Tool.rowHouse), isTrue);
    expect(r.toolAvailable(Tool.commons), isTrue);
    expect(r.toolAvailable(Tool.forge), isFalse);
    final restored = SettlementRegion.decode(r.encode());
    expect(restored.encode(), r.encode());
    expect(restored.toolAvailable(Tool.rowHouse), isTrue);
  });
  test('old saves retain their full base catalogue without gaining unchosen discoveries', () {
    final raw = jsonDecode(fresh().encode()) as Map<String, dynamic>;
    raw.remove('constructionVersion');
    final old = SettlementRegion.decode(jsonEncode(raw)),
        encoded = old.encode();
    expect(old.constructionVersion, 0);
    expect(old.toolAvailable(Tool.rowHouse), isTrue);
    expect(old.toolAvailable(Tool.forge), isTrue);
    expect(old.toolAvailable(Tool.commons), isFalse);
    expect(SettlementRegion.decode(encoded).encode(), encoded);
    expect(jsonDecode(encoded).containsKey('constructionVersion'), isFalse);
  });
  test('unknown and malformed policy versions are rejected', () {
    for (final version in [0, 5, 1.0, '1', null]) {
      final raw = jsonDecode(fresh().encode());
      raw['constructionVersion'] = version;
      expect(
        () => SettlementRegion.decode(jsonEncode(raw)),
        throwsFormatException,
      );
    }
  });
  test('locked construction cannot charge and an unlocked placement retains ordinary Undo', () {
    final r = fresh(), c = r.capital.colony, s = c.session, money = s.money;
    s.beginStroke(Tool.rowHouse, const Cell(2, 14));
    expect(s.finishStroke(), isFalse);
    expect(s.money, money);
    r.discoveries.add(Discovery.commons);
    s.beginStroke(Tool.rowHouse, const Cell(2, 14));
    expect(s.finishStroke(), isTrue);
    expect(s.money, money - 5000);
    expect(s.undo(), isTrue);
    expect(s.money, money);
  });
}

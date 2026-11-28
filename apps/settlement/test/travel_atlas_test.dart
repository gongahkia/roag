import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/interior.dart';
import 'package:roag_settlement/model.dart';

void main() {
  test('six accepted atlas crops are loaded as separate native Reading Room illustrations', () {
    final ledger = jsonDecode(
      File('../../docs/world-builder/sprite-selections/round-03-plan.json')
          .readAsStringSync(),
    );
    final frames = jsonDecode(
      File('assets/manifest.json').readAsStringSync(),
    )['frames'];
    final rows = (ledger['sprites'] as List)
        .where((r) => r['slice'] == 'travel-atlas')
        .toList();
    final plan = InteriorPlan(InteriorKind.building, place: Place.readingRoom);
    expect(rows, hasLength(6));
    for (final r in rows) {
      final binding = r['binding'];
      expect(frames[binding]['id'], r['id']);
      expect(frames[binding]['rect'], r['rect']);
      expect(r['rect'].skip(2), [12, 12]);
      expect(InteriorPlan.sprites, contains(binding));
      final object = plan.objects.singleWhere((o) => o.sprite == binding);
      expect(object.label, endsWith(' illustration'));
      expect(plan.contains(object.cell), isTrue);
      expect(plan.edge(object.cell), isFalse);
      expect(InteriorPlan.actorCells, isNot(contains(object.cell)));
      expect(plan.objects.where((o) => o.cell == object.cell), hasLength(1));
    }
  });
}

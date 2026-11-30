import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/json_fragment.dart';
import 'package:roag_settlement/model.dart';

import 'colony_test.dart' show village, paint;

void main() {
  test(
    'fragments preserve canonical escaping, nulls, numeric forms and order',
    () {
      final values = <String, Object?>{
        'unicode': '森林 🏘️ " \\ \n',
        'zero': -0.0,
        'fraction': 1.25,
        'nil': null,
        'array': [{}, [], true, 42],
      };
      expect(JsonFragment.object(values).text, jsonEncode(values));
      expect(
        JsonFragment.object({
          'a': JsonFragment.value(values),
          'b': JsonFragment.array([
            JsonFragment.value(null),
            JsonFragment.object(values),
          ]),
        }).text,
        jsonEncode({
          'a': values,
          'b': [null, values],
        }),
      );
    },
  );
  test('terrain cache follows edits and Undo while public JSON remains independent', () {
    final c = village(), original = c.encode();
    final terrain = c.world.toJson();
    (terrain['lots'] as List).clear();
    expect(c.encode(), original);
    paint(c, Tool.remove, const Cell(2, 15));
    final changed = c.encode();
    expect(changed, isNot(original));
    expect(c.session.undo(), isTrue);
    c.reconcile(c.session.world);
    final restored = c.encode();
    expect(jsonDecode(restored)['lots'], jsonDecode(original)['lots']);
    c.clock += .05;
    expect(c.encode(), isNot(restored));
  });
}

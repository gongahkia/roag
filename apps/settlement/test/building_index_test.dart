import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/model.dart';

import 'colony_test.dart' show village, paint;

void main() {
  test('building indexes retain original query order and follow edits/Undo without entering saved state', () {
    final c = village(), original = c.world, text = original.encode();
    void check(Landscape world) {
      for (final kind in Place.values) {
        final List<MapEntry<String, Cell>> actual =
            world.placesByKind[kind] ?? const [];
        expect(
          actual.map((e) => e.key),
          world.places.entries
              .where((e) => world.at(e.value).place == kind)
              .map((e) => e.key),
        );
      }
      expect(
        world.workplaces.map((e) => e.key),
        world.places.entries
            .where((e) => world.at(e.value).place!.workCapacity > 0)
            .map((e) => e.key),
      );
    }

    check(original);
    expect(original.encode(), text);
    expect(
      () => original.placesByKind[Place.garden]!.clear(),
      throwsUnsupportedError,
    );
    final garden = c.places(Place.garden).first.value;
    paint(c, Tool.remove, garden);
    check(c.world);
    expect(c.places(Place.garden), isEmpty);
    expect(c.session.undo(), isTrue);
    c.reconcile(c.session.world);
    check(c.world);
    expect(
      c.places(Place.garden).length,
      original.placesByKind[Place.garden]!.length,
    );
    expect(original.encode(), text);
  });
}

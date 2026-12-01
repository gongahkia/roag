import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/resident_presentation.dart';
import 'package:roag_settlement/residents.dart';

import 'reference_resident_presentation.dart';

void main() {
  test('cached standing slots preserve every pose across changing inputs', () {
    final current = ResidentPresentation(),
        reference = ReferenceResidentPresentation();
    final random = Random(202);
    final people = List.generate(
      80,
      (i) => Resident('person-$i', Cell(i % 6, i ~/ 6), Activity.socialising),
    );
    for (var frame = 0; frame < 1200; frame++) {
      final r = people[random.nextInt(people.length)];
      switch (frame % 6) {
        case 0:
          r.cell = Cell(random.nextInt(6), random.nextInt(6));
        case 1:
          r.route.clear();
          if (frame % 4 == 1) r.route.add(const Cell(10, 10));
        case 2:
          r.active = !r.active;
        case 3:
          r.activity = Activity.values[random.nextInt(Activity.values.length)];
        case 4:
          people.shuffle(random);
        case 5:
          r.x += .1;
          r.y -= .2;
      }
      final visible = people.take(20 + frame % 61);
      current.update(1 / 60, visible);
      reference.update(1 / 60, visible);
      for (final p in people) {
        final a = current.pose(p), b = reference.pose(p);
        expect(
          (a.feet, a.lift, a.lean, a.facing, a.gesture),
          (b.feet, b.lift, b.lean, b.facing, b.gesture),
        );
      }
    }
  });
  test(
    'moving cell changes and animation time do not rebuild standing slots',
    () {
      final presentation = ResidentPresentation();
      final moving = Resident('moving', const Cell(0, 0), Activity.workTravel)
        ..route.add(const Cell(8, 0));
      final standing = Resident(
        'standing',
        const Cell(3, 3),
        Activity.socialising,
      );
      for (var frame = 0; frame < 120; frame++) {
        moving.cell = Cell(frame, 0);
        presentation.update(1 / 60, [moving, standing]);
      }
      expect(presentation.slotRefreshes, 1);
      expect(presentation.time, closeTo(2, 1e-9));
      moving.route.clear();
      presentation.update(1 / 60, [moving, standing]);
      expect(presentation.slotRefreshes, 2);
    },
  );
}

// measure a three-row road plan, its restored preview and 60 seconds of work.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/model.dart';

void main() {
  test('a 237-tile road queue keeps building across reloads', () {
    for (var sample = 0; sample < 4; sample++) {
      final town = Colony(
        LandscapeSession(
          Landscape(202, 80, 60, [
            for (int n = 0; n < 4800; n++) Lot(path: n == 2400),
          ]),
        )..unlimited = true,
      );
      final watch = Stopwatch()..start();
      town.construction.begin(Tool.path, const Cell(1, 30));
      final stroke = town.session.stroke!;
      for (final cell in [
        const Cell(79, 30),
        const Cell(79, 31),
        const Cell(1, 31),
        const Cell(1, 32),
        const Cell(79, 32),
      ]) {
        stroke.paintTo(cell);
      }
      final drag = watch.elapsedMilliseconds;
      expect(town.construction.queueStroke(), isTrue);
      final enqueue = watch.elapsedMilliseconds - drag;
      final orders = town.construction.orders.length;
      expect(orders, 237);
      final copy = Colony.decode(town.encode());
      watch.reset();
      copy.construction.projectedWorld;
      final preview = watch.elapsedMilliseconds;
      watch.reset();
      for (int j = 0; j < 1200; j++) {
        copy.update(.05);
      }
      stdout.writeln(
        'queue $orders drag $drag enqueue $enqueue preview $preview simulation ${watch.elapsedMilliseconds} left ${copy.construction.orders.length}',
      );
      expect(copy.construction.orders.length, inExclusiveRange(0, orders));
      expect(Colony.decode(copy.encode()).encode(), copy.encode());
    }
  });
}

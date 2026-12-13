import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/build_planning.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/rules.dart';

import 'colony_test.dart' show advance, ordinaryClimate, paint, village;

void main() {
  const a = Cell(2, 14), b = Cell(3, 14), c = Cell(4, 14), d = Cell(5, 14);
  Colony start() =>
      ordinaryClimate(Colony(LandscapeSession(Landscape.create(202))));

  test(
    'scattered plots do not join up, charge or enter a save until confirmed',
    () {
      final town = start(), initial = town.encode();
      final selection = BuildSelection(town, Tool.cottage)
        ..toggle(a)
        ..toggle(d);
      expect(selection.stroke.changed, {a, d});
      selection.addRow(c, d);
      expect(selection.stroke.changed, {a, c, d});
      selection.toggle(c);
      expect(selection.stroke.changed, {a, d});
      expect(selection.stroke.price, 10000);
      expect(town.encode(), initial);
      expect(town.session.stroke, isNull);
      expect(selection.prepare(), isTrue);
      expect(town.construction.queueStroke(), isTrue);
      expect(town.session.money, Rules.startingMoney - 10000);
      final copy = Colony.decode(town.encode());
      expect(copy.construction.orders.map((o) => o.intent.cell), [a, d]);
      advance(copy, 35);
      expect(copy.world.cottages.values.toSet(), {a, d});
    },
  );

  test('a previous job can finish during selection and cannot be refunded', () {
    final town = start(), board = town.construction;
    board.begin(Tool.cottage, a);
    expect(board.queueStroke(), isTrue);
    final paid = PlannedGroup(town, 0);
    final selection = BuildSelection(town, Tool.cottage)..toggle(c);
    advance(town, 20);
    expect(town.world.at(a).cottage, isNotNull);
    expect(paid.remaining, isEmpty);
    expect(paid.cancel(), 0);
    expect(selection.prepare(), isTrue);
    expect(board.queueStroke(), isTrue);
    expect(board.orders.single.intent.cell, c);
  });

  test('undo keeps completed work, other groups and a replacement on the same site', () {
    final town = start(), board = town.construction;
    board.begin(Tool.cottage, a);
    town.session.stroke!.paintTo(d);
    expect(board.queueStroke(), isTrue);
    final group = PlannedGroup(town, 0);
    for (var i = 0; i < 600 && board.orders.length == 4; i++) {
      town.update(.05);
    }
    expect(board.orders, hasLength(3));
    expect(board.cancelAt(b), isTrue);
    board.begin(Tool.cottage, b);
    expect(board.queueStroke(), isTrue);
    final balance = town.session.money;
    expect(group.remaining, hasLength(2));
    expect(group.cancel(), 10000);
    expect(group.cancel(), 0);
    expect(town.session.money, balance + 10000);
    expect(board.orders.single.intent.cell, b);
    expect(town.world.at(a).cottage, isNotNull);
    expect(Colony.decode(town.encode()).encode(), town.encode());
  });

  test(
    'a changed budget requires review and never silently charges a subset',
    () {
      final town = start();
      final draft = BuildSelection(town, Tool.cottage)
        ..toggle(a)
        ..toggle(d);
      town.session.money = 5000;
      expect(draft.prepare(), isFalse);
      expect(town.session.stroke, isNull);
      expect(town.construction.orders, isEmpty);
      expect(town.session.money, 5000);
      expect(draft.stroke.changed, {a});
      expect(draft.prepare(), isTrue);
      expect(town.construction.queueStroke(), isTrue);
      expect(town.session.money, 0);
    },
  );

  test(
    'a missing planned road invalidates its dependent homes before spending',
    () {
      final town = start(), board = town.construction;
      const road = Cell(8, 15);
      board.begin(Tool.path, road);
      expect(board.queueStroke(), isTrue);
      final draft = BuildSelection(town, Tool.cottage)
        ..toggle(const Cell(8, 14));
      expect(draft.stroke.changed, hasLength(1));
      expect(board.cancelAt(road), isTrue);
      expect(draft.prepare(), isFalse);
      expect(town.session.stroke, isNull);
      expect(town.session.money, Rules.startingMoney);
      expect(draft.stroke.changed, isEmpty);
    },
  );

  test('demolish from the far end even when marking from the entrance', () {
    final town = start();
    const inner = Cell(4, 15), end = Cell(7, 15);
    final pick = BuildSelection(town, Tool.remove)..addRow(inner, end);
    expect(pick.stroke.changed.length, 4);
    expect(pick.prepare(), isTrue);
    orderRemovals(town.session.stroke);
    expect(town.construction.queueStroke(), isTrue);
    expect(town.construction.orders.map((job) => job.intent.cell.x), [
      7,
      6,
      5,
      4,
    ]);
    final copy = Colony.decode(town.encode());
    advance(copy, 45);
    expect(copy.construction.orders, isEmpty);
    for (final cell in cardinalStroke(inner, end)) {
      expect(copy.world.at(cell).path, isFalse);
    }
    expect(copy.world.at(const Cell(3, 15)).path, isTrue);
  });

  test('a dragged side street comes down after the buildings that need it', () {
    final town = village(), board = town.construction;
    board.begin(Tool.remove, const Cell(3, 15));
    town.session.stroke!
      ..paintTo(const Cell(5, 15))
      ..paintTo(d);
    orderRemovals(town.session.stroke);
    expect(town.construction.queueStroke(), isTrue);
    expect(board.orders.map((order) => order.intent.cell), [
      d,
      const Cell(5, 15),
      const Cell(4, 15),
      const Cell(3, 15),
    ]);
    advance(town, 50);
    expect(board.orders, isEmpty);
    expect(town.world.at(d).cottage, isNull);
    expect(town.world.at(c).cottage, isNotNull);
    expect(town.world.access(c), isNull);
    final copy = Colony.decode(town.encode());
    expect(copy.people.values.every((p) => p.cell.x > 5), isTrue);
    expect(copy.people.values.where(copy.connected), isEmpty);
    copy.construction.begin(Tool.path, const Cell(3, 15));
    copy.session.stroke!.paintTo(const Cell(5, 15));
    expect(copy.construction.queueStroke(), isTrue);
    advance(copy, .75);
    expect(copy.construction.charterWorker, isNotNull);
    final rebuilding = Colony.decode(copy.encode());
    advance(rebuilding, 32);
    expect(rebuilding.construction.orders, isEmpty);
    expect(rebuilding.people.values.every(rebuilding.connected), isTrue);
    expect(rebuilding.world.access(c), isNotNull);
    expect(rebuilding.workEarned, greaterThan(copy.workEarned));
  });

  test('separate removals leave other homes, point out road damage and block duplicates', () {
    final town = village();
    final demolition = BuildSelection(town, Tool.remove)
      ..toggle(a)
      ..toggle(d);
    expect(demolition.stroke.changed, {a, d});
    expect(newlyCutOff(demolition.stroke), 0);
    expect(demolition.prepare(), isTrue);
    expect(town.construction.queueStroke(), isTrue);
    final copy = Colony.decode(town.encode());
    final duplicate = BuildSelection(copy, Tool.remove)..toggle(a);
    expect(duplicate.stroke.changed, isEmpty);
    expect(duplicate.prepare(), isFalse);
    advance(copy, 35);
    expect(copy.world.cottages.values.toSet(), {b, c});
    final cut = BuildSelection(copy, Tool.remove)..toggle(const Cell(2, 15));
    expect(newlyCutOff(cut.stroke), 2);
    expect(copy.world.at(const Cell(2, 15)).path, isTrue);
  });

  test(
    'a replacement building is not removed on behalf of its predecessor',
    () {
      final town = village();
      final selection = BuildSelection(town, Tool.remove)..toggle(a);
      paint(town, Tool.remove, a);
      paint(town, Tool.cottage, a);
      expect(selection.prepare(), isFalse);
      expect(town.construction.orders, isEmpty);
    },
  );
}

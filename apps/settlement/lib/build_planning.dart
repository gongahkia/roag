import 'colony.dart';
import 'model.dart';

// A draft belongs to the player. Keeping it out of session.stroke lets the
// crew finish previously paid work while the player looks for the next site.
class BuildSelection {
  BuildSelection(this.town, this.tool) : assert(tool != Tool.bridge) {
    stroke = _empty();
  }

  final Colony town;
  final Tool tool;
  late BrushStroke stroke;

  BrushStroke _empty() {
    final session = town.session;
    return BrushStroke(
      town.construction.projectedWorld,
      tool,
      budget: session.money,
      free: session.unlimited,
      conditions: session.conditions,
      unsafe: session.unsafeBuilding,
      available: session.available,
      mountainCrew: session.mountainCrew,
    );
  }

  void _add(Cell cell) {
    if (stroke.changed.contains(cell) || !stroke.staged.contains(cell)) return;
    final board = town.construction;
    final issue = board.orderAt(cell) != null
        ? 'Work is already planned here.'
        : board.orders.length + stroke.intents.length >= ConstructionBoard.limit
        ? 'The construction queue is full.'
        : board.siteIssue(
            tool == Tool.remove ? stroke.before : stroke.staged,
            ConstructionIntent(tool, cell, 0),
          );
    if (issue != null) {
      stroke.firstInvalid ??= Placement(stroke.staged, null, cell, issue);
      return;
    }
    // A new drag or an isolated tap must not paint over the intervening lots.
    stroke.last = null;
    stroke.paintTo(cell);
  }

  void toggle(Cell cell) {
    if (stroke.changed.contains(cell)) {
      _rebuild(stroke.changed.where((c) => c != cell));
    } else {
      stroke.firstInvalid = null;
      _add(cell);
    }
  }

  void addRow(Cell from, Cell to) {
    for (final cell in cardinalStroke(from, to)) {
      _add(cell);
    }
  }

  void _rebuild(Iterable<Cell> cells) {
    stroke = _empty();
    cells.forEach(_add);
  }

  // Check occupancy, access, repair costs and the actual treasury again.
  // A price or site change needs another look before we take any money.
  bool prepare() {
    if (town.session.stroke != null) return false;
    final previous = stroke;
    final current = town.construction.projectedWorld;
    _rebuild(
      previous.changed.where((cell) {
        final before = previous.before;
        return current.contains(cell) &&
            (tool != Tool.remove && tool != Tool.repair ||
                before.at(cell).buildingId == current.at(cell).buildingId);
      }),
    );
    if (stroke.intents.isEmpty ||
        previous.intents.length != stroke.intents.length ||
        previous.price != stroke.price) {
      return false;
    }
    town.session.stroke = stroke;
    return true;
  }
}

// Leave the approaches intact until the crew has reached each site.
// The connected road traversal visits the entrance before its branches.
void orderRemovals(BrushStroke? stroke) {
  if (stroke == null ||
      stroke.tool != Tool.remove ||
      stroke.intents.length < 2) {
    return;
  }
  final paths = stroke.before.activePaths;
  final roads = {
    for (final order in stroke.intents)
      if (paths.contains(order.cell)) order.cell: order,
  };
  if (roads.isEmpty) return;
  final outward = [for (final cell in paths) ?roads[cell]];
  stroke.intents
    ..removeWhere((order) => roads.containsKey(order.cell))
    ..addAll(outward.reversed);
}

// Remember the actual orders, not coordinates. A later plan at the same site
// belongs to a different stroke, even if the player chose the same tool.
class PlannedGroup {
  PlannedGroup(this.town, int first)
    : orders = town.construction.orders.sublist(first);

  final Colony town;
  final List<ConstructionOrder> orders;

  Iterable<ConstructionOrder> get remaining {
    final live = town.construction.orders.toSet();
    return orders.where(live.contains);
  }

  int cancel() {
    final board = town.construction;
    var refund = 0;
    for (final order in orders.reversed) {
      final cell = order.intent.cell;
      if (identical(board.orderAt(cell), order) && board.cancelAt(cell)) {
        refund += order.intent.price;
      }
    }
    return refund;
  }
}

int newlyCutOff(BrushStroke stroke) {
  if (stroke.tool != Tool.remove) return 0;
  final before = stroke.before, after = stroke.staged;
  return after.cottages.values
      .where(
        (cell) => after.access(cell) == null && before.access(cell) != null,
      )
      .length;
}

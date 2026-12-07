import 'model.dart';
import 'field_journal.dart';
import 'craft_commissions.dart';
import 'frontier_life_art.dart';
import 'district_art.dart';

class FurnishingKind {
  final String id, label;
  final String? finish;
  final Place workshop;
  final List<(String, Cell)> pieces;
  const FurnishingKind(
    this.id,
    this.label,
    this.pieces, {
    this.finish,
    this.workshop = Place.carpenter,
  });
}

abstract final class RoomArt {
  static const workshops = {
    Place.carpenter,
    Place.alchemist,
    Place.jeweller,
    Place.tailor,
  };
  static String crop(int r, int c) =>
      'home-r${r.toString().padLeft(2, '0')}-c${c.toString().padLeft(3, '0')}';
  static final kinds = <FurnishingKind>[
    for (final c in [0, 1, 2, 5, 6])
      FurnishingKind(
        'brick-$c',
        c == 6 ? 'Weathered masonry (deliberate finish)' : 'Masonry ${c + 1}',
        [(crop(3, c), const Cell(0, 0))],
        finish: 'wall',
      ),
    for (final c in [1, 2])
      FurnishingKind('timber-$c', 'Timber wall $c', [
        (crop(4, c), const Cell(0, 0)),
      ], finish: 'wall'),
    for (final c in [3, 4])
      FurnishingKind('brick-window-$c', 'Masonry window ${c - 2}', [
        (crop(3, c), const Cell(0, 0)),
      ], finish: 'window'),
    for (final c in [3, 8, 9, 13, 14, 15])
      FurnishingKind('timber-window-$c', 'Timber window $c', [
        (crop(4, c), const Cell(0, 0)),
      ], finish: 'window'),
    for (final c in [16, 17, 18])
      FurnishingKind('arch-$c', 'Arched opening ${c - 15}', [
        (crop(3, c), const Cell(0, 0)),
      ], finish: 'door'),
    for (final c in [0, 1, 4, 5])
      FurnishingKind('door-$c', 'Door treatment $c', [
        (crop(1, c), const Cell(0, 0)),
      ], finish: 'door'),
    FurnishingKind('parquet', 'Parquet floor', [
      (crop(5, 8), const Cell(0, 0)),
    ], finish: 'floor'),
    FurnishingKind('long-table', 'Long table', [
      (crop(35, 0), const Cell(0, 0)),
      (crop(35, 1), const Cell(1, 0)),
      (crop(35, 2), const Cell(2, 0)),
    ]),
    FurnishingKind('showcase', 'Showcase table', [
      (crop(35, 3), const Cell(0, 0)),
      (crop(35, 4), const Cell(1, 0)),
      (crop(35, 7), const Cell(2, 0)),
    ]),
    FurnishingKind('broad-table', 'Broad table', [
      (crop(35, 8), const Cell(0, 0)),
      (crop(35, 10), const Cell(1, 0)),
      (crop(35, 9), const Cell(2, 0)),
      (crop(35, 14), const Cell(0, 1)),
      (crop(35, 14), const Cell(1, 1)),
      (crop(35, 14), const Cell(2, 1)),
      (crop(35, 12), const Cell(0, 2)),
      (crop(35, 11), const Cell(1, 2)),
      (crop(35, 13), const Cell(2, 2)),
    ]),
    for (final c in [17, 19, 20])
      FurnishingKind(
        'small-table-$c',
        c == 20 ? 'Timber slab / tabletop' : 'Small table $c',
        [(crop(35, c), const Cell(0, 0))],
      ),
    FurnishingKind('high-back', 'Tall-backed furnishing', [
      (crop(36, 18), const Cell(0, 0)),
    ]),
    FurnishingKind('camp-canopy', 'Canvas camp enclosure (three by three)', [
      for (final e in FrontierLifeArt.tent.entries) (e.value, e.key),
    ], workshop: Place.tailor),
    FurnishingKind('living-vines', 'Living vine screen (two by three)', [
      for (final e in FrontierLifeArt.vines.entries) (e.value, e.key),
    ]),
    for (var i = 0; i < 5; i++)
      FurnishingKind(
        'regional-column-$i',
        '${FrontierLifeArt.landmarkNames[i]} (three cells high)',
        [for (final e in FrontierLifeArt.landmark(i).entries) (e.value, e.key)],
      ),
    for (var row = 0; row < 3; row++)
      FurnishingKind(
        'weathered-masonry-$row',
        'Weathered masonry band ${row + 1}',
        [
          for (var col = 0; col < 3; col++)
            (FrontierLifeArt.crop(2 + row, 22 + col), Cell(col, 0)),
        ],
      ),
    for (final sprite in [
      ...FrontierLifeArt.dining,
      ...FrontierLifeArt.signs,
      ...FrontierLifeArt.fixtures,
    ])
      FurnishingKind(sprite, FrontierLifeArt.labels[sprite]!, [
        (sprite, const Cell(0, 0)),
      ]),
    for (final e in DistrictArt.labels.entries)
      if (!DistrictArt.overview.contains(e.key) &&
          !DistrictArt.web.containsValue(e.key) &&
          !DistrictArt.horizontalChain.containsValue(e.key) &&
          !DistrictArt.verticalChain.containsValue(e.key))
        FurnishingKind(
          e.key,
          e.value,
          [(e.key, const Cell(0, 0))],
          finish: e.key.startsWith('district-r01-')
              ? 'door'
              : e.key.startsWith('district-r03-') ||
                    e.key.startsWith('district-r04-')
              ? 'wall'
              : e.key == DistrictArt.crop(5, 12) ||
                    e.key == DistrictArt.crop(6, 1)
              ? 'floor'
              : null,
        ),
    FurnishingKind('district-web', 'Webbed ruin screen', [
      for (final e in DistrictArt.web.entries) (e.value, e.key),
    ]),
    FurnishingKind('district-chain-h', 'Horizontal linked span', [
      for (final e in DistrictArt.horizontalChain.entries) (e.value, e.key),
    ]),
    FurnishingKind('district-chain-v', 'Hanging linked span', [
      for (final e in DistrictArt.verticalChain.entries) (e.value, e.key),
    ]),
    for (final design in CraftArt.designs)
      FurnishingKind('craft-${design.id}', design.label, [
        (design.sprite, const Cell(0, 0)),
      ], workshop: design.workshop),
    FurnishingKind('research-serving-board', 'Kitchen serving board', [
      (FrontierLifeArt.dining[3], const Cell(0, 0)),
      (FrontierLifeArt.dining[6], const Cell(1, 0)),
    ]),
    FurnishingKind('research-inn-setting', 'Inn table setting', [
      (FrontierLifeArt.dining[2], const Cell(0, 0)),
      (FrontierLifeArt.dining[5], const Cell(1, 0)),
      (FrontierLifeArt.dining[7], const Cell(2, 0)),
    ]),
    FurnishingKind(
      'research-festival-display',
      'Festival hospitality display',
      [
        (FrontierLifeArt.dining[1], const Cell(0, 0)),
        (FrontierLifeArt.dining[9], const Cell(1, 0)),
        (FrontierLifeArt.fixtures[1], const Cell(2, 0)),
      ],
    ),
    FurnishingKind('research-grove-screen', 'Twin vine trellis', [
      for (final entry in FrontierLifeArt.vines.entries) ...[
        (entry.value, entry.key),
        (entry.value, Cell(entry.key.x + 2, entry.key.y)),
      ],
    ]),
    FurnishingKind('research-waystation-board', 'Harbour wayfinding board', [
      (FrontierLifeArt.signs[0], const Cell(0, 0)),
      (FrontierLifeArt.signs[1], const Cell(1, 0)),
    ]),
    FurnishingKind('research-metals-display', 'Jeweller’s assay display', [
      (CraftArt.crop(23, 5), const Cell(0, 0)),
      (CraftArt.crop(43, 2), const Cell(1, 0)),
      (CraftArt.crop(43, 11), const Cell(2, 0)),
    ], workshop: Place.jeweller),
    FurnishingKind('research-dyers-bench', 'Dyer’s swatch display', [
      (CraftArt.crop(23, 3), const Cell(0, 0)),
      (CraftArt.crop(23, 4), const Cell(1, 0)),
      (CraftArt.crop(23, 7), const Cell(2, 0)),
    ], workshop: Place.tailor),
    FurnishingKind('research-archive-table', 'Archive cataloguing table', [
      (crop(35, 3), const Cell(0, 1)),
      (crop(35, 4), const Cell(1, 1)),
      (crop(35, 7), const Cell(2, 1)),
      (FrontierLifeArt.dining[0], const Cell(0, 0)),
      (FrontierLifeArt.dining[8], const Cell(2, 0)),
    ]),
    FurnishingKind('research-column-pair', 'Paired fluted columns', [
      for (final entry in FrontierLifeArt.landmark(1).entries) ...[
        (entry.value, entry.key),
        (entry.value, Cell(entry.key.x + 2, entry.key.y)),
      ],
    ]),
    FurnishingKind('research-field-table', 'Surveyor’s field table', [
      ('court-table', const Cell(0, 0)),
      (JourneyArt.crop(24, 31), const Cell(1, 0)),
      (JourneyArt.crop(37, 1), const Cell(0, 1)),
    ]),
  ];
  static final byId = {for (final k in kinds) k.id: k};
  static final sprites = {
    for (final k in kinds)
      for (final p in k.pieces) p.$1,
  };
  static final actorCells = {
    Cell(3, 5),
    Cell(4, 5),
    Cell(5, 5),
    Cell(6, 5),
    Cell(7, 5),
    Cell(4, 6),
    Cell(5, 6),
    Cell(6, 6),
  };
  static bool editable(Landscape w, String id) =>
      w.cottages.containsKey(id) ||
      const [
        Place.inn,
        Place.hall,
        Place.communityKitchen,
        Place.readingRoom,
        Place.archive,
        Place.carpenter,
        Place.alchemist,
        Place.jeweller,
        Place.tailor,
      ].contains(w.places[id] == null ? null : w.at(w.places[id]!).place);
  static bool inside(Cell p) =>
      p.x > 0 &&
      p.x < 10 &&
      p.y > 0 &&
      p.y < 8 &&
      !actorCells.contains(p) &&
      !(p.x == 5 && p.y >= 6);
}

class RoomLayout {
  bool empty = false;
  final Map<String, Cell> items = {};
  final Map<String, String> finishes = {};
  Map<String, Object> toJson() => {
    'empty': empty,
    'items': {
      for (final e in items.entries) e.key: [e.value.x, e.value.y],
    },
    'finishes': finishes,
  };
  RoomLayout copy() => RoomLayout()
    ..empty = empty
    ..items.addAll(items)
    ..finishes.addAll(finishes);
}

class FurnishingOrder {
  final String id, owner, kind;
  bool reserved = false, complete = false;
  double progress = 0;
  FurnishingOrder(this.id, this.owner, this.kind);
  Map<String, Object> toJson() => {
    'id': id,
    'owner': owner,
    'kind': kind,
    'reserved': reserved,
    'complete': complete,
    'progress': progress,
  };
}

// edit history contains layouts only; it cannot refund a paid commission or work.
class RoomFurnishings {
  int next = 1, revision = 0;
  final List<FurnishingOrder> orders = [];
  final Map<String, RoomLayout> layouts = {};
  final List<Map<String, RoomLayout>> undoStack = [], redoStack = [];
  List<Cell> Function(String)? defaultCells;
  bool Function(String)? available;
  bool canCommission(String kind) => available?.call(kind) ?? true;
  void Function()? onChanged;
  final Map<Place, FurnishingOrder?> _pendingByWorkshop = {};
  FurnishingOrder? get pending => orders.where((o) => !o.complete).firstOrNull;
  FurnishingOrder? pendingFor(Place workshop) {
    if (!RoomArt.workshops.contains(workshop)) return null;
    if (!_pendingByWorkshop.containsKey(workshop)) {
      _pendingByWorkshop[workshop] = orders
          .where(
            (o) => !o.complete && RoomArt.byId[o.kind]!.workshop == workshop,
          )
          .firstOrNull;
    }
    return _pendingByWorkshop[workshop];
  }

  List<FurnishingKind> proposals(Landscape world, String owner) => [
    for (final design in CraftArt.proposals(
      world,
      owner,
      orders
          .where(
            (o) =>
                o.owner == owner && o.complete && o.kind.startsWith('craft-'),
          )
          .length,
    ))
      RoomArt.byId['craft-${design.id}']!,
  ];
  bool requestCraft(Landscape world, String owner, String kind) {
    if (!proposals(world, owner).any((p) => p.id == kind) ||
        orders.any((o) => o.owner == owner && o.kind == kind && !o.complete)) {
      return false;
    }
    return commission(world, owner, kind);
  }

  FurnishingOrder? order(String id) =>
      orders.where((o) => o.id == id).firstOrNull;
  bool commission(Landscape w, String owner, String kind) {
    if (!RoomArt.editable(w, owner) ||
        !RoomArt.byId.containsKey(kind) ||
        !canCommission(kind) ||
        orders.length >= 20000 ||
        orders.where((o) => !o.complete).length >= 64) {
      return false;
    }
    orders.add(FurnishingOrder('furnishing-${next++}', owner, kind));
    _pendingByWorkshop.remove(RoomArt.byId[kind]!.workshop);
    onChanged?.call();
    return true;
  }

  double budget(bool supplied, {Place workshop = Place.carpenter}) {
    final order = pendingFor(workshop);
    return order == null
        ? 0
        : order.reserved || supplied
        ? 12 - order.progress
        : 0;
  }

  void work(
    double seconds,
    void Function() consume, {
    Place workshop = Place.carpenter,
  }) {
    final p = pendingFor(workshop);
    if (p == null || seconds <= 0 || seconds > 12 - p.progress + 1e-6) {
      throw StateError('Invalid furnishing work.');
    }
    if (!p.reserved) {
      consume();
      p.reserved = true;
    }
    p.progress += seconds;
    if (p.progress >= 12 - 1e-9) {
      p.progress = 12;
      p.complete = true;
      _pendingByWorkshop.remove(workshop);
      revision++;
    }
  }

  Map<String, RoomLayout> snapshot() => {
    for (final e in layouts.entries) e.key: e.value.copy(),
  };
  bool _edit(Landscape w, String owner, void Function(RoomLayout) change) {
    if (!RoomArt.editable(w, owner)) return false;
    final before = snapshot(), layout = (layouts[owner] ?? RoomLayout()).copy();
    change(layout);
    final after = snapshot()..[owner] = layout;
    if (!_validLayouts(after)) return false;
    undoStack.add(before);
    if (undoStack.length > 64) undoStack.removeAt(0);
    redoStack.clear();
    layouts
      ..clear()
      ..addAll(after);
    revision++;
    onChanged?.call();
    return true;
  }

  bool emptyRoom(Landscape w, String owner, bool value) =>
      _edit(w, owner, (l) => l.empty = value);
  bool place(Landscape w, String owner, String item, Cell p) {
    final o = order(item);
    if (o == null || !o.complete || o.owner != owner) return false;
    final k = RoomArt.byId[o.kind]!;
    return _edit(w, owner, (l) {
      if (k.finish case final f?) {
        l.finishes[f] = item;
      } else {
        l.items[item] = p;
      }
    });
  }

  bool remove(Landscape w, String owner, String item) => _edit(w, owner, (l) {
    l.items.remove(item);
    l.finishes.removeWhere((_, v) => v == item);
  });
  bool undo() {
    if (undoStack.isEmpty) return false;
    redoStack.add(snapshot());
    layouts
      ..clear()
      ..addAll(undoStack.removeLast());
    revision++;
    onChanged?.call();
    return true;
  }

  bool redo() {
    if (redoStack.isEmpty) return false;
    undoStack.add(snapshot());
    layouts
      ..clear()
      ..addAll(redoStack.removeLast());
    revision++;
    onChanged?.call();
    return true;
  }

  bool _validLayouts(Map<String, RoomLayout> all) {
    for (final e in all.entries) {
      final l = e.value,
          used = <Cell>{if (!l.empty) ...?defaultCells?.call(e.key)};
      for (final item in l.items.entries) {
        final o = order(item.key), k = o == null ? null : RoomArt.byId[o.kind];
        if (o == null ||
            !o.complete ||
            o.owner != e.key ||
            k == null ||
            k.finish != null) {
          return false;
        }
        for (final piece in k.pieces) {
          final p = Cell(item.value.x + piece.$2.x, item.value.y + piece.$2.y);
          if (!RoomArt.inside(p) || !used.add(p)) return false;
        }
      }
      for (final f in l.finishes.entries) {
        final o = order(f.value);
        if (o == null ||
            !o.complete ||
            o.owner != e.key ||
            RoomArt.byId[o.kind]?.finish != f.key) {
          return false;
        }
      }
    }
    return true;
  }

  String? finish(String owner, String type) {
    final id = layouts[owner]?.finishes[type];
    return id == null ? null : RoomArt.byId[order(id)!.kind]!.pieces.first.$1;
  }

  Map<String, Object> toJson() => {
    'version': 1,
    'next': next,
    'orders': [for (final o in orders) o.toJson()],
    'layouts': _encode(layouts),
    'undo': [for (final s in undoStack) _encode(s)],
    'redo': [for (final s in redoStack) _encode(s)],
  };
  static Map<String, Object> _encode(Map<String, RoomLayout> all) => {
    for (final e in all.entries) e.key: e.value.toJson(),
  };
  void restore(dynamic raw, Landscape w, int materials, int wares) {
    _pendingByWorkshop.clear();
    Never bad() =>
        throw const FormatException('Invalid room furnishings checkpoint.');
    if (raw is! Map ||
        raw.length != 6 ||
        raw['version'] != 1 ||
        raw['next'] is! int ||
        raw['next'] < 1 ||
        raw['next'] > 1000000000 ||
        raw['orders'] is! List ||
        raw['orders'].length > 20000) {
      bad();
    }
    bool owner(dynamic id) {
      if (id is! String) return false;
      final m = RegExp(
        r'^(home|inn|hall|communityKitchen|readingRoom|archive|carpenter|alchemist|jeweller|tailor)-([1-9][0-9]*)$',
      ).firstMatch(id);
      return m != null && int.parse(m[2]!) < w.nextCottageId;
    }

    next = raw['next'];
    var paid = 0;
    final ids = <String>{};
    for (final d in raw['orders']) {
      if (d is! Map ||
          d.length != 6 ||
          d['id'] is! String ||
          !owner(d['owner']) ||
          !RoomArt.byId.containsKey(d['kind']) ||
          d['reserved'] is! bool ||
          d['complete'] is! bool ||
          d['progress'] is! num ||
          !d['progress'].isFinite) {
        bad();
      }
      final m = RegExp(r'^furnishing-([1-9][0-9]*)$').firstMatch(d['id']);
      if (m == null || int.parse(m[1]!) >= next || !ids.add(d['id'])) bad();
      final o = FurnishingOrder(d['id'], d['owner'], d['kind'])
        ..reserved = d['reserved']
        ..complete = d['complete']
        ..progress = d['progress'].toDouble();
      if (o.progress < 0 ||
          o.progress > 12 ||
          o.complete != (o.progress == 12) ||
          o.reserved != (o.progress > 0)) {
        bad();
      }
      if (o.reserved) paid++;
      orders.add(o);
    }
    if (paid > materials ||
        paid > wares ||
        orders.where((o) => !o.complete).length > 64) {
      bad();
    }
    Map<String, RoomLayout> parse(dynamic d) {
      if (d is! Map || d.length > 20000) bad();
      final result = <String, RoomLayout>{};
      for (final e in d.entries) {
        final v = e.value;
        if (!owner(e.key) ||
            v is! Map ||
            v.length != 3 ||
            v['empty'] is! bool ||
            v['items'] is! Map ||
            v['finishes'] is! Map) {
          bad();
        }
        final l = RoomLayout()..empty = v['empty'];
        for (final p in (v['items'] as Map).entries) {
          if (p.key is! String ||
              p.value is! List ||
              p.value.length != 2 ||
              p.value.any((n) => n is! int)) {
            bad();
          }
          l.items[p.key] = Cell(p.value[0], p.value[1]);
        }
        for (final f in (v['finishes'] as Map).entries) {
          if (f.key is! String || f.value is! String) bad();
          l.finishes[f.key] = f.value;
        }
        result[e.key] = l;
      }
      if (!_validLayouts(result)) bad();
      return result;
    }

    layouts.addAll(parse(raw['layouts']));
    for (final (key, stack) in [('undo', undoStack), ('redo', redoStack)]) {
      final list = raw[key];
      if (list is! List || list.length > 64) bad();
      for (final s in list) {
        stack.add(parse(s));
      }
    }
  }
}

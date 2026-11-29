abstract final class JourneyArt {
  static String crop(int r, int c) =>
      'journey-r${r.toString().padLeft(2, '0')}-c${c.toString().padLeft(3, '0')}';
  static final props = <String, String>{
    crop(24, 30): 'Globe',
    crop(24, 31): 'Telescope',
    crop(37, 1): 'Journey book',
    for (final c in [28, 29, 30]) crop(14, c): 'Fantasy scroll ${c - 27}',
    crop(14, 31): 'Curled field scroll',
    for (final c in [37, 38]) crop(14, c): 'Fantasy tome ${c - 36}',
    for (var c = 29; c <= 34; c++) crop(23, c): 'Waystation banner ${c - 28}',
    for (var c = 29; c <= 32; c++) crop(19, c): 'Travel container ${c - 28}',
    crop(22, 26): 'Hanging lantern',
    crop(22, 27): 'Brazier',
  };
  static final sprites = {...props.keys, crop(29, 31), crop(29, 32)};
}

class FieldReport {
  final String shipment, origin, destination, good;
  final int quantity;
  final double departed, delivered;
  final List<String> path;
  bool reserved = false;
  double progress = 0;
  FieldReport(
    this.shipment,
    this.origin,
    this.destination,
    this.good,
    this.quantity,
    this.departed,
    this.delivered,
    this.path,
  );
  bool get complete => progress == 12;
  String get key => '$origin>$destination';
  Map<String, Object> toJson() => {
    'shipment': shipment,
    'origin': origin,
    'destination': destination,
    'good': good,
    'quantity': quantity,
    'departed': departed,
    'delivered': delivered,
    'path': path,
    'reserved': reserved,
    'progress': progress,
  };
}

class FieldJournal {
  bool enabled = false;
  final Map<String, FieldReport> reports = {};
  FieldReport? get pending =>
      reports.values.where((r) => !r.complete).firstOrNull;
  bool get used => enabled || reports.isNotEmpty;
  void record(FieldReport receipt) {
    if (enabled && reports.length < 128) {
      reports.putIfAbsent(receipt.key, () => receipt);
    }
  }

  double budget(bool wares) => pending == null
      ? 0
      : pending!.reserved || wares
      ? 12 - pending!.progress
      : 0;
  void work(double seconds, void Function() consume) {
    final p = pending;
    if (p == null || seconds <= 0 || seconds > 12 - p.progress + 1e-6) {
      throw StateError('Invalid field scholarship work.');
    }
    if (!p.reserved) {
      consume();
      p.reserved = true;
    }
    p.progress = (p.progress + seconds).clamp(0, 12);
    if (p.progress >= 12 - 1e-9) p.progress = 12;
  }

  Map<String, Object> toJson() => {
    'version': 1,
    'enabled': enabled,
    'reports': [for (final r in reports.values) r.toJson()],
  };
  void restore(
    dynamic raw,
    Set<String> sites,
    Set<String> edges,
    String owner,
    double clock,
    int wares,
  ) {
    Never bad() =>
        throw const FormatException('Invalid field journal checkpoint.');
    if (raw is! Map ||
        raw.length != 3 ||
        raw['version'] != 1 ||
        raw['enabled'] is! bool ||
        raw['reports'] is! List ||
        raw['reports'].length > 128) {
      bad();
    }
    enabled = raw['enabled'];
    var consumed = 0;
    for (final d in raw['reports']) {
      if (d is! Map ||
          d.length != 10 ||
          d['shipment'] is! String ||
          !RegExp(r'^shipment-[1-9][0-9]*$').hasMatch(d['shipment']) ||
          !sites.contains(d['origin']) ||
          !sites.contains(d['destination']) ||
          d['origin'] == d['destination'] ||
          ![d['origin'], d['destination']].contains(owner) ||
          !['provisions', 'materials', 'wares'].contains(d['good']) ||
          d['quantity'] is! int ||
          d['quantity'] < 1 ||
          d['quantity'] > 3 ||
          d['reserved'] is! bool ||
          d['path'] is! List ||
          d['path'].isEmpty ||
          d['path'].length > 64 ||
          d['path'].any((e) => e is! String || !edges.contains(e))) {
        bad();
      }
      for (final key in ['departed', 'delivered', 'progress']) {
        if (d[key] is! num || !d[key].isFinite || d[key] < 0) bad();
      }
      final r =
          FieldReport(
              d['shipment'],
              d['origin'],
              d['destination'],
              d['good'],
              d['quantity'],
              d['departed'].toDouble(),
              d['delivered'].toDouble(),
              List<String>.from(d['path']),
            )
            ..reserved = d['reserved']
            ..progress = d['progress'].toDouble();
      if (r.delivered <= r.departed ||
          r.delivered > clock + 1e-6 ||
          r.progress > 12 ||
          r.reserved != (r.progress > 0) ||
          reports.containsKey(r.key)) {
        bad();
      }
      if (r.reserved) consumed++;
      reports[r.key] = r;
    }
    if (consumed > wares) bad();
  }
}

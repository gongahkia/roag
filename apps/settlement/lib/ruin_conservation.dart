part of 'region.dart';

class RuinOrder {
  final String find;
  final double requestedAt;
  double progress = 0;
  bool reserved = false;
  double? completedAt;
  int paid = 0;
  RuinOrder(this.find, this.requestedAt);
  bool get complete => completedAt != null;
  Map<String, Object?> toJson() => {
    'find': find,
    'requestedAt': requestedAt,
    'progress': progress,
    'reserved': reserved,
    'completedAt': completedAt,
    'paid': paid,
  };
}

class RuinConservation {
  final Map<String, RuinOrder> orders = {};
  RuinOrder? _pending;
  RuinOrder? get pending =>
      _pending ??= orders.values.where((o) => !o.complete).firstOrNull;
  Map<String, Object> toJson() => {
    'version': 1,
    'orders': [for (final o in orders.values) o.toJson()],
  };
  void restore(dynamic raw, RegionalTown town) {
    Never bad() => throw const FormatException('Invalid ruin conservation.');
    if (raw is! Map ||
        raw.length != 2 ||
        raw['version'] != 1 ||
        raw['orders'] is! List ||
        raw['orders'].length > 256) {
      bad();
    }
    for (final v in raw['orders']) {
      if (v is! Map ||
          v.length != 6 ||
          v['find'] is! String ||
          !RegExp(r'^site-[0-9]{2}/[0-9]+/ruins$').hasMatch(v['find']) ||
          orders.containsKey(v['find']) ||
          v['reserved'] is! bool ||
          v['paid'] is! int ||
          ![0, Rules.cost('ruinCourt')].contains(v['paid'])) {
        bad();
      }
      for (final key in ['requestedAt', 'progress']) {
        if (v[key] is! num || !v[key].isFinite || v[key] < 0) bad();
      }
      final o = RuinOrder(v['find'], v['requestedAt'].toDouble())
        ..progress = v['progress'].toDouble()
        ..reserved = v['reserved']
        ..paid = v['paid'];
      if (v['completedAt'] != null) {
        final at = v['completedAt'];
        if (at is! num ||
            !at.isFinite ||
            at < o.requestedAt ||
            at > town.colony.clock + 1e-6) {
          bad();
        }
        o.completedAt = at.toDouble();
      }
      if (o.requestedAt > town.colony.clock + 1e-6 ||
          o.progress > 24 ||
          o.reserved != (o.progress > 0) ||
          o.complete != (o.progress == 24) ||
          !o.complete && o.paid != 0) {
        bad();
      }
      orders[o.find] = o;
    }
    if (orders.values.where((o) => !o.complete).length > 16) {
      bad();
    }
  }

  double budget(SettlementRegion region, RegionalTown town) {
    final o = pending;
    if (o == null ||
        _siteIssue(region, town, o.find) != null ||
        !o.reserved &&
            (town.stock[TradeGood.materials]! <= 0 ||
                town.stock[TradeGood.wares]! <= 0)) {
      return 0;
    }
    return 24 - o.progress;
  }

  static String? _siteIssue(
    SettlementRegion region,
    RegionalTown town,
    String id,
  ) {
    final f = region.frontier
        .where((f) => f.id == id && f.site == town.siteId)
        .firstOrNull;
    if (f == null || !f.claimed || f.kind != FrontierKind.ruins) {
      return 'Explore this ruin first.';
    }
    final c = town.colony;
    if (!c.hasArchiveResearch) {
      return 'Connect an Archive and complete 30 productive research seconds.';
    }
    if (c.session.stroke != null) return 'Finish construction first.';
    final p = c.session.preview(Tool.ruinCourt, f.cell);
    if (!p.valid) return p.message;
    if (!c.session.unlimited && c.session.money < p.cost) {
      return 'Keep ${Rules.coins(p.cost)} coins available for the court.';
    }
    return null;
  }

  void work(SettlementRegion region, RegionalTown town, double seconds) {
    final o = pending;
    if (o == null || seconds <= 0 || seconds > budget(region, town) + 1e-6) {
      throw StateError('Invalid conservation work.');
    }
    if (!o.reserved) {
      for (final g in [TradeGood.materials, TradeGood.wares]) {
        town.stock[g] = town.stock[g]! - 1;
      }
      o.reserved = true;
    }
    o.progress = (o.progress + seconds).clamp(0, 24);
    if (o.progress < 24 - 1e-9) return;
    final f = region.frontier.firstWhere((f) => f.id == o.find),
        c = town.colony;
    c.session.beginStroke(Tool.ruinCourt, f.cell);
    if (!c.session.finishStroke()) {
      throw StateError('Conservation court transaction failed.');
    }
    c.reconcile(c.session.world);
    o.progress = 24;
    o.completedAt = region.clock;
    o.paid = c.session.unlimited ? 0 : Rules.cost('ruinCourt');
    _pending = null;
    region.remember(
      'ruin-conserved',
      town.siteId,
      '${f.label} conserved as a Ruin Court after supplied archival work. Exploration rewards remain collected.',
    );
  }
}

extension RuinProjects on SettlementRegion {
  String? conservationIssue(FrontierFind f) {
    if (f.site != activeId || !frontier.contains(f)) {
      return 'Visit this town first.';
    }
    final store = active.conservation;
    if (store.orders.containsKey(f.id)) {
      return 'Conservation already requested; paid work and history are retained.';
    }
    if (store.orders.length >= 256 ||
        store.orders.values.where((o) => !o.complete).length >= 16) {
      return 'Complete existing conservation projects first.';
    }
    if (ruinRestored(f)) return 'This site is already restored.';
    return RuinConservation._siteIssue(this, active, f.id);
  }

  bool conserveRuin(FrontierFind f) {
    if (conservationIssue(f) != null) return false;
    active.conservation.orders[f.id] = RuinOrder(f.id, clock);
    remember(
      'ruin-conservation-request',
      activeId,
      '${f.label}: conservation requested; one Material, one Ware and 24 productive Archive seconds.',
    );
    return true;
  }
}

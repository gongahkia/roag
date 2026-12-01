import 'appearance.dart';
import 'model.dart';

enum PeopleKind {
  human('human-v1', 'Human', 'The established individual routines and traits.'),
  imp(
    'imp-v1',
    'Imp',
    'Prefers an available Workshop when choosing new work. Personal traits still matter.',
  ),
  djinn(
    'djinn-v1',
    'Djinn',
    'Prefers a reachable Community Hall for leisure. Work and personal traits stay independent.',
  ),
  stonefolk(
    'stonefolk-v1',
    'Stonefolk',
    'A stone-shaped fantasy community. Prefers available Mineral Works; attracted to cavern expeditions.',
  ),
  rootkin(
    'rootkin-v1',
    'Rootkin',
    'A branch-crowned fantasy community. Prefers available forestry work and shared green spaces.',
  ),
  wayfarer(
    'wayfarer-v1',
    'Wayfarer',
    'Drawn to a connected Gate Plaza. Prefers the plaza for leisure and Markets for work.',
  ),
  lanternfolk(
    'lanternfolk-v1',
    'Lanternfolk',
    'Drawn to a connected Reading Room and prefers it for leisure.',
  ),
  bellkin(
    'bellkin-v1',
    'Bellkin',
    'Drawn to a connected Music Hall and prefers it for leisure.',
  ),
  hearthling(
    'hearthling-v1',
    'Hearthling',
    'An authored small folk community, attracted by connected Carpenter shops. Prefers carpentry and Inns.',
  ),
  mossling(
    'mossling-v1',
    'Mossling',
    'An authored wide-eared community, attracted by Meadows. Prefers Farms and meadow leisure.',
  ),
  glenfolk(
    'glenfolk-v1',
    'Glenfolk',
    'An authored rounded-cap community, attracted by Shade Groves. Prefers apiary work and grove leisure.',
  ),
  reedkin(
    'reedkin-v1',
    'Reedkin',
    'An authored slender horned community, attracted by Duck Ponds. Prefers pond and ferry work and water-side leisure.',
  ),
  claykin(
    'claykin-v1',
    'Claykin',
    'An authored flat-headed community, attracted by Weaver houses. Prefers weaving and dry gardens.',
  ),
  burrowfolk(
    'burrowfolk-v1',
    'Burrowfolk',
    'An authored broad-headed community, attracted by connected Pastures. Prefers animal husbandry and shady leisure.',
  ),
  thistlefolk(
    'thistlefolk-v1',
    'Thistlefolk',
    'An authored spiked-headed community, attracted by Dry Gardens. Prefers Forge work and dry garden leisure.',
  ),
  ironbound(
    'ironbound-v1',
    'Ironbound',
    'An authored golem-like community, attracted by Forges or Mineral Works. Prefers mineral and metal work and covered leisure.',
  ),
  sunfolk(
    'sunfolk-v1',
    'Sunfolk',
    'An authored oasis community. Individual jobs and traits remain independent; no movement or hazard immunity.',
  ),
  dunefolk(
    'dunefolk-v1',
    'Dunefolk',
    'An authored oasis community. Individual jobs and traits remain independent; no movement or hazard immunity.',
  ),
  emberkin(
    'emberkin-v1',
    'Emberkin',
    'An authored caldera community. Individual jobs and traits remain independent; no movement or hazard immunity.',
  ),
  cinderwings(
    'cinderwings-v1',
    'Cinderwings',
    'An authored caldera community. Individual jobs and traits remain independent; no movement or hazard immunity.',
  ),
  tidefolk(
    'tidefolk-v1',
    'Tidefolk',
    'An authored island community. Individual jobs and traits remain independent; no movement or hazard immunity.',
  ),
  coilfolk(
    'coilfolk-v1',
    'Coilfolk',
    'An authored island community. Individual jobs and traits remain independent; no movement or hazard immunity.',
  ),
  brookkin(
    'brookkin-v1',
    'Brookkin',
    'An authored regional community. Personal traits and jobs remain individual; no movement or hazard immunity.',
  ),
  cragfolk(
    'cragfolk-v1',
    'Cragfolk',
    'An authored regional community. Personal traits and jobs remain individual; no movement or hazard immunity.',
  ),
  rainfolk(
    'rainfolk-v1',
    'Rainfolk',
    'An authored regional community. Personal traits and jobs remain individual; no movement or hazard immunity.',
  ),
  fenling(
    'fenling-v1',
    'Fenling',
    'An authored regional community. Personal traits and jobs remain individual; no movement or hazard immunity.',
  ),
  bogkin(
    'bogkin-v1',
    'Bogkin',
    'An authored regional community. Personal traits and jobs remain individual; no movement or hazard immunity.',
  ),
  saffronCoil(
    'saffroncoil-v1',
    'Saffron Coilfolk',
    'An authored regional community. Personal traits and jobs remain individual; no movement or hazard immunity.',
  ),
  poolkin(
    'poolkin-v1',
    'Poolkin',
    'An authored regional community. Personal traits and jobs remain individual; no movement or hazard immunity.',
  ),
  driftfolk(
    'driftfolk-v1',
    'Driftfolk',
    'An authored regional community. Personal traits and jobs remain individual; no movement or hazard immunity.',
  ),
  sparkfolk(
    'sparkfolk-v1',
    'Sparkfolk',
    'An authored regional community. Personal traits and jobs remain individual; no movement or hazard immunity.',
  ),
  copperfolk(
    'copperfolk-v1',
    'Copperfolk',
    'An authored regional community. Personal traits and jobs remain individual; no movement or hazard immunity.',
  ),
  shalekin(
    'shalekin-v1',
    'Shalekin',
    'An authored regional community. Personal traits and jobs remain individual; no movement or hazard immunity.',
  ),
  antlerkin(
    'antlerkin-v1',
    'Antlerkin',
    'An authored regional community. Personal traits and jobs remain individual; no movement or hazard immunity.',
  ),
  duskfolk(
    'duskfolk-v1',
    'Duskfolk',
    'An authored regional community. Personal traits and jobs remain individual; no movement or hazard immunity.',
  ),
  lichenfolk(
    'lichenfolk-v1',
    'Lichenfolk',
    'An authored regional community. Personal traits and jobs remain individual; no movement or hazard immunity.',
  ),
  mireling(
    'mireling-v1',
    'Mireling',
    'An authored regional community. Personal traits and jobs remain individual; no movement or hazard immunity.',
  ),
  ochrefolk(
    'ochrefolk-v1',
    'Ochrefolk',
    'From Painted Badlands. Drawn to Workshop jobs and time at the Well Court.',
  ),
  havenfolk(
    'havenfolk-v1',
    'Havenfolk',
    'From Granite Fjord. Drawn to Ferry Landing jobs and time at the Inn.',
  ),
  honeykin(
    'honeykin-v1',
    'Honeykin',
    'From Honeywood Glades. Drawn to Apiary jobs and time in the Meadow.',
  );

  final String id, label, effect;
  const PeopleKind(this.id, this.label, this.effect);
  static const journey = [
    brookkin,
    cragfolk,
    rainfolk,
    fenling,
    bogkin,
    saffronCoil,
    poolkin,
    driftfolk,
    sparkfolk,
    copperfolk,
    shalekin,
    antlerkin,
    duskfolk,
    lichenfolk,
    mireling,
  ];
  static const frontier = [
    sunfolk,
    dunefolk,
    emberkin,
    cinderwings,
    tidefolk,
    coilfolk,
  ];
  EnvironmentPreset? get homeland => switch (this) {
    ochrefolk => EnvironmentPreset.paintedBadlands,
    havenfolk => EnvironmentPreset.graniteFjord,
    honeykin => EnvironmentPreset.honeywoodGlades,
    brookkin => EnvironmentPreset.wetlands,
    cragfolk => EnvironmentPreset.highlands,
    rainfolk => EnvironmentPreset.deepForest,
    fenling => EnvironmentPreset.wetlands,
    bogkin => EnvironmentPreset.wetlands,
    saffronCoil => EnvironmentPreset.sunlands,
    poolkin => EnvironmentPreset.tidalIsles,
    driftfolk => EnvironmentPreset.saltCoast,
    sparkfolk => EnvironmentPreset.emberlands,
    copperfolk => EnvironmentPreset.emberlands,
    shalekin => EnvironmentPreset.caverns,
    antlerkin => EnvironmentPreset.deepForest,
    duskfolk => EnvironmentPreset.tundra,
    lichenfolk => EnvironmentPreset.highlands,
    mireling => EnvironmentPreset.wetlands,

    sunfolk || dunefolk => EnvironmentPreset.sunlands,
    emberkin || cinderwings => EnvironmentPreset.emberlands,
    tidefolk || coilfolk => EnvironmentPreset.tidalIsles,
    _ => null,
  };
  static const habitat = [
    hearthling,
    mossling,
    glenfolk,
    reedkin,
    claykin,
    burrowfolk,
    thistlefolk,
    ironbound,
  ];
  List<Place> get attractedBy => switch (this) {
    brookkin => const [Place.reedGarden],
    cragfolk => const [Place.dryGarden],
    rainfolk => const [Place.shadeGrove],
    fenling => const [Place.reedGarden],
    bogkin => const [Place.wetlandSanctuary],
    saffronCoil => const [Place.palmGrove],
    poolkin => const [Place.duckPond],
    driftfolk => const [Place.ferryLanding],
    sparkfolk => const [Place.forge],
    copperfolk => const [Place.hall],
    shalekin => const [Place.mineralWorks],
    antlerkin => const [Place.shadeGrove],
    duskfolk => const [Place.inn],
    lichenfolk => const [Place.coniferGrove],
    mireling => const [Place.wetlandSanctuary],

    hearthling => const [Place.carpenter],
    mossling => const [Place.meadow],
    glenfolk => const [Place.shadeGrove],
    reedkin => const [Place.duckPond, Place.ferryLanding],
    claykin => const [Place.weaver],
    burrowfolk => const [Place.pasture],
    thistlefolk => const [Place.dryGarden],
    ironbound => const [Place.forge, Place.mineralWorks],
    _ => const [],
  };
  List<Place> get preferredJobs => switch (this) {
    ochrefolk => const [Place.workshop],
    havenfolk => const [Place.ferryLanding],
    honeykin => const [Place.apiary],
    sunfolk => const [Place.market],
    dunefolk => const [Place.workshop],
    emberkin => const [Place.mineralWorks],
    cinderwings => const [Place.market],
    tidefolk => const [Place.ferryLanding, Place.fishingWharf],
    coilfolk => const [Place.carpenter],
    hearthling => const [Place.carpenter],
    mossling => const [Place.garden],
    glenfolk => const [Place.apiary],
    reedkin => const [Place.duckPond, Place.ferryLanding],
    claykin => const [Place.weaver],
    burrowfolk => const [Place.pasture, Place.chickenCoop],
    thistlefolk => const [Place.forge],
    ironbound => const [Place.mineralWorks, Place.forge],
    _ => const [],
  };
  static const culture = [wayfarer, lanternfolk, bellkin];
  Place? get preferredVenue => switch (this) {
    ochrefolk => Place.wellCourt,
    havenfolk => Place.inn,
    honeykin => Place.meadow,
    sunfolk => Place.wellCourt,
    dunefolk => Place.hall,
    emberkin => Place.hall,
    cinderwings => Place.starShrine,
    tidefolk => Place.palmGrove,
    coilfolk => Place.musicHall,
    wayfarer => Place.gatePlaza,
    lanternfolk => Place.readingRoom,
    bellkin => Place.musicHall,
    hearthling => Place.inn,
    mossling => Place.meadow,
    glenfolk => Place.shadeGrove,
    reedkin => Place.duckPond,
    claykin || thistlefolk => Place.dryGarden,
    burrowfolk => Place.shadeGrove,
    ironbound => Place.hall,
    _ => null,
  };
  String body(String identity) => switch (this) {
    ochrefolk => 'ochrefolk-body-v1',
    havenfolk => 'havenfolk-body-v1',
    honeykin => 'honeykin-body-v1',
    brookkin => 'brookkin-body-v1',
    cragfolk => 'cragfolk-body-v1',
    rainfolk => 'rainfolk-body-v1',
    fenling => 'fenling-body-v1',
    bogkin => 'bogkin-body-v1',
    saffronCoil => 'saffroncoil-body-v1',
    poolkin => 'poolkin-body-v1',
    driftfolk => 'driftfolk-body-v1',
    sparkfolk => 'sparkfolk-body-v1',
    copperfolk => 'copperfolk-body-v1',
    shalekin => 'shalekin-body-v1',
    antlerkin => 'antlerkin-body-v1',
    duskfolk => 'duskfolk-body-v1',
    lichenfolk => 'lichenfolk-body-v1',
    mireling => 'mireling-body-v1',

    sunfolk => 'sunfolk-body-v1',
    dunefolk => 'dunefolk-body-v1',
    emberkin => 'emberkin-body-v1',
    cinderwings => 'cinderwings-body-v1',
    tidefolk => 'tidefolk-body-v1',
    coilfolk => 'coilfolk-body-v1',
    human => Appearance.assignBody(identity),
    imp => 'imp-body-v1',
    djinn => 'djinn-body-v1',
    stonefolk => 'stonefolk-body-v1',
    rootkin => 'rootkin-body-v1',
    wayfarer => 'wayfarer-body-v1',
    lanternfolk => 'lanternfolk-body-v1',
    bellkin => 'bellkin-body-v1',
    hearthling => 'hearthling-body-v1',
    mossling => 'mossling-body-v1',
    glenfolk => 'glenfolk-body-v1',
    reedkin => 'reedkin-body-v1',
    claykin => 'claykin-body-v1',
    burrowfolk => 'burrowfolk-body-v1',
    thistlefolk => 'thistlefolk-body-v1',
    ironbound => 'ironbound-body-v1',
  };
  static PeopleKind decode(dynamic id) => values.firstWhere(
    (p) => p.id == id,
    orElse: () => throw const FormatException('Unknown people type.'),
  );
  bool compatible(String body) => switch (this) {
    human => ![
      'imp-body-v1',
      'djinn-body-v1',
      'merchant-body-v1',
      'storyteller-body-v1',
      'rabbit-body-v1',
      'stonefolk-body-v1',
      'rootkin-body-v1',
      'cat-body-v1',
      'bat-body-v1',
      ...Appearance.cultureBodies,
      ...Appearance.habitatBodies,
      ...Appearance.frontierBodies,
      ...Appearance.regionalBodies,
    ].contains(body),
    imp => body == 'imp-body-v1',
    djinn => body == 'djinn-body-v1',
    stonefolk => body == 'stonefolk-body-v1',
    rootkin => body == 'rootkin-body-v1',
    _ => body == this.body(''),
  };
  static PeopleKind arrival(
    int seed,
    String identity, {
    Set<String> unlocked = const {},
    EnvironmentPreset? environment,
  }) {
    var n = identity.codeUnits.fold(
      (seed + 49999) % 2147483647,
      (a, b) => (a * 131 + b) % 2147483647,
    );
    n ^= n >> 16;
    n = n * 65599 % 2147483647;
    n ^= n >> 13;
    n = n * 32749 % 2147483647;
    n ^= n >> 16;
    final regional = journey.where((p) => unlocked.contains(p.id)).toList();
    if (regional.isNotEmpty && n % 100 < 35) {
      return regional[n ~/ 100 % regional.length];
    }
    final local = switch (environment) {
      EnvironmentPreset.paintedBadlands => ochrefolk,
      EnvironmentPreset.graniteFjord => havenfolk,
      EnvironmentPreset.honeywoodGlades => honeykin,
      _ => null,
    };
    if (local != null) return local;
    final natives = frontier.where((p) => p.homeland == environment).toList();
    if (natives.isNotEmpty) {
      return natives[Appearance.identityHash(identity) % natives.length];
    }
    final welcomed = frontier.where((p) => unlocked.contains(p.id)).toList();
    if (welcomed.isNotEmpty && n % 100 < 55) {
      return welcomed[n ~/ 100 % welcomed.length];
    }
    final roll = n % 100;
    final newcomers = habitat.where((p) => unlocked.contains(p.id)).toList();
    if (newcomers.isNotEmpty && roll < 65) {
      return newcomers[n ~/ 100 % newcomers.length];
    }
    if (unlocked.contains(stonefolk.id) &&
        roll < (environment == EnvironmentPreset.caverns ? 35 : 20)) {
      return stonefolk;
    }
    if (unlocked.contains(rootkin.id) &&
        roll >= 20 &&
        roll < (environment == EnvironmentPreset.deepForest ? 55 : 40)) {
      return rootkin;
    }
    if (roll >= 40 && roll < 76) {
      final attracted = culture.where((p) => unlocked.contains(p.id)).toList();
      if (attracted.isNotEmpty) return attracted[n ~/ 100 % attracted.length];
    }
    return roll < 60
        ? human
        : roll < 80
        ? imp
        : djinn;
  }

  String newName(String identity) {
    final h = Appearance.identityHash(identity);
    final cultureNames = switch (this) {
      ochrefolk => (
        ['Tala', 'Rami', 'Azra', 'Beren'],
        ['Ochre', 'Pass', 'Silt', 'Ridge'],
      ),
      havenfolk => (
        ['Iona', 'Leif', 'Maren', 'Edda'],
        ['Haven', 'Quay', 'Sound', 'Stone'],
      ),
      honeykin => (
        ['Mira', 'Bryn', 'Tavi', 'Nell'],
        ['Glade', 'Comb', 'Clover', 'Alder'],
      ),
      brookkin => (
        ['Ari', 'Neri', 'Tess', 'Orra'],
        ['Brookkin', 'Reed', 'Vale', 'Stone'],
      ),
      cragfolk => (
        ['Ari', 'Neri', 'Tess', 'Orra'],
        ['Cragfolk', 'Reed', 'Vale', 'Stone'],
      ),
      rainfolk => (
        ['Ari', 'Neri', 'Tess', 'Orra'],
        ['Rainfolk', 'Reed', 'Vale', 'Stone'],
      ),
      fenling => (
        ['Ari', 'Neri', 'Tess', 'Orra'],
        ['Fenling', 'Reed', 'Vale', 'Stone'],
      ),
      bogkin => (
        ['Ari', 'Neri', 'Tess', 'Orra'],
        ['Bogkin', 'Reed', 'Vale', 'Stone'],
      ),
      saffronCoil => (
        ['Ari', 'Neri', 'Tess', 'Orra'],
        ['Saffron', 'Reed', 'Vale', 'Stone'],
      ),
      poolkin => (
        ['Ari', 'Neri', 'Tess', 'Orra'],
        ['Poolkin', 'Reed', 'Vale', 'Stone'],
      ),
      driftfolk => (
        ['Ari', 'Neri', 'Tess', 'Orra'],
        ['Driftfolk', 'Reed', 'Vale', 'Stone'],
      ),
      sparkfolk => (
        ['Ari', 'Neri', 'Tess', 'Orra'],
        ['Sparkfolk', 'Reed', 'Vale', 'Stone'],
      ),
      copperfolk => (
        ['Ari', 'Neri', 'Tess', 'Orra'],
        ['Copperfolk', 'Reed', 'Vale', 'Stone'],
      ),
      shalekin => (
        ['Ari', 'Neri', 'Tess', 'Orra'],
        ['Shalekin', 'Reed', 'Vale', 'Stone'],
      ),
      antlerkin => (
        ['Ari', 'Neri', 'Tess', 'Orra'],
        ['Antlerkin', 'Reed', 'Vale', 'Stone'],
      ),
      duskfolk => (
        ['Ari', 'Neri', 'Tess', 'Orra'],
        ['Duskfolk', 'Reed', 'Vale', 'Stone'],
      ),
      lichenfolk => (
        ['Ari', 'Neri', 'Tess', 'Orra'],
        ['Lichenfolk', 'Reed', 'Vale', 'Stone'],
      ),
      mireling => (
        ['Ari', 'Neri', 'Tess', 'Orra'],
        ['Mireling', 'Reed', 'Vale', 'Stone'],
      ),

      sunfolk => (
        ['Sol', 'Neri', 'Aru', 'Dara'],
        ['Spring', 'Palm', 'Dawn', 'Glass'],
      ),
      dunefolk => (
        ['Safa', 'Tali', 'Ona', 'Rami'],
        ['Dune', 'Well', 'Ochre', 'Sand'],
      ),
      emberkin => (
        ['Flint', 'Cora', 'Tarn', 'Vela'],
        ['Basalt', 'Cairn', 'Ash', 'Cinder'],
      ),
      cinderwings => (
        ['Miri', 'Senn', 'Luma', 'Orra'],
        ['Shelter', 'Ember', 'Slate', 'Glow'],
      ),
      tidefolk => (
        ['Rill', 'Nima', 'Sio', 'Neri'],
        ['Tide', 'Lagoon', 'Reef', 'Shore'],
      ),
      coilfolk => (
        ['Vela', 'Ari', 'Pella', 'Ena'],
        ['Shell', 'Current', 'Reed', 'Isle'],
      ),
      wayfarer => (
        ['Ari', 'Sedge', 'Cora', 'Tess'],
        ['Ford', 'Vale', 'Wren', 'Hill'],
      ),
      lanternfolk => (
        ['Ena', 'Lio', 'Ira', 'Sio'],
        ['Wick', 'Glass', 'Gleam', 'Hush'],
      ),
      bellkin => (
        ['Pella', 'Daro', 'Miri', 'Alden'],
        ['Chord', 'Brass', 'Cadence', 'Reed'],
      ),
      hearthling => (
        ['Pella', 'Bram', 'Nori', 'Toma'],
        ['Hearth', 'Spindle', 'Willow', 'Vale'],
      ),
      mossling => (
        ['Fenn', 'Miri', 'Sedge', 'Tali'],
        ['Moss', 'Clover', 'Fern', 'Glade'],
      ),
      glenfolk => (
        ['Glen', 'Luma', 'Briar', 'Ona'],
        ['Cap', 'Grove', 'Dew', 'Leaf'],
      ),
      reedkin => (
        ['Neri', 'Rill', 'Vela', 'Sio'],
        ['Reed', 'Ripple', 'Marsh', 'Brook'],
      ),
      claykin => (
        ['Cora', 'Daro', 'Ena', 'Lio'],
        ['Clay', 'Loom', 'Ochre', 'Wick'],
      ),
      burrowfolk => (
        ['Brin', 'Tess', 'Pip', 'Della'],
        ['Burrow', 'Hollow', 'Field', 'Knoll'],
      ),
      thistlefolk => (
        ['Thorn', 'Miri', 'Aster', 'Senn'],
        ['Thistle', 'Petal', 'Bloom', 'Briar'],
      ),
      ironbound => (
        ['Orra', 'Flint', 'Cairn', 'Tarn'],
        ['Iron', 'Slate', 'Chisel', 'Brass'],
      ),
      _ => null,
    };
    if (cultureNames != null) {
      return '${cultureNames.$1[h % 4]} ${cultureNames.$2[h ~/ 4 % 4]}';
    }
    final first = this == stonefolk
        ? ['Orra', 'Tarn', 'Mica', 'Flint']
        : this == rootkin
        ? ['Ash', 'Fern', 'Reed', 'Briar']
        : this == imp
        ? ['Brin', 'Vexa', 'Tavi', 'Nyx']
        : ['Safa', 'Nima', 'Rami', 'Luma'];
    final last = this == stonefolk
        ? ['Slate', 'Flint', 'Quartz', 'Cairn']
        : this == rootkin
        ? ['Bough', 'Moss', 'Leaf', 'Grove']
        : this == imp
        ? ['Ember', 'Spark', 'Ash', 'Glow']
        : ['Mist', 'Breeze', 'Cloud', 'Dawn'];
    return '${first[h % 4]} ${last[h ~/ 4 % 4]}';
  }
}

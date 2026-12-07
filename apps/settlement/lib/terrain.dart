import 'dart:convert';

enum Terrain {
  ground,
  forest,
  marsh,
  water,
  rock;

  String get label => switch (this) {
    ground => 'Open ground',
    forest => 'Woodland',
    marsh => 'Wet ground',
    water => 'Water',
    rock => 'Rock',
  };
  bool get buildable => this == ground;
  bool get roadAllowed => this == ground || this == marsh;
  String get instruction => switch (this) {
    ground => 'Build beside a connected path.',
    forest => 'Clear the trees before building or laying a road.',
    marsh => 'Paths can cross wet ground; Clear prepares it for buildings.',
    water =>
      'Water needs a complete bank-to-bank Bridge; buildings stay on land.',
    rock => 'Impassable rock · build around it.',
  };
}

enum BridgeAxis { horizontal, vertical }

enum EnvironmentPreset {
  plains(
    'Gentle Plains',
    'Open meadows, scattered trees and an easy start.',
    16,
    9,
    4,
  ),
  woodlands(
    'Woodlands',
    'Forest clusters and small clearings. Clear land as you expand.',
    50,
    12,
    5,
  ),
  river(
    'River Country',
    'A winding river divides the land. Bridge short crossings to expand.',
    20,
    18,
    4,
    hasRiver: true,
  ),
  wetlands(
    'Wetlands',
    'Difficult · connected channels, marshy banks and small dry islands. Stone roads withstand flooding; bridges cross water.',
    30,
    57,
    3,
    hasRiver: true,
  ),
  highlands(
    'Highlands',
    'Difficult · rocky ridges separate wooded plateaus. Narrow passes reward alternative roads. No simulated elevation.',
    30,
    12,
    47,
  ),
  frontier(
    'Harsh Frontier',
    'Challenging · exposed river approaches, rock and woodland. Prepare reachable protection; construction prices stay ordinary.',
    42,
    25,
    25,
    hasRiver: true,
  ),
  pineUplands(
    'Pine Uplands',
    'Discoverable · dense conifer stands around rocky passes. Forestry thrives; winter snow slows exposed roads.',
    60,
    18,
    36,
  ),
  saltCoast(
    'Salt Coast',
    'Discoverable · a broad tidal shore and inland inlet divide wet ground. Stone approaches and short bridges keep trade moving.',
    22,
    45,
    14,
  ),
  tundra(
    'Tundra',
    'Cold frontier · a frozen northern shelf, sheltered southern farming and snowbound transport. Stone roads and shared covered spaces support expansion.',
    8,
    18,
    26,
  ),
  deepForest(
    'Deep Forest',
    'Old growth · dense continuous woodland around winding clearings. Forestry thrives; clear a corridor with one drag before extending roads.',
    82,
    15,
    12,
  ),
  caverns(
    'Underground Caverns',
    'Subterranean · connected chambers and narrow passages through impassable rock. Enter by the surface shaft; mineral work, fungi and trade support settlement.',
    0,
    0,
    0,
  ),
  sunlands(
    'Sunlands',
    'Arid frontier · spring-fed oases, sparse cacti and inhabited water-side hamlets. Farms need water within four cells; connect the distant oasis by road.',
    0,
    0,
    0,
  ),
  emberlands(
    'Emberlands',
    'Cooled volcanic shelves · habitable pockets and mineral districts. Farms need water within three cells. Surface Mineral Works need adjacent rock; trade brings varied supplies. No active lava.',
    0,
    0,
    0,
  ),
  tidalIsles(
    'Tidal Isles',
    'An inhabited archipelago · separate islands and ocean channels. Connect island communities by staffed passenger ferry or a complete bridge; bodies do not confer swimming.',
    0,
    0,
    0,
  ),
  chalkHollows(
    'Chalk Hollows',
    'Pale rock rims enclose inland pools. Follow dry gaps between the hollows and build along the open banks.',
    0,
    0,
    0,
  ),
  braidedRiver(
    'Braided River',
    'Two channels split around a broad gravel bar and rejoin downstream. Short bridges open the middle ground and far bank.',
    0,
    0,
    0,
    hasRiver: true,
  ),
  heatherMoor(
    'Heather Moor',
    'Dry heather ridges wind past bogs and rocky outcrops. Lay paths across wet ground or clear it for buildings.',
    0,
    0,
    0,
  ),
  paintedBadlands(
    'Painted Badlands',
    'Striped bluffs split dry terraces. Take the rock pass or circle south to reach the spring and the far terrace.',
    0,
    0,
    0,
  ),
  graniteFjord(
    'Granite Fjord',
    'A deep inlet separates two buildable shores. Connect them around the head of the fjord or staff a ferry across the water.',
    0,
    0,
    0,
  ),
  honeywoodGlades(
    'Honeywood Glades',
    'Open glades lie between belts of trees. Follow the natural gaps or clear a shorter route to link your farms and apiaries.',
    0,
    0,
    0,
  );

  bool get newFrontier => switch (this) {
    sunlands || emberlands || tidalIsles => true,
    _ => false,
  };
  bool get hasLandscapeVariant => switch (this) {
    chalkHollows ||
    braidedRiver ||
    heatherMoor ||
    paintedBadlands ||
    graniteFjord ||
    honeywoodGlades => true,
    _ => false,
  };
  final String label, description;
  final int forestPercent, wetThreshold, rockThreshold;
  final bool hasRiver;
  const EnvironmentPreset(
    this.label,
    this.description,
    this.forestPercent,
    this.wetThreshold,
    this.rockThreshold, {
    this.hasRiver = false,
  });
}

// base-131 over trimmed UTF-8, modulo the same bounded prime used by simulation.
// decimal seeds use their integer value modulo that prime, including negatives.
String canonicalSeed(String input) {
  final text = input.trim();
  if (text.isEmpty ||
      text.length > 64 ||
      text.runes.any((r) => r < 32 || r == 127)) {
    throw const FormatException('Use 1–64 printable characters for the seed.');
  }
  return RegExp(r'^[+-]?[0-9]+$').hasMatch(text)
      ? BigInt.parse(text).toString()
      : text;
}

int seedNumber(String input) {
  final text = canonicalSeed(input);
  if (RegExp(r'^-?[0-9]+$').hasMatch(text)) {
    return (BigInt.parse(text) % BigInt.from(2147483647)).toInt();
  }
  var value = 0;
  for (final byte in utf8.encode(text)) {
    value = (value * 131 + byte) % 2147483647;
  }
  return value;
}

class GenerationInfo {
  static const currentVersion = 5;
  static const ecologicalVersion = 9;
  final String seedText;
  final EnvironmentPreset preset;
  final int version, environmentVariant;
  const GenerationInfo(
    this.seedText,
    this.preset,
    this.environmentVariant, {
    this.version = currentVersion,
  });
  int get seed => seedNumber(seedText);
  bool get ecological => version == ecologicalVersion;
  Map<String, Object> toJson() => {
    'version': version,
    'preset': preset.name,
    'seedText': seedText,
    'environmentVariant': environmentVariant,
    'configuration': {'width': 40, 'height': 30},
  };
  factory GenerationInfo.decode(dynamic d) {
    if (d is! Map ||
        d['version'] is! int ||
        d['version'] < 1 ||
        d['version'] > 1000000 ||
        d['seedText'] is! String ||
        canonicalSeed(d['seedText']) != d['seedText'] ||
        d['environmentVariant'] is! int ||
        d['environmentVariant'] < 0 ||
        d['environmentVariant'] > 3 ||
        d['configuration'] is! Map ||
        d['configuration']['width'] != 40 ||
        d['configuration']['height'] != 30) {
      throw const FormatException('Invalid generation metadata.');
    }
    final preset = EnvironmentPreset.values.firstWhere(
      (p) => p.name == d['preset'],
      orElse: () => throw const FormatException('Unknown environment preset.'),
    );
    // concrete lots are authoritative even when a newer generator version is stored.
    return GenerationInfo(
      d['seedText'],
      preset,
      d['environmentVariant'],
      version: d['version'],
    );
  }
}

enum LandDirection {
  east('East'),
  south('South'),
  west('West'),
  north('North');

  final String label;
  const LandDirection(this.label);
  bool get horizontal => this == east || this == west;
}

class LandParcel {
  static const span = 16, maxWidth = 120, maxHeight = 110;
  static const biomes = [
    EnvironmentPreset.plains,
    EnvironmentPreset.woodlands,
    EnvironmentPreset.wetlands,
    EnvironmentPreset.tundra,
  ];
  static const charterBiomes = [
    ...biomes,
    EnvironmentPreset.river,
    EnvironmentPreset.pineUplands,
    EnvironmentPreset.deepForest,
    EnvironmentPreset.highlands,
    EnvironmentPreset.braidedRiver,
    EnvironmentPreset.heatherMoor,
    EnvironmentPreset.chalkHollows,
    EnvironmentPreset.honeywoodGlades,
    EnvironmentPreset.paintedBadlands,
  ];
  final int start, top, width, height;
  final EnvironmentPreset biome;
  final LandDirection direction;
  final bool legacy;
  const LandParcel(this.start, this.biome, {this.height = 30})
    : top = 0,
      width = span,
      direction = LandDirection.east,
      legacy = true;
  const LandParcel.area(
    this.start,
    this.top,
    this.width,
    this.height,
    this.biome,
    this.direction,
  ) : legacy = false;
  bool sameArea(LandParcel other) =>
      start == other.start &&
      top == other.top &&
      width == other.width &&
      height == other.height &&
      direction == other.direction;
  int get right => start + width;
  int get bottom => top + height;
  bool contains(int x, int y) =>
      x >= start && x < right && y >= top && y < bottom;
  Map<String, Object> toJson() => legacy
      ? {'version': 1, 'start': start, 'width': span, 'biome': biome.name}
      : {
          'start': start,
          'top': top,
          'width': width,
          'height': height,
          'biome': biome.name,
          'direction': direction.name,
        };
  factory LandParcel.decode(dynamic value, int width) {
    if (value is! Map ||
        value['version'] != 1 ||
        value['start'] is! int ||
        value['start'] < 16 ||
        value['start'] + span != width ||
        value['width'] != span ||
        !biomes.any((b) => b.name == value['biome'])) {
      throw const FormatException('Invalid adjoining parcel.');
    }
    return LandParcel(
      value['start'],
      biomes.firstWhere((b) => b.name == value['biome']),
    );
  }
}

(List<LandParcel>, int, int) decodeExpansion(Map data, int width, int height) {
  Never bad() => throw const FormatException('Invalid expansion layout.');
  if (!data.containsKey('expansion')) {
    if (!data.containsKey('parcel')) return (<LandParcel>[], width, height);
    final old = LandParcel.decode(data['parcel'], width);
    return (
      [LandParcel(old.start, old.biome, height: height)],
      old.start,
      height,
    );
  }
  final value = data['expansion'];
  if (data.containsKey('parcel') ||
      value is! Map ||
      value['version'] != 2 ||
      value['baseWidth'] is! int ||
      value['baseHeight'] is! int ||
      value['baseWidth'] < 16 ||
      value['baseWidth'] > 80 ||
      value['baseHeight'] < 12 ||
      value['baseHeight'] > 60 ||
      value['parcels'] is! List ||
      value['parcels'].isEmpty ||
      value['parcels'].length > 12) {
    bad();
  }
  final result = <LandParcel>[];
  var left = 0,
      top = 0,
      w = value['baseWidth'] as int,
      h = value['baseHeight'] as int;
  for (final raw in value['parcels']) {
    if (raw is! Map ||
        !['start', 'top', 'width', 'height'].every((k) => raw[k] is int) ||
        !LandParcel.charterBiomes.any((b) => b.name == raw['biome']) ||
        !LandDirection.values.any((d) => d.name == raw['direction'])) {
      bad();
    }
    final side = LandDirection.values.firstWhere(
      (d) => d.name == raw['direction'],
    );
    final x = side == LandDirection.west
        ? left - 16
        : side == LandDirection.east
        ? left + w
        : left;
    final y = side == LandDirection.north
        ? top - 16
        : side == LandDirection.south
        ? top + h
        : top;
    if (raw['start'] != x ||
        raw['top'] != y ||
        raw['width'] != (side.horizontal ? 16 : w) ||
        raw['height'] != (side.horizontal ? h : 16)) {
      bad();
    }
    result.add(
      LandParcel.area(
        x,
        y,
        raw['width'],
        raw['height'],
        LandParcel.charterBiomes.firstWhere((b) => b.name == raw['biome']),
        side,
      ),
    );
    if (side == LandDirection.west) left = x;
    if (side == LandDirection.north) top = y;
    if (side.horizontal) {
      w += 16;
    } else {
      h += 16;
    }
    if (w > LandParcel.maxWidth || h > LandParcel.maxHeight) bad();
  }
  if (w != width || h != height) bad();
  return (result, value['baseWidth'], value['baseHeight']);
}

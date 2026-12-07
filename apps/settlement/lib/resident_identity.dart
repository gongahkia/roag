import 'rules.dart';

enum Trait {
  brisk,
  sociable,
  greenThumb;

  String get label => switch (this) {
    brisk => 'Brisk',
    sociable => 'Sociable',
    greenThumb => 'Green thumb',
  };
  String get effect => switch (this) {
    brisk => 'Walks ${((Rules.briskSpeed - 1) * 100).round()}% faster.',
    sociable => '+${Rules.sociableBenefit} mood from a completed social visit.',
    greenThumb => 'Prefers a Farm when choosing an available job.',
  };
}

abstract final class ResidentIdentity {
  static int hash(String id, int salt) =>
      id.codeUnits.fold(salt, (n, c) => (n * 31 + c) % 2147483647);
  static const first = [
    'Ada',
    'Bram',
    'Cora',
    'Dara',
    'Ellis',
    'Fern',
    'Gus',
    'Hazel',
    'Ida',
    'Jory',
    'Kit',
    'Lina',
    'Milo',
    'Nora',
    'Owen',
    'Pip',
  ];
  static const last = [
    'Ash',
    'Birch',
    'Clover',
    'Dale',
    'Elm',
    'Field',
    'Glen',
    'Hill',
    'Ivy',
    'Lake',
    'Moss',
    'Oak',
    'Reed',
    'Vale',
    'Willow',
    'Wood',
  ];
  static String name(String id) {
    final h = hash(id, 739);
    return '${first[h & 15]} ${last[(h >> 4) & 15]}';
  }

  static const _given = [
    ...first,
    'Ailsa',
    'Alden',
    'Anwen',
    'Arlen',
    'Aster',
    'Bennet',
    'Briar',
    'Brin',
    'Bryony',
    'Cadell',
    'Calla',
    'Cerys',
    'Clove',
    'Corin',
    'Delia',
    'Dorian',
    'Eira',
    'Elowen',
    'Ember',
    'Enid',
    'Esme',
    'Fable',
    'Faron',
    'Fia',
    'Flint',
    'Galen',
    'Gwen',
    'Hale',
    'Iona',
    'Iris',
    'Ivo',
    'Junia',
    'Lark',
    'Leif',
    'Linnea',
    'Lowen',
    'Maeve',
    'Merrin',
    'Mira',
    'Nessa',
    'Niall',
    'Odell',
    'Orla',
    'Pell',
    'Petra',
    'Quill',
    'Rhea',
    'Rhys',
    'Rook',
    'Rowan',
    'Saoirse',
    'Sera',
    'Sorrel',
    'Soren',
    'Tamsin',
    'Tavi',
    'Teal',
    'Una',
    'Vera',
    'Wren',
    'Yara',
    'Yew',
  ];
  static const _surnames = [
    ...last,
    'Amberley',
    'Banks',
    'Beck',
    'Blackwater',
    'Bough',
    'Bramble',
    'Brook',
    'Cairn',
    'Chalk',
    'Clay',
    'Cliff',
    'Coppice',
    'Crane',
    'Crow',
    'Dew',
    'Down',
    'Drift',
    'Dusk',
    'Elder',
    'Estuary',
    'Fallows',
    'Fen',
    'Finch',
    'Flint',
    'Flood',
    'Forge',
    'Frost',
    'Gorse',
    'Grove',
    'Hart',
    'Hearth',
    'Heath',
    'Holt',
    'Kestrel',
    'Lantern',
    'Larch',
    'Marsh',
    'Meadow',
    'Mere',
    'Moor',
    'Morrow',
    'Pike',
    'Rush',
    'Sand',
    'Shale',
    'Shore',
    'Slate',
    'Sparrow',
    'Spruce',
    'Stone',
    'Thorn',
    'Tide',
    'Wade',
    'Wax',
    'Wheat',
    'Wick',
    'Winter',
    'Wren',
  ];

  static const _additionalGiven = [
    'Adela',
    'Adran',
    'Agnis',
    'Alaric',
    'Amabel',
    'Ansel',
    'Arden',
    'Arwyn',
    'Auberon',
    'Avery',
    'Avon',
    'Basil',
    'Beatrix',
    'Belen',
    'Beren',
    'Bess',
    'Blaise',
    'Brannoc',
    'Bryn',
    'Cai',
    'Camber',
    'Cassia',
    'Celia',
    'Cered',
    'Ciaran',
    'Clover',
    'Cormac',
    'Deryn',
    'Dove',
    'Edric',
    'Edwyn',
    'Eldra',
    'Elian',
    'Elric',
    'Elspeth',
    'Emrys',
    'Ewan',
    'Fara',
    'Fenella',
    'Freya',
    'Garda',
    'Gerrit',
    'Gilda',
    'Grier',
    'Hesper',
    'Hollis',
    'Ilona',
    'Imrie',
    'Iseult',
    'Ismay',
    'Janna',
    'Jasper',
    'Jennis',
    'Kellan',
    'Kestrel',
    'Kiva',
    'Lachlan',
    'Leda',
    'Liora',
    'Lloyd',
    'Luned',
    'Maelin',
    'Mallow',
    'Maren',
    'Marius',
    'Melora',
    'Morcant',
    'Myles',
    'Nerys',
    'Nerin',
    'Niven',
    'Nola',
    'Odra',
    'Ondra',
    'Orin',
    'Osric',
    'Osyth',
    'Perrin',
    'Pippa',
    'Ramsay',
    'Renna',
    'Reva',
    'Rian',
    'Rion',
    'Roswen',
    'Sabin',
    'Saffron',
    'Selka',
    'Senn',
    'Siofra',
    'Stellan',
    'Sylva',
    'Tarin',
    'Theron',
    'Toren',
    'Una',
    'Varden',
    'Vela',
    'Vesper',
    'Viona',
    'Willa',
    'Wulfric',
    'Ysra',
    'Zella',
  ];
  static const _additionalSurnames = [
    'Alder',
    'Aster',
    'Barley',
    'Beech',
    'Bell',
    'Bracken',
    'Bream',
    'Bridle',
    'Broom',
    'Burdock',
    'Cask',
    'Cedar',
    'Celandine',
    'Chime',
    'Cinder',
    'Cloud',
    'Cobble',
    'Cobalt',
    'Combe',
    'Copper',
    'Cress',
    'Dapple',
    'Darnel',
    'Dove',
    'Dunlin',
    'Egret',
    'Eider',
    'Eyrie',
    'Fallow',
    'Feather',
    'Fennel',
    'Finial',
    'Firth',
    'Flynt',
    'Foal',
    'Furrow',
    'Gale',
    'Gannet',
    'Garland',
    'Gilt',
    'Glass',
    'Goldfinch',
    'Grain',
    'Greave',
    'Harbor',
    'Hare',
    'Harrow',
    'Hawthorn',
    'Haze',
    'Hemlock',
    'Holloway',
    'Honey',
    'Husk',
    'Ink',
    'Juniper',
    'Kite',
    'Loom',
    'Lucent',
    'Mallow',
    'Maple',
    'Marl',
    'Merlin',
    'Mill',
    'Mint',
    'Mote',
    'Nettle',
    'Newt',
    'Nuthatch',
    'Oat',
    'Oriel',
    'Otter',
    'Pear',
    'Plover',
    'Poppy',
    'Quail',
    'Reel',
    'Rill',
    'Rime',
    'Rivet',
    'Rope',
    'Rowan',
    'Rue',
    'Sedge',
    'Skein',
    'Smelt',
    'Sow',
    'Span',
    'Spindle',
    'Starling',
    'Sumac',
    'Sundew',
    'Swift',
    'Tern',
    'Tiller',
    'Twine',
    'Vetch',
    'Vine',
    'Wagtail',
    'Wattle',
    'Weld',
    'Wisp',
    'Yarrow',
  ];
  static const _expandedGiven = [..._given, ..._additionalGiven];
  static const _expandedSurnames = [..._surnames, ..._additionalSurnames];

  static int _draw(String key, int salt, int size) {
    final n = hash(key, salt);
    return (n * 48271 % 2147483647) % size;
  }

  static String givenName(String key, {bool expanded = true}) => expanded
      ? _expandedGiven[_draw('$key:given', 77113, _expandedGiven.length)]
      : _given[hash('$key:given', 77113) % _given.length];

  static String variedName(
    String key, {
    String? surname,
    bool expanded = true,
  }) {
    final family =
        surname ??
        (expanded
            ? _expandedSurnames[_draw(
                '$key:house',
                27397,
                _expandedSurnames.length,
              )]
            : _surnames[hash('$key:house', 27397) % _surnames.length]);
    return '${givenName(key, expanded: expanded)} $family';
  }

  static String reserveName(String key, String preferred, Set<String> used) {
    if (used.add(preferred)) return preferred;
    final surname = preferred.split(' ').last;
    final start = _draw(key, 71261, _expandedGiven.length);
    for (var i = 0; i < _expandedGiven.length; i++) {
      final first = _expandedGiven[(start + i) % _expandedGiven.length];
      final candidate = '$first $surname';
      if (used.add(candidate)) return candidate;
    }
    final first = preferred.split(' ').first;
    for (final byname in _expandedSurnames) {
      final candidate = '$first $byname $surname';
      if (used.add(candidate)) return candidate;
    }
    var ordinal = 2;
    while (!used.add('$preferred $ordinal')) {
      ordinal++;
    }
    return '$preferred $ordinal';
  }

  static String reserveGiven(String key, String preferred, Set<String> used) {
    if (used.add(preferred)) return preferred;
    final start = _draw(key, 9181, _expandedGiven.length);
    for (var i = 0; i < _expandedGiven.length; i++) {
      final candidate = _expandedGiven[(start + i) % _expandedGiven.length];
      if (used.add(candidate)) return candidate;
    }
    for (var n = 2; ; n++) {
      final candidate = '$preferred $n';
      if (used.add(candidate)) return candidate;
    }
  }

  static String reserveLabel(String preferred, Set<String> used) {
    final name = preferred.trim();
    if (used.add(name.toLowerCase())) return name;
    for (var number = 2; ; number++) {
      final suffix = ' $number';
      final maxLength = 32 - suffix.length;
      final prefix = name.length <= maxLength
          ? name
          : name.substring(0, maxLength).trimRight();
      final candidate = '$prefix$suffix';
      if (used.add(candidate.toLowerCase())) return candidate;
    }
  }

  static bool validName(Object? name) =>
      name is String &&
      name.isNotEmpty &&
      name.length <= 64 &&
      !name.runes.any((c) => c < 32 || c == 127);

  static String landName(
    String key,
    List<String> endings, {
    bool expanded = true,
  }) {
    if (!expanded) {
      final stem = _surnames[hash('$key:land', 71237) % _surnames.length];
      return '$stem ${endings[hash('$key:landform', 58379) % endings.length]}';
    }
    final stem =
        _expandedSurnames[_draw('$key:land', 71237, _expandedSurnames.length)];
    final form = endings[_draw('$key:landform', 58379, endings.length)];
    return '$stem $form';
  }

  static Trait trait(String id) => switch (hash(id, 1879) % 3) {
    0 => Trait.brisk,
    1 => Trait.sociable,
    _ => Trait.greenThumb,
  };
}

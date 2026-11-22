import 'appearance.dart';
import 'terrain.dart';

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
  );

  final String id, label, effect;
  const PeopleKind(this.id, this.label, this.effect);
  String body(String identity) => switch (this) {
    human => Appearance.assignBody(identity),
    imp => 'imp-body-v1',
    djinn => 'djinn-body-v1',
    stonefolk => 'stonefolk-body-v1',
    rootkin => 'rootkin-body-v1',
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
    ].contains(body),
    imp => body == 'imp-body-v1',
    djinn => body == 'djinn-body-v1',
    stonefolk => body == 'stonefolk-body-v1',
    rootkin => body == 'rootkin-body-v1',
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
    final roll = n % 100;
    if (unlocked.contains(stonefolk.id) &&
        roll < (environment == EnvironmentPreset.caverns ? 35 : 20)) {
      return stonefolk;
    }
    if (unlocked.contains(rootkin.id) &&
        roll >= 20 &&
        roll < (environment == EnvironmentPreset.deepForest ? 55 : 40)) {
      return rootkin;
    }
    return roll < 60
        ? human
        : roll < 80
        ? imp
        : djinn;
  }

  String newName(String identity) {
    final h = Appearance.identityHash(identity);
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

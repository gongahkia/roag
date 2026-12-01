// version-one assignments are explicit: extending the cast cannot reroll people.
abstract final class Appearance {
  static const bodies = ['plain-v1', 'longhair-v1', 'hood-v1', 'cap-v1'];
  static const worldBodies = [
    ...bodies,
    'imp-body-v1',
    'djinn-body-v1',
    'merchant-body-v1',
    'storyteller-body-v1',
  ];
  static const palettes = ['cream', 'teal', 'clay', 'lilac'];
  static int identityHash(String id) =>
      id.codeUnits.fold(17, (n, c) => (n * 31 + c) % 2147483647);
  static String assignBody(String id) => switch (identityHash(id) & 3) {
    0 => 'plain-v1',
    1 => 'longhair-v1',
    2 => 'hood-v1',
    _ => 'cap-v1',
  };
  static const cultureBodies = [
    'wayfarer-body-v1',
    'lanternfolk-body-v1',
    'bellkin-body-v1',
    'guide-body-v1',
    'librarian-body-v1',
    'musician-body-v1',
    'marsh-snake-body-v1',
    'cave-spider-body-v1',
  ];
  static const habitatBodies = [
    'hearthling-body-v1',
    'mossling-body-v1',
    'glenfolk-body-v1',
    'reedkin-body-v1',
    'claykin-body-v1',
    'burrowfolk-body-v1',
    'thistlefolk-body-v1',
    'ironbound-body-v1',
  ];
  static const journeyBodies = [
    'brookkin-body-v1',
    'cragfolk-body-v1',
    'rainfolk-body-v1',
    'fenling-body-v1',
    'bogkin-body-v1',
    'saffroncoil-body-v1',
    'poolkin-body-v1',
    'driftfolk-body-v1',
    'sparkfolk-body-v1',
    'copperfolk-body-v1',
    'shalekin-body-v1',
    'antlerkin-body-v1',
    'duskfolk-body-v1',
    'lichenfolk-body-v1',
    'mireling-body-v1',
  ];
  static const regionalBodies = [
    ...journeyBodies,
    'ochrefolk-body-v1',
    'havenfolk-body-v1',
    'honeykin-body-v1',
  ];
  static const frontierBodies = [
    'sunfolk-body-v1',
    'dunefolk-body-v1',
    'emberkin-body-v1',
    'cinderwings-body-v1',
    'tidefolk-body-v1',
    'coilfolk-body-v1',
  ];
  // legacy atlas rows remain ahead of the static work poses; new bodies append after poses.
  static const renderBodies = [
    ...worldBodies,
    'rabbit-body-v1',
    'stonefolk-body-v1',
    'rootkin-body-v1',
    'cat-body-v1',
    'bat-body-v1',
    ...cultureBodies,
    ...habitatBodies,
  ];
  static String resolveBody(String id) =>
      renderBodies.contains(id) ||
          frontierBodies.contains(id) ||
          regionalBodies.contains(id)
      ? id
      : 'plain-v1';
  static String sprite(String body, int palette) =>
      'person-${resolveBody(body)}-${palettes[palette.clamp(0, 3)]}';
  static String description(String body, int palette) =>
      '${switch (resolveBody(body)) {
        'ochrefolk-body-v1' => 'Painted Badlands silhouette',
        'havenfolk-body-v1' => 'Granite Fjord silhouette',
        'honeykin-body-v1' => 'Honeywood Glades silhouette',
        'brookkin-body-v1' => 'Regional brookkin silhouette',
        'cragfolk-body-v1' => 'Regional cragfolk silhouette',
        'rainfolk-body-v1' => 'Regional rainfolk silhouette',
        'fenling-body-v1' => 'Regional fenling silhouette',
        'bogkin-body-v1' => 'Regional bogkin silhouette',
        'saffroncoil-body-v1' => 'Regional saffroncoil silhouette',
        'poolkin-body-v1' => 'Regional poolkin silhouette',
        'driftfolk-body-v1' => 'Regional driftfolk silhouette',
        'sparkfolk-body-v1' => 'Regional sparkfolk silhouette',
        'copperfolk-body-v1' => 'Regional copperfolk silhouette',
        'shalekin-body-v1' => 'Regional shalekin silhouette',
        'antlerkin-body-v1' => 'Regional antlerkin silhouette',
        'duskfolk-body-v1' => 'Regional duskfolk silhouette',
        'lichenfolk-body-v1' => 'Regional lichenfolk silhouette',
        'mireling-body-v1' => 'Regional mireling silhouette',
        'sunfolk-body-v1' => 'Broad sun-crowned silhouette',
        'dunefolk-body-v1' => 'Small pale silhouette',
        'emberkin-body-v1' => 'Compact horned silhouette',
        'cinderwings-body-v1' => 'Broad side projections',
        'tidefolk-body-v1' => 'Slender coastal silhouette',
        'coilfolk-body-v1' => 'Curled lower silhouette',
        'imp-body-v1' => 'Horns and tail',
        'djinn-body-v1' => 'Crest and curled lower silhouette',
        'merchant-body-v1' => 'Travelling pack',
        'storyteller-body-v1' => 'Hood and walking staff',
        'stonefolk-body-v1' => 'Angular stone-shaped silhouette',
        'rootkin-body-v1' => 'Branch crown and rooted feet',
        'cat-body-v1' => 'Pointed ears and curled tail',
        'bat-body-v1' => 'Broad bat wings',
        'wayfarer-body-v1' => 'Broad-brimmed hat',
        'lanternfolk-body-v1' => 'Pale hood and robes',
        'bellkin-body-v1' => 'Tall coat and layered silhouette',
        'guide-body-v1' => 'Traveller’s robes',
        'librarian-body-v1' => 'High-collared traveller',
        'musician-body-v1' => 'Patterned performer’s clothes',
        'marsh-snake-body-v1' => 'Coiled marsh snake',
        'cave-spider-body-v1' => 'Eight-legged cavern spider',
        'hearthling-body-v1' => 'Small capped figure',
        'mossling-body-v1' => 'Wide ears and a small frame',
        'glenfolk-body-v1' => 'Rounded cap',
        'reedkin-body-v1' => 'Slender horned silhouette',
        'claykin-body-v1' => 'Flat-headed silhouette',
        'burrowfolk-body-v1' => 'Broad head and low stance',
        'thistlefolk-body-v1' => 'Spiked crown',
        'ironbound-body-v1' => 'Golem-like segmented figure',
        'longhair-v1' => 'Long hair',
        'hood-v1' => 'Hood',
        'cap-v1' => 'Cap',
        _ => 'Short hair',
      }} · ${palettes[palette.clamp(0, 3)]}';
}

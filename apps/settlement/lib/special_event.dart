enum SpecialKind { rain, harvest, marketDay }

class SpecialEvent {
  final String id;
  final SpecialKind kind;
  final double starts, ends;
  String? civicChoice;
  final Set<String> civicAwarded = {};
  SpecialEvent(this.id, this.kind, this.starts, this.ends);
  bool active(double clock) => clock >= starts && clock < ends;
  String get title => switch (kind) {
    SpecialKind.rain => 'Rain shower',
    SpecialKind.harvest => 'Good harvest',
    SpecialKind.marketDay => 'Market day',
  };
  String get news => newsFor(kind);
  static String newsFor(SpecialKind kind) => switch (kind) {
    SpecialKind.rain =>
      'A shower swept through town. The stone roads stayed firm underfoot.',
    SpecialKind.harvest => 'The farms brought in an unusually good harvest.',
    SpecialKind.marketDay =>
      'It was Market day, and the stalls drew more interest than usual.',
  };
  String get effect => switch (kind) {
    SpecialKind.rain => 'Dirt and Garden Paths are 20% slower. Stone Roads stay quick; covered Halls are preferred.',
    SpecialKind.harvest => 'Actual Farm work earns 25% more. Connected Farms need workers, not just ownership.',
    SpecialKind.marketDay => 'Staffed Markets attract visits. The first qualifying trade per person/day earns an extra 0.25 coin.',
  };
  Map<String, Object> toJson() => {
    'id': id,
    'kind': kind.name,
    'starts': starts,
    'ends': ends,
    'civicChoice': ?civicChoice,
    if (civicAwarded.isNotEmpty) 'civicAwarded': civicAwarded.toList(),
  };
}

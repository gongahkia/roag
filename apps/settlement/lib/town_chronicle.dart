import 'dart:collection';

typedef TownNews = ({double at, String text});

class TownChronicle {
  static const capacity = 800;
  final _entries = ListQueue<TownNews>();
  int _revision = 0;

  Iterable<TownNews> get entries => _entries;
  int get revision => _revision;
  TownNews? get latest => _entries.isEmpty ? null : _entries.last;
  bool get isNotEmpty => _entries.isNotEmpty;

  void add(double at, String text) {
    _revision++;
    _entries.addLast((at: at, text: text));
    if (_entries.length > capacity) _entries.removeFirst();
  }

  List<Object> toJson() => [
    for (final entry in _entries) [entry.at, entry.text],
  ];

  void restore(Object? value, double clock) {
    if (value == null) return;
    if (value is! List || value.length > capacity) {
      throw const FormatException('Invalid town chronicle.');
    }
    for (final row in value) {
      if (row is! List ||
          row.length != 2 ||
          row[0] is! num ||
          !(row[0] as num).isFinite ||
          row[0] < 0 ||
          row[0] > clock + .001 ||
          row[1] is! String ||
          (row[1] as String).trim().isEmpty ||
          (row[1] as String).length > 240) {
        throw const FormatException('Invalid town chronicle entry.');
      }
      add((row[0] as num).toDouble(), row[1] as String);
    }
  }
}

import 'dart:convert';

// fragments can only be built from encoded values or other validated fragments.
class JsonFragment {
  final String text;
  JsonFragment._(this.text);
  factory JsonFragment.value(Object? value) =>
      JsonFragment._(jsonEncode(value));
  factory JsonFragment.object(Map<String, Object?> fields) => JsonFragment._(
    '{${fields.entries.map((e) => '${jsonEncode(e.key)}:${e.value is JsonFragment ? (e.value as JsonFragment).text : jsonEncode(e.value)}').join(',')}}',
  );
  factory JsonFragment.array(Iterable<JsonFragment> values) =>
      JsonFragment._('[${values.map((e) => e.text).join(',')}]');
}

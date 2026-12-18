import 'sound.dart';

Sound create() => _Silent();

class _Silent implements Sound {
  @override
  bool muted = false;
  @override
  void start() {}
  @override
  void loop(String name, double gain) {}
  @override
  void play(String name, {double gain = 1, double rate = 1}) {}
}

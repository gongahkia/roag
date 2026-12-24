import 'music.dart';
import 'sound.dart';

Sound create() => _Silent();

class _Silent implements Sound {
  @override
  double musicVolume = 1;
  @override
  double soundVolume = 1;
  @override
  bool muted = false;
  @override
  void prepare() {}
  @override
  void start() {}
  @override
  void loop(String name, double gain) {}
  @override
  void play(String name, {double gain = 1, double rate = 1}) {}
  @override
  void hit(String name, double at, {double gain = 1, double rate = 1}) {}
  @override
  double get time => -1;
  @override
  void note(Note n, double at, double seconds) {}
  @override
  void tone(double brightness, bool playing) {}
}

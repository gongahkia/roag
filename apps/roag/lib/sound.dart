import 'music.dart';
import 'sound_stub.dart' if (dart.library.js_interop) 'sound_web.dart' as impl;

/// sound output: looping ambience beds plus one-shot effects. On the web it
/// is Web Audio; elsewhere (tests) it does nothing.
abstract class Sound {
  factory Sound() => impl.create();

  /// builds everything ahead of the first gesture, silent and suspended:
  /// opening the audio device takes long enough to stall a first click.
  void prepare();

  /// call from a user gesture: browsers only allow audio to start then.
  void start();
  double get musicVolume;
  set musicVolume(double value);
  double get soundVolume;
  set soundVolume(double value);
  bool get muted;
  set muted(bool value);

  /// eases a looping clip towards [gain] (0 silences it).
  void loop(String name, double gain);

  /// plays a clip once; [rate] also shifts its pitch.
  void play(String name, {double gain = 1, double rate = 1});

  /// makes a small sound at audio time [at]: drums, a fire, a splash (31).
  void hit(String name, double at, {double gain = 1, double rate = 1});

  /// the audio clock in seconds, or -1 before audio has started.
  double get time;

  /// synthesises a music note at audio time [at], lasting [seconds].
  void note(Note n, double at, double seconds);

  /// the music bus: tone 0 (muffled) to 1 (open), and piece fade.
  void tone(double brightness, bool playing);
}

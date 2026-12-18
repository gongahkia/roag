import 'sound_stub.dart' if (dart.library.js_interop) 'sound_web.dart' as impl;

/// sound output: looping ambience beds plus one-shot effects. On the web it
/// is Web Audio; elsewhere (tests) it does nothing.
abstract class Sound {
  factory Sound() => impl.create();

  /// call from a user gesture: browsers only allow audio to start then.
  void start();
  bool get muted;
  set muted(bool value);

  /// eases a looping clip towards [gain] (0 silences it).
  void loop(String name, double gain);

  /// plays a clip once; [rate] also shifts its pitch.
  void play(String name, {double gain = 1, double rate = 1});
}

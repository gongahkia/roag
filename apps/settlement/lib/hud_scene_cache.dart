import 'model.dart';

// landscapes are immutable; an edit, preview, undo or town switch changes identity.
class HudSceneCache {
  Landscape? _scene;
  int _disconnected = 0;
  int builds = 0;

  int disconnectedHomes(Landscape scene) {
    if (!identical(_scene, scene)) {
      _disconnected = scene.cottages.values
          .where((cell) => scene.access(cell) == null)
          .length;
      _scene = scene;
      builds++;
    }
    return _disconnected;
  }
}

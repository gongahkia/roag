import 'model.dart';
import 'parcel_fields.dart';
import 'region_geometry.dart';
import 'world_generation.dart';
import 'ecological_terrain.dart';

class PreparedTerrain {
  final Map<String, Landscape> _sites;
  final Map<int, ParcelFields> _fields;
  final Map<int, TerrainFields> _ecological;
  PreparedTerrain._(this._sites, this._fields, this._ecological);
  int get fieldBytes =>
      _fields.values.fold<int>(0, (n, f) => n + f.bytes) +
      _ecological.values.fold<int>(0, (n, f) => n + f.bytes);
  ParcelFields? fieldsFor(Landscape world) => _fields[world.seed];
  TerrainFields? ecologyFor(Landscape world) => _ecological[world.seed];
  Landscape? foundingLand(RegionalSite site) {
    final land = _sites[site.id];
    if (land == null ||
        land.generation?.seedText != site.terrainSeed ||
        land.generation?.preset != site.environment) {
      return null;
    }
    // a town may mutate its derived road/ferry caches; never share those with a plan.
    return land.withCounter(land.nextCottageId);
  }

  static Future<PreparedTerrain> generate(
    RegionalGeography geography, {
    void Function(double)? progress,
    bool ecological = false,
  }) async {
    final sites = <String, Landscape>{}, fields = <int, ParcelFields>{};
    final ecology = <int, TerrainFields>{};
    for (var i = 0; i < geography.sites.length; i++) {
      final site = geography.sites[i];
      final land = WorldGeneration.create(
        site.terrainSeed,
        site.environment,
        ecological: ecological,
      );
      sites[site.id] = land;
      if (ecological) {
        ecology.putIfAbsent(land.seed, () => TerrainFields(land.seed));
        await Future<void>.delayed(Duration.zero);
      } else if (!fields.containsKey(land.seed)) {
        fields[land.seed] = await ParcelFields.prepare(
          land.seed,
          progress: (part) =>
              progress?.call((i + part) / geography.sites.length),
        );
      }
      progress?.call((i + 1) / geography.sites.length);
    }
    return PreparedTerrain._(
      Map.unmodifiable(sites),
      Map.unmodifiable(fields),
      Map.unmodifiable(ecology),
    );
  }
}

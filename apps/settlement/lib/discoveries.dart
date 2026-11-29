import 'model.dart';

enum ProgressionMode { legacy, discovery, freeBuild }

enum DiscoveryCategory { building, infrastructure, peoples, biome, regional }

// Stable, single-pick regional capabilities. Bonuses add to their own bounded
// channel; no choice awards money or depends on presentation callbacks.
enum Discovery {
  commons(
    'Shared Hearths',
    'Build a Commons: twelve covered social places, supporting shared access and cooperation.',
    DiscoveryCategory.building,
    'hall',
    tool: Tool.commons,
  ),
  mineralWorks(
    'Stonecraft',
    'Build Mineral Works beside Cavern or Emberlands rock. Actual workers produce Materials for regional trade and projects.',
    DiscoveryCategory.building,
    'workshop',
    tool: Tool.mineralWorks,
  ),
  mushroomFarm(
    'Cavern Cultivation',
    'Build Mushroom Farms underground. Two real jobs produce Provisions without surface seasons.',
    DiscoveryCategory.building,
    'vegetables',
    tool: Tool.mushroomFarm,
  ),
  causeway(
    'All-weather Causeways',
    'Build raised Causeways. Ignore wet ground, weather and flood closures. Connect them beside both town entrances to keep snowbound regional passes open.',
    DiscoveryCategory.infrastructure,
    'bridge-h',
    tool: Tool.causeway,
  ),
  lanternRoad(
    'Lamplit Galleries',
    'Build Lantern Roads in caverns. Travel is 35% faster, including genuine local freight journeys.',
    DiscoveryCategory.infrastructure,
    'visitor-torch',
    tool: Tool.lanternRoad,
  ),
  stonefolk(
    'Stonefolk Delegation',
    'New cottages can welcome Stonefolk, a distinct stone-shaped community favouring mineral work and caverns.',
    DiscoveryCategory.peoples,
    'stonefolk',
  ),
  rootkin(
    'Rootkin Welcome',
    'New cottages can welcome Rootkin, a branch-crowned community favouring forestry and shared green spaces.',
    DiscoveryCategory.peoples,
    'rootkin',
  ),
  tundra(
    'Northern Lights',
    'Reveal a connected Tundra expedition site. Frosty ground, restricted farming and winter transport reward stone infrastructure.',
    DiscoveryCategory.biome,
    'spruce',
    environment: EnvironmentPreset.tundra,
  ),
  deepForest(
    'Old-growth Trails',
    'Reveal a connected Deep Forest site. Dense standing woodland, narrow clearings and rich forestry support a specialised town.',
    DiscoveryCategory.biome,
    'oak',
    environment: EnvironmentPreset.deepForest,
  ),
  caverns(
    'Beneath the Hearth',
    'Reveal Underground Caverns through a real, blockable surface shaft. Chamber floors, rock passages and mineral work change development.',
    DiscoveryCategory.biome,
    'boulder',
    environment: EnvironmentPreset.caverns,
  ),
  harvest(
    'Seed Keepers',
    'Actual surface Farm production and work income improve by 15%. One-time, region-wide; no grant or trade payment bonus.',
    DiscoveryCategory.regional,
    'vegetables',
  ),
  craft(
    'Artisan Exchange',
    'Actual Workshop production and work income improve by 15%. One-time, region-wide; no bonus to grants or traded coins.',
    DiscoveryCategory.regional,
    'workshop',
  ),
  routes(
    'Wayfarer Agreements',
    'Regional travel takes 20% less time on open links. Local collection and unloading still require real Market visits.',
    DiscoveryCategory.regional,
    'bridge-v',
  ),
  preparedness(
    'Mutual Readiness',
    'Actual incident damage is reduced by 20%. Staff, reachable roads, shelters and repair are still needed.',
    DiscoveryCategory.regional,
    'watchpost',
  ),
  hospitality(
    'Open Doors',
    'Eligible travellers return 20% sooner. They still need connected, available venues and must physically receive service.',
    DiscoveryCategory.regional,
    'inn',
  ),
  stewardship(
    'Common Stewardship',
    'Reachable shared services contribute up to six additional points to the community-relations target. Cooperation still depends on actual access.',
    DiscoveryCategory.regional,
    'regional-monument',
  ),
  archive(
    'Scribes’ Charter',
    'Build Archives. Actual archivist research supports completed civic visits near the Archive. A researched Archive is needed to interpret buried archive ruins.',
    DiscoveryCategory.building,
    'civic-archive',
    tool: Tool.archive,
  ),
  civicPalace(
    'Civic Stewardship',
    'Build a Civic Palace. A working steward supports completed civic visits nearby; assignment alone grants no benefit.',
    DiscoveryCategory.building,
    'civic-palace',
    tool: Tool.civicPalace,
  ),
  sunlands(
    'Oasis Agreements',
    'Reveal the Sunlands: actual spring farming, native oasis communities and new arrivals.',
    DiscoveryCategory.biome,
    'atlas-desert',
    environment: EnvironmentPreset.sunlands,
  ),
  emberlands(
    'Caldera Compacts',
    'Reveal cooled Emberlands: scarce watered farmland, surface mineral work and ash communities.',
    DiscoveryCategory.biome,
    'atlas-volcano',
    environment: EnvironmentPreset.emberlands,
  ),
  tidalIsles(
    'Island Invitations',
    'Reveal Tidal Isles: inhabited islands, passenger ferry routes and coastal communities.',
    DiscoveryCategory.biome,
    'water',
    environment: EnvironmentPreset.tidalIsles,
  );

  final String label, description, icon;
  final DiscoveryCategory category;
  final Tool? tool;
  final EnvironmentPreset? environment;
  const Discovery(
    this.label,
    this.description,
    this.category,
    this.icon, {
    this.tool,
    this.environment,
  });
  String get id => 'discovery-$name-v1';
  String get scope => 'All settlements in this region · permanent · once only';
  static Discovery decode(dynamic id) => values.firstWhere(
    (d) => d.id == id,
    orElse: () => throw const FormatException('Unknown discovery.'),
  );
}

class DiscoveryOffer {
  final String milestone;
  final double at;
  final List<Discovery> choices;
  DiscoveryOffer(this.milestone, this.at, Iterable<Discovery> choices)
    : choices = List.unmodifiable(choices);
  Map<String, Object> toJson() => {
    'milestone': milestone,
    'at': at,
    'choices': choices.map((d) => d.id).toList(),
  };
}

import 'dart:async';
import 'dart:convert';

import 'package:flame/components.dart' show Sprite;
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import 'appearance.dart';
import 'build_art.dart';
import 'build_thumbnail.dart';
import 'climate.dart';
import 'colony.dart';
import 'interior.dart';
import 'model.dart';
import 'outdoor_animals.dart';
import 'peoples.dart';
import 'reasons.dart';
import 'region.dart';
import 'residents.dart';
import 'room_layout.dart';
import 'special_event.dart';
import 'technology.dart';

enum _Section {
  research('Research'),
  landscape('Land and tiles'),
  life('People and wildlife'),
  goods('Goods and objects'),
  affairs('Trade and patrons'),
  states('States and events'),
  sprites('Illustrated field notes');

  const _Section(this.label);
  final String label;
}

String _words(String value) {
  final spaced = value
      .replaceAllMapped(RegExp(r'([a-z0-9])([A-Z])'), (m) => '${m[1]} ${m[2]}')
      .replaceAll('-', ' ');
  return spaced.isEmpty
      ? spaced
      : spaced[0].toUpperCase() + spaced.substring(1);
}

class _Entry {
  const _Entry(
    this.id,
    this.section,
    this.title,
    this.details, {
    this.sprite,
    this.tool,
    this.known = false,
  });
  final String id, title, details;
  final _Section section;
  final String? sprite;
  final Tool? tool;
  final bool known;
}

class AlmanacDialog extends StatefulWidget {
  const AlmanacDialog(this.region, this.art, {super.key});
  final SettlementRegion region;
  final Map<String, Sprite> art;

  @override
  State<AlmanacDialog> createState() => _AlmanacDialogState();
}

class _AlmanacDialogState extends State<AlmanacDialog> {
  _Section? section;
  bool includeUnknown = false;
  String query = '';
  final ScrollController scroll = ScrollController();
  static final sprites = rootBundle
      .loadString('assets/almanac.json')
      .then((text) => jsonDecode(text) as Map<String, dynamic>);
  int _knowledge = -1, _sightings = -1;
  Map<String, dynamic>? _frames;
  List<_Entry> _catalogue = const [], _recorded = const [];
  Map<_Section, int> _unrecorded = const {};
  int get _technologyCount =>
      Technology.values.where(widget.region.hasTechnology).length;

  void refreshCatalogue(Map<String, dynamic> frames) {
    final knowledge = _technologyCount, sightings = widget.region.almanac.count;
    final rebuild = !identical(_frames, frames) || _knowledge != knowledge;
    if (!rebuild && _sightings == sightings) return;
    if (rebuild) _catalogue = entries(frames);
    _frames = frames;
    _knowledge = knowledge;
    _sightings = sightings;
    _recorded = [];
    _unrecorded = {};
    for (final entry in _catalogue) {
      if (entry.known || widget.region.almanac.knows(entry.id)) {
        _recorded.add(entry);
      } else {
        _unrecorded.update(
          entry.section,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
      }
    }
  }

  Timer? refresh;

  @override
  void initState() {
    super.initState();
    refresh = Timer.periodic(const Duration(seconds: 2), (_) {
      if (mounted &&
          (_sightings != widget.region.almanac.count ||
              _knowledge != _technologyCount)) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    refresh?.cancel();
    scroll.dispose();
    super.dispose();
  }

  List<_Entry> entries(Map<String, dynamic> frames) {
    final region = widget.region;
    final techSprites = <String>{
      for (final node in Technology.values)
        if (region.hasTechnology(node)) ...[
          ?node.signetSprite,
          for (final tool in region.technologyTools(node))
            BuildArt.frameFor(tool),
          for (final plan in node.furnishings)
            for (final (piece, _) in RoomArt.byId[plan]!.pieces) piece,
        ],
    };
    return [
      for (final node in Technology.values)
        _Entry(
          'technology:${node.name}',
          _Section.research,
          node.label,
          [
            if (node.effect.isNotEmpty) node.effect,
            if (region.technologyTools(node).isNotEmpty)
              'Building plans include ${region.technologyTools(node).map((t) => t.label).join(', ')}.',
            if (node.furnishings.isNotEmpty)
              'Furnishing plans include ${node.furnishings.map((id) => RoomArt.byId[id]!.label).join(', ')}.',
            if (node.signetSprite != null)
              'Choose one displayed signet per town.',
          ].join(' '),
          tool: node.icon ?? node.tools.firstOrNull,
          sprite: node.signetSprite,
          known: region.hasTechnology(node),
        ),
      for (final tool in Tool.values)
        _Entry(
          'tool:${tool.name}',
          _Section.landscape,
          tool.label,
          tool.purpose,
          tool: tool,
          known:
              region.toolAvailable(tool) ||
              (tool.place != null &&
                  region.almanac.knows('place:${tool.place!.name}')),
        ),
      for (final biome in EnvironmentPreset.values)
        _Entry(
          'biome:${biome.name}',
          _Section.landscape,
          biome.label,
          biome.description,
        ),
      for (final terrain in Terrain.values)
        _Entry(
          'terrain:${terrain.name}',
          _Section.landscape,
          terrain.label,
          terrain.instruction,
          sprite: switch (terrain) {
            Terrain.ground => 'grass',
            Terrain.forest => 'oak',
            Terrain.water => 'water',
            Terrain.rock => 'boulder',
            Terrain.marsh => 'swamp-ground',
          },
        ),
      for (final road in RoadKind.values)
        _Entry(
          'road:${road.name}',
          _Section.landscape,
          '${_words(road.name)} road',
          Tool.values.firstWhere((t) => t.isRoad && t.roadKind == road).purpose,
        ),
      for (final bridge in BridgeAxis.values)
        _Entry(
          'bridge:${bridge.name}',
          _Section.landscape,
          '${_words(bridge.name)} bridge',
          'Connects banks when a continuous crossing reaches usable roads on both sides.',
          sprite: bridge == BridgeAxis.horizontal ? 'bridge-h' : 'bridge-v',
        ),
      for (final visual in Scenery.values.where((s) => s != Scenery.none))
        _Entry(
          'scenery:${visual.name}',
          _Section.landscape,
          _words(visual.name),
          visual == Scenery.oak
              ? 'Trees provide timber, shelter and nearby habitat.'
              : 'Wild ground vegetation can be displaced during construction.',
          sprite: visual.name,
        ),
      for (final trail in Trace.values.where((t) => t != Trace.none))
        _Entry(
          'trace:${trail.name}',
          _Section.landscape,
          '${_words(trail.name)} ground',
          trail == Trace.scar
              ? 'Ground bears the mark of earlier construction.'
              : 'Prepared ground beneath a building or civic site.',
        ),
      for (final person in PeopleKind.values)
        _Entry(
          'people:${person.name}',
          _Section.life,
          person.label,
          person.effect,
        ),
      for (final wild in [
        ...OutdoorAnimal.habitat,
        OutdoorAnimal.dog,
        OutdoorAnimal.goat,
        OutdoorAnimal.pig,
        OutdoorAnimal.chicken,
        OutdoorAnimal.horse,
        OutdoorAnimal.llama,
        OutdoorAnimal.bee,
        OutdoorAnimal.crab,
      ])
        _Entry(
          'fauna:${wild.species}',
          _Section.life,
          _words(wild.label),
          'Recorded when seen outdoors or observed on a completed nature visit.',
          sprite: wild.sprite,
        ),
      for (final (body, label) in const [
        ('rabbit-body-v1', 'Wild rabbit'),
        ('marsh-snake-body-v1', 'Marsh snake'),
        ('cat-body-v1', 'Grove cat'),
        ('bat-body-v1', 'Cavern bat'),
        ('cave-spider-body-v1', 'Cavern spider'),
      ])
        _Entry(
          'fauna:$body',
          _Section.life,
          label,
          'Encountered during local wildlife incidents.',
          sprite: Appearance.sprite(body, 0),
        ),
      for (final visitor in VisitorRole.values)
        _Entry(
          'visitor:${visitor.name}',
          _Section.life,
          visitor.label,
          '${visitor.activity}. Visitors need a connected venue with space and service.',
          sprite: Appearance.sprite(visitor.body, 0),
        ),
      for (final kind in RoomArt.byId.values)
        _Entry(
          'furnishing:${kind.id}',
          _Section.goods,
          kind.label,
          'Made to order at a ${kind.workshop.label}.',
          sprite: kind.pieces.firstOrNull?.$1,
          known:
              region.hasTechnology(
                Technology.byFurnishing[kind.id] ?? Technology.founding,
              ) &&
              Technology.byFurnishing.containsKey(kind.id),
        ),
      for (final good in TradeGood.values)
        _Entry('good:${good.name}', _Section.goods, good.label, switch (good) {
          TradeGood.provisions => 'Food and provisions supply kitchens, care facilities and regional markets.',
          TradeGood.materials => 'Raw materials supply works depots, workshops and construction projects.',
          TradeGood.wares => 'Finished craft goods supply specialist services, field studies and trade.',
        }),
      for (final discovery in Discovery.values)
        _Entry(
          'discovery:${discovery.name}',
          _Section.affairs,
          discovery.label,
          region.discoveryDescription(discovery),
          sprite: discovery.icon,
          known: region.discoveries.contains(discovery),
        ),
      for (final find in FrontierKind.values)
        _Entry(
          'frontier:${find.name}',
          _Section.affairs,
          '${_words(find.name)} discovery',
          'Road crews and surveyors report frontier sites near connected routes.',
        ),
      for (final route in ExpeditionTerrain.values)
        _Entry(
          'expedition:${route.name}',
          _Section.affairs,
          '${route.label} expedition',
          route.report,
        ),
      for (final bond in PatronBond.values)
        _Entry(
          'patron:${bond.name}',
          _Section.affairs,
          '${_words(bond.name)} charter relationship',
          'The status of a district’s local pledge, invitation or ongoing patronage.',
        ),
      for (final (key, title, description, sprite) in const [
        (
          'watershed',
          'Watershed rights',
          'Staffed cisterns retain water for dry spells or draw down to spare properties farther downriver.',
          'initiative-sluice',
        ),
        (
          'trade-fair',
          'Seasonal trade fair',
          'Reserve crates for a visiting merchant. Sales need a customer who completes a visit to a staffed Market.',
          'initiative-oven',
        ),
        (
          'field-medicine',
          'Field medicine',
          'Foragers collect leaves or shore salts. Health workers use stored remedies during outbreaks.',
          'initiative-healing-leaf',
        ),
        (
          'guild-seat',
          'Guild succession',
          'Name a workshop for apprenticeships and award an output licence once the training term is complete.',
          'initiative-oven',
        ),
        (
          'pilotage',
          'Coastal pilotage',
          'Trained pilots help freight ride out gales or turn back for the origin harbour.',
          'initiative-pilot-boat',
        ),
      ])
        _Entry(
          'initiative:$key',
          _Section.affairs,
          title,
          description,
          sprite: sprite,
        ),
      for (final mandate in CivicMandate.values)
        _Entry(
          'mandate:${mandate.name}',
          _Section.affairs,
          mandate.title,
          mandate.description,
          known: region.hasCivicMandate(mandate),
        ),
      for (final weather in WeatherKind.values)
        _Entry(
          'weather:${weather.name}',
          _Section.states,
          weather.label,
          weather.effect,
        ),
      for (final season in Season.values)
        _Entry(
          'season:${season.name}',
          _Section.states,
          season.label,
          'Seasonal weather, crops, wildlife and some research bonuses change with the calendar.',
        ),
      for (final (key, label, details) in const [
        (
          'phase:morning',
          'Morning',
          'Residents leave home, look for work or visit shared spaces.',
        ),
        (
          'phase:day',
          'Daytime',
          'Most regular shifts and deliveries happen in daylight.',
        ),
        (
          'phase:evening',
          'Evening',
          'Residents finish work and may join a connected gathering.',
        ),
        (
          'phase:night',
          'Night',
          'Households rest and routine trips wind down.',
        ),
        (
          'condition:closed-road',
          'Closed road',
          'An incident or gate blocks the road. Residents look for an open way around.',
        ),
        (
          'condition:repaired',
          'Repaired building',
          'Paid repairs restore condition after the danger has cleared.',
        ),
        (
          'condition:mourning',
          'Household in mourning',
          'Bereavement temporarily lowers household work. A connected Chapel or Council House can shorten it.',
        ),
        (
          'ferry:moored',
          'Ferry moored',
          'The vessel is tied up at a landing awaiting passengers, staff or safe weather.',
        ),
        (
          'ferry:boarding',
          'Ferry boarding',
          'People at the departure landing are waiting to board.',
        ),
        (
          'ferry:sailing',
          'Ferry underway',
          'Passengers travel between paired landings along an open water course.',
        ),
        (
          'ferry:returning',
          'Ferry returning',
          'A disrupted sailing turns back to its departure landing.',
        ),
        (
          'ferry:paused',
          'Ferry paused',
          'The route is paused and new departures are held.',
        ),
        (
          'frontier-state:reported',
          'Surveyor’s report',
          'A crew has reported a site near the connected road network.',
        ),
        (
          'frontier-state:claimed',
          'Claimed discovery',
          'The village, cache, or ruin has its one-time discovery recorded.',
        ),
        (
          'frontier-state:restored',
          'Restored ruin',
          'A former ruin now serves the settlement as a connected civic site.',
        ),
      ])
        _Entry(key, _Section.states, label, details),
      for (final activity in Activity.values)
        _Entry(
          'activity:${activity.name}',
          _Section.states,
          activity.label,
          'A resident’s current activity. Jobs, accessible routes, services and local conditions shape their day.',
        ),
      for (final reason in Reason.values.where((r) => r != Reason.none))
        _Entry(
          'reason:${reason.name}',
          _Section.states,
          _words(reason.name),
          reason.detail,
        ),
      for (final event in SpecialKind.values)
        _Entry(
          'event:${event.name}',
          _Section.states,
          _words(event.name),
          switch (event) {
            SpecialKind.harvest =>
              'Working Farms earn 25% more for the duration.',
            SpecialKind.rain =>
              'Dirt and Garden Paths slow down. Stone Roads stay quick.',
            SpecialKind.marketDay => 'Staffed Markets draw visitors. The first qualifying trade of the day can earn an extra quarter coin.',
          },
        ),
      for (final incident in IncidentKind.values)
        _Entry(
          'incident:${incident.name}',
          _Section.states,
          incident.regionalTitle ?? _words(incident.name),
          incident.regionalDescription ?? 'A local incident. Its warning, location and recovery appear in the Chronicle.',
        ),
      for (final state in const [
        'warning',
        'approaching',
        'burning',
        'grazing',
        'flooding',
        'disrupted',
        'retreating',
      ])
        _Entry(
          'incident-state:$state',
          _Section.states,
          '${_words(state)} incident',
          'The current phase determines whether local effects and responses have begun.',
        ),
      for (final state in ShipmentState.values)
        _Entry(
          'shipment:${state.name}',
          _Section.states,
          '${_words(state.name)} shipment',
          'Freight is reserved, collected, moved and unloaded by actual regional journeys. The state tracks the outcome.',
        ),
      for (final state in DevelopmentStage.values)
        _Entry(
          'stage:${state.name}',
          _Section.states,
          state.label,
          'Growth, productive work, staffed services and trade support settlement development.',
        ),
      for (final room in InteriorKind.values)
        _Entry(
          'interior:${room.name}',
          _Section.states,
          _words(room.name),
          'Inspect the space to see its interior fittings and the people using it.',
        ),
      for (final condition in const [
        'operational',
        'damaged',
        'unusable',
        'scorched',
      ])
        _Entry(
          'condition:$condition',
          _Section.states,
          '${_words(condition)} building',
          'Damage can lower output and close a building. Repair when the danger has passed.',
        ),
      for (final entry in frames.entries)
        if (entry.value case {'almanac': [String title, String details]})
          _Entry(
            'sprite:${entry.key}',
            _Section.sprites,
            title,
            details,
            sprite: entry.key,
            known: techSprites.contains(entry.key),
          ),
    ];
  }

  @override
  Widget build(BuildContext context) => Dialog(
    child: SizedBox(
      width: 830,
      height: MediaQuery.sizeOf(context).height * .82,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: FutureBuilder<Map<String, dynamic>>(
          future: sprites,
          builder: (context, snapshot) {
            final frames = snapshot.data ?? const <String, dynamic>{};
            refreshCatalogue(frames);
            final terms = query.trim().toLowerCase().split(RegExp(r'\s+'));
            final filtered = _recorded
                .where(
                  (entry) =>
                      (section == null || section == entry.section) &&
                      terms.every(
                        '${entry.title} ${entry.details}'
                            .toLowerCase()
                            .contains,
                      ),
                )
                .toList();
            final locked = [
              if (includeUnknown && query.trim().isEmpty)
                for (final category in _Section.values)
                  if ((section == null || section == category) &&
                      _unrecorded.containsKey(category))
                    category,
            ];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Settlement almanac',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    Semantics(
                      container: true,
                      label:
                          '${_recorded.length} of ${_catalogue.length} entries recorded',
                      excludeSemantics: true,
                      child: Text(
                        '${_recorded.length}/${_catalogue.length} recorded',
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close almanac',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                if (snapshot.hasError)
                  const Text('The illustrated notes could not be opened.'),
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Search almanac',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (text) => setState(() {
                    query = text;
                    if (scroll.hasClients) scroll.jumpTo(0);
                  }),
                ),
                Wrap(
                  spacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    DropdownButton<_Section>(
                      value: section,
                      hint: const Text('All entries'),
                      items: [
                        const DropdownMenuItem(
                          value: null,
                          child: Text('All entries'),
                        ),
                        for (final category in _Section.values)
                          DropdownMenuItem(
                            value: category,
                            child: Text(category.label),
                          ),
                      ],
                      onChanged: (value) => setState(() {
                        section = value;
                        if (scroll.hasClients) scroll.jumpTo(0);
                      }),
                    ),
                    FilterChip(
                      label: const Text('Show undiscovered'),
                      selected: includeUnknown,
                      onSelected: (value) =>
                          setState(() => includeUnknown = value),
                    ),
                  ],
                ),
                const Divider(),
                Expanded(
                  child: filtered.isEmpty && locked.isEmpty
                      ? Center(
                          child: Semantics(
                            container: true,
                            label: 'No matching entries.',
                            liveRegion: true,
                            excludeSemantics: true,
                            child: const Text('No matching entries.'),
                          ),
                        )
                      : ListView.builder(
                          controller: scroll,
                          itemCount: filtered.length + locked.length,
                          itemBuilder: (_, index) {
                            if (index >= filtered.length) {
                              final category = locked[index - filtered.length];
                              return ListTile(
                                dense: true,
                                leading: const Icon(Icons.lock_outline),
                                title: Text(
                                  '${category.label} · ${_unrecorded[category]} undiscovered',
                                ),
                              );
                            }
                            final entry = filtered[index];
                            final file = frames[entry.sprite]?['file'];
                            final title = entry.title;
                            final details = entry.details;
                            return Semantics(
                              container: true,
                              excludeSemantics: true,
                              label: '$title. $details',
                              child: ListTile(
                                dense: true,
                                leading: SizedBox.square(
                                  dimension: 36,
                                  child: file is String
                                      ? Image.asset(
                                          'assets/$file',
                                          filterQuality: FilterQuality.none,
                                          errorBuilder: (_, _, _) => const Icon(
                                            Icons.menu_book_outlined,
                                          ),
                                        )
                                      : entry.tool == null
                                      ? const Icon(Icons.menu_book_outlined)
                                      : BuildThumbnail(entry.tool!, widget.art),
                                ),
                                title: Text(title),
                                subtitle: Text(details),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
}

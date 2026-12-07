import 'package:flame/components.dart' show Sprite, Vector2;
import 'package:material_ui/material_ui.dart' hide Text;

import 'coin_text.dart' show Text;
import 'decision_dialogue.dart';
import 'discovery_dialog.dart';

import 'model.dart';
import 'land_expansion.dart';
import 'region.dart';
import 'rules.dart';

class RegionUnlockDialog extends StatefulWidget {
  const RegionUnlockDialog(this.region, this.art, {super.key});

  final SettlementRegion region;
  final Map<String, Sprite> art;

  @override
  State<RegionUnlockDialog> createState() => _RegionUnlockDialogState();
}

class _RegionUnlockDialogState extends State<RegionUnlockDialog> {
  late final surveys = {
    for (final site in widget.region.offeredRegions) site.id: survey(site),
  };

  Landscape survey(RegionalSite site) {
    final region = widget.region;
    if (!region.connectedCharters) return region.charterLandscape(site);
    final world = region.active.colony.world,
        direction = region.charterDirection(site.id);
    if (direction == null) return world;
    final biome = region.charterBiome(site);
    final parcel = world.adjoining(direction, biome);
    return world.appendParcel(
      parcel,
      region.adjoiningTerrain(region.active, biome, direction, charter: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final region = widget.region;
    final choices = region.offeredRegions;
    final price = Rules.coins(
      region.connectedCharters
          ? SettlementRegion.connectedCharterFee
          : SettlementRegion.foundingCost,
    );
    final allocation = Rules.coins(SettlementRegion.foundingAllocation);
    final issues = {
      for (final site in choices)
        site.id: region.connectedCharters
            ? region.connectedCharterIssue(site.id)
            : region.regionalUnlockIssue(site.id),
    };
    final offers = [
      for (final site in choices)
        offer(site, issues[site.id], price, allocation),
    ];
    return DecisionOffersDialog(
      title: 'Letters of charter',
      description: choices.isEmpty
          ? 'There are no new charters on the known trails.'
          : 'Choose one of the surveyed plots.',
      dialogue: [for (final site in choices) lineFor(site)],
      offers: offers,
      actions: [
        DecisionUtility(
          label: 'Consider later',
          sprite: 'round3-scroll',
          onPressed: () => Navigator.pop(context),
        ),
        for (final (index, site) in choices.indexed)
          FilledButton(
            onPressed: issues[site.id] == null
                ? () => Navigator.pop(context, site.id)
                : null,
            child: Text('Accept ${offers[index].title}'),
          ),
      ],
    );
  }

  DecisionLine lineFor(RegionalSite site) {
    final region = widget.region;
    final patron = region.patronAt(site.id);
    final neighbour = region.connectedCharters ? region.towns[site.id] : null;
    return (
      name: patron.style,
      sprite: patron.sprite,
      words: neighbour == null
          ? patron.invitation
          : 'Our surveyors have marked the land between your roads and ${neighbour.name}. Claim this strip and you can build farther toward their border.',
    );
  }

  DecisionOffer offer(
    RegionalSite site,
    String? issue,
    String price,
    String allocation,
  ) {
    final region = widget.region;
    final patron = region.patronAt(site.id);
    final neighbour = region.connectedCharters ? region.towns[site.id] : null;
    final direction = region.connectedCharters
        ? region.charterDirection(site.id)
        : null;
    final environment = site.id == RegionalCommerce.offshoreSite
        ? 'Offshore harbour'
        : site.environment.label;
    final title = neighbour != null
        ? '${direction?.label ?? environment} toward ${neighbour.name}'
        : '$environment · ${patron.holding}';
    return DecisionOffer(
      identifier: 'charter-${site.id}',
      title: title,
      terms: [
        ('Offered by', patron.style),
        (
          'Cost',
          region.freeBuild
              ? 'Free in Creative.'
              : '$price coins from ${region.connectedCharters ? region.active.name : region.capital.name}.',
        ),
        (
          'Gain',
          region.connectedCharters
              ? 'Land adjoining ${region.active.name}.'
              : 'A new settlement with $allocation coins in its treasury.',
        ),
        if (neighbour != null)
          (
            'Connection',
            'Settlements share a local map once their land touches.',
          )
        else
          ('Promise', patron.promise),
        if (issue != null) ('Required', issue),
      ],
      details: Semantics(
        image: true,
        label: '$environment terrain survey',
        child: SizedBox(
          width: 144,
          height: 60,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _TerrainSurvey(surveys[site.id]!, widget.art),
            ),
          ),
        ),
      ),
    );
  }
}

class PatronPactDialog extends StatelessWidget {
  const PatronPactDialog(this.region, this.site, {super.key});

  final SettlementRegion region;
  final String site;

  @override
  Widget build(BuildContext context) {
    final town = region.charterTitle(site);
    final sponsor = region.patronAt(site), rival = region.rivalAt(site);
    final survey = region.rivalSurvey(site);
    return PopScope(
      canPop: false,
      child: DecisionOffersDialog(
        title: 'Two letters for $town',
        description: 'Both houses are waiting for your reply.',
        dialogue: [
          (name: sponsor.style, sprite: sponsor.sprite, words: sponsor.thanks),
          (name: rival.style, sprite: rival.sprite, words: rival.rivalPitch),
        ],
        offers: [
          DecisionOffer(
            identifier: 'patron-escort',
            title: sponsor.style,
            terms: const [('Gain', 'Faster caravans and guarded passes.')],
          ),
          DecisionOffer(
            identifier: 'patron-relay',
            title: rival.style,
            terms: [
              ('Gain', 'Regional road journeys take 10% less time.'),
              if (survey != null)
                (
                  'Survey',
                  'The envoy will chart a trail to ${survey.environment.label}.',
                ),
            ],
          ),
        ],
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context, PatronBond.sponsor),
            child: const Text('Accept escorts'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, PatronBond.rival),
            child: const Text('Share relay horses'),
          ),
        ],
      ),
    );
  }
}

class _TerrainSurvey extends CustomPainter {
  final Landscape land;
  final Map<String, Sprite> art;
  _TerrainSurvey(this.land, this.art);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width / land.width, h = size.height / land.height;
    final paint = Paint()..isAntiAlias = false;
    for (final cell in land.cells) {
      final lot = land.at(cell);
      final frame = switch (lot.terrain) {
        Terrain.water => 'water',
        Terrain.rock => 'boulder',
        Terrain.marsh => 'swamp-ground',
        _ when lot.scenery == Scenery.oak =>
          land.biomeAt(cell) == EnvironmentPreset.pineUplands
              ? 'spruce'
              : 'oak',
        _ => null,
      };
      final color = switch (lot.terrain) {
        Terrain.water => const Color(0xff346578),
        Terrain.rock => const Color(0xff66736d),
        Terrain.marsh => const Color(0xff5c7466),
        _ when lot.path => const Color(0xffc5a779),
        _ when lot.scenery == Scenery.oak || lot.terrain == Terrain.forest =>
          const Color(0xff42664c),
        _
            when land.biomeAt(cell) == EnvironmentPreset.sunlands ||
                land.biomeAt(cell) == EnvironmentPreset.paintedBadlands =>
          const Color(0xffa58058),
        _ => const Color(0xff677a52),
      };
      final x = cell.x - land.left, y = cell.y - land.top;
      paint.color = Color.lerp(
        color,
        const Color(0xffb5b292),
        (variation(land.seed, cell, 701) % 8) / 80,
      )!;
      canvas.drawRect(
        Rect.fromLTRB(
          (x * w).floorToDouble(),
          (y * h).floorToDouble(),
          ((x + 1) * w).ceilToDouble(),
          ((y + 1) * h).ceilToDouble(),
        ),
        paint,
      );
      if (frame != null && (x + y).isEven && w >= 4) {
        art[frame]?.render(
          canvas,
          position: Vector2(x * w, y * h),
          size: Vector2(w, h),
          overridePaint: Paint()
            ..filterQuality = FilterQuality.none
            ..colorFilter = ColorFilter.mode(
              Color.lerp(color, const Color(0xff9fb19b), .38)!,
              BlendMode.srcIn,
            ),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TerrainSurvey old) =>
      old.land != land || !identical(old.art, art);
}

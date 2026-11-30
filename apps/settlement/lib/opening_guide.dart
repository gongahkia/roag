import 'model.dart';
import 'colony.dart';
import 'region.dart';
import 'local_development.dart';
import 'land_expansion.dart';
import 'rules.dart';

class GuideChoice {
  final Tool? tool;
  final String? action;
  const GuideChoice.build(this.tool) : action = null;
  const GuideChoice.action(this.action) : tool = null;
}

// guidance describes existing state; it never grants money or changes simulation.
class OpeningGuide {
  final String title, message;
  final GuideChoice choice;
  final List<({String label, bool met})> requirements;
  const OpeningGuide(this.title, this.message, this.choice, this.requirements);
  factory OpeningGuide.of(SettlementRegion r) {
    final town = r.active, c = town.colony, w = c.world;
    final development = LocalDevelopment.of(town);
    final homes = w.cottages.entries
        .where((e) => w.access(e.value) != null && c.usable(e.key))
        .length;
    final markets = c.places(Place.market).toList();
    final connectedMarket = markets.any((e) => c.placeAccess(e.key) != null);
    final market = markets.any(
      (e) => c.placeAccess(e.key) != null && c.staffed(e.key),
    );
    final hasWork = c.workplaces.any(
      (e) =>
          (c.kind(e.key)?.income ?? 0) > 0 &&
          c.placeAccess(e.key) != null &&
          c.workSourceAvailable(e.key),
    );
    final village = town.stage.index >= DevelopmentStage.village.index;
    final needs = <({String label, bool met})>[
      (label: 'Four connected homes · $homes/4', met: homes >= 4),
      (
        label: 'Productive work · ${Rules.coins(c.workEarned)}/3 coins earned',
        met: c.workEarned >= 3000,
      ),
      (label: 'A staffed, road-connected Market', met: market),
      (label: 'Village reached', met: village),
      if (r.progression == ProgressionMode.discovery) ...[
        (
          label:
              'Connected improved tiles · ${development.tiles}/${r.parcelImprovements}',
          met: development.tiles >= r.parcelImprovements,
        ),
        (
          label:
              'Housing, work and social/safety types · ${development.kinds}/3',
          met: development.kinds >= 3,
        ),
      ],
      (
        label:
            'Land budget · ${Rules.coins(c.session.money)}/${Rules.coins(r.parcelPrice)} coins',
        met: c.session.money >= r.parcelPrice,
      ),
    ];
    OpeningGuide guide(String title, String message, GuideChoice choice) =>
        OpeningGuide(title, message, choice, needs);
    if (r.freeBuild) {
      return guide(
        'Build freely',
        'Creative includes all construction. Open a category to find its tools; there are no development or coin requirements.',
        const GuideChoice.build(Tool.cottage),
      );
    }
    if (c.session.money < Rules.cost('cottage') && homes < 4) {
      return guide(
        'Recover your building budget',
        'Undo can reverse recent construction while preserving time and earned income. Otherwise, run at 1× to receive the town grant; built workplaces also need residents and road access.',
        GuideChoice.action(c.session.canUndo ? 'undo' : 'resume'),
      );
    }
    if (w.cottages.length > homes) {
      return guide(
        'Reconnect your homes',
        'A home needs a usable path back to this town’s arrival lane. Extend the existing path beside the house; a disconnected road is not enough.',
        const GuideChoice.build(Tool.path),
      );
    }
    if (homes < 4) {
      return guide(
        'Welcome four households',
        'Choose Cottage, then click or drag beside the existing path. Each home welcomes one resident; an adjoining connected path is required.',
        const GuideChoice.build(Tool.cottage),
      );
    }
    if (!hasWork) {
      return guide(
        'Give residents paid work',
        'Build a Farm or Workshop beside the same connected path. Assignment and travel pay nothing; coins arrive after residents reach the workplace and work.',
        const GuideChoice.build(Tool.garden),
      );
    }
    if (!market) {
      return guide(
        markets.isEmpty
            ? 'Open a working Market'
            : 'Staff and connect the Market',
        markets.isEmpty
            ? 'Build a Market beside the connected path. It needs a resident to arrive and work there.'
            : !connectedMarket
            ? 'The Market needs a path back to the arrival lane. Repair that connection before adding another Market.'
            : 'A resident must reach the Market and work there. Run at 1× to watch staffing; at night, wait for morning. If everyone already has a job, add another connected home.',
        markets.isEmpty
            ? const GuideChoice.build(Tool.market)
            : !connectedMarket
            ? const GuideChoice.build(Tool.path)
            : const GuideChoice.action('resume'),
      );
    }
    if (!village) {
      return guide(
        'Let real work earn the milestone',
        'Use 1× while watching the first work shifts. Village needs four residents, three earned work coins and a staffed Market. Grants and building placement do not count as work.',
        const GuideChoice.action('guide'),
      );
    }
    if (r.pendingDiscovery != null) {
      return guide(
        'Choose one discovery',
        'Choose one of the three cards. View its construction list before deciding; unchosen cards remain eligible for future offers.',
        const GuideChoice.action('discoveries'),
      );
    }
    if (!development.meets(r.parcelImprovements)) {
      return guide(
        'Prepare the first parcel',
        'Connected homes, workplaces and social/safety spaces count. Add a Park and a Workshop or another home; ordinary dirt paths do not add improvement tiles.',
        const GuideChoice.build(Tool.green),
      );
    }
    if (w.parcels.isEmpty) {
      return guide(
        'Explore adjoining land',
        'Open Expand land and check the requirements. Confirming spends the quoted coins; reaching the requirements does not spend automatically.',
        const GuideChoice.action('land'),
      );
    }
    return guide(
      'Connect your new neighbours',
      'Extend roads into the new parcel. Discovered villages share this town; the Region map founds separate settlements with their own construction and residents.',
      const GuideChoice.build(Tool.path),
    );
  }
}

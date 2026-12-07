import 'model.dart';
import 'colony.dart';
import 'region.dart';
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
      if (r.hasLandOffer)
        (
          label:
              'Regional budget · ${Rules.coins(r.capital.colony.session.money)}/${Rules.coins(SettlementRegion.foundingCost)} coins',
          met: r.capital.colony.session.money >= SettlementRegion.foundingCost,
        ),
    ];
    OpeningGuide guide(String title, String message, GuideChoice choice) =>
        OpeningGuide(title, message, choice, needs);
    if (r.freeBuild) {
      return guide(
        'Build freely',
        r.researchOnlyConstruction
            ? 'Build with the tools you know. Learn more in the tech tree without spending coins.'
            : 'Creative includes all construction. Open a category to find its tools; there are no development or coin requirements.',
        const GuideChoice.build(Tool.cottage),
      );
    }
    if (c.session.money < Rules.cost('cottage') && homes < 4) {
      return guide(
        'Recover your building budget',
        'Let the town grant refill the treasury. Connected workplaces also earn income once residents arrive and start work.',
        const GuideChoice.action('resume'),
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
            : 'A resident must reach the Market and work there. Run at 2× to watch staffing; at night, wait for morning. If everyone already has a job, add another connected home.',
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
        'Use 2× while watching the first work shifts. Village needs four residents, three earned work coins and a staffed Market. Grants and building placement do not count as work.',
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
    return r.hasLandOffer
        ? guide(
            'Review the land offer',
            'Choose a charter to found a separate settlement with its own residents and treasury.',
            const GuideChoice.action('land-offer'),
          )
        : guide(
            'Village established',
            'Keep building and let residents put your workplaces and public spaces to use.',
            const GuideChoice.action('guide'),
          );
  }
}

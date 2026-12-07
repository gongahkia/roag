import 'dart:async';

import 'package:flame/components.dart' show Sprite;

import 'ruin_view.dart';
import 'frontier_life_view.dart';

import 'package:material_ui/material_ui.dart' hide Text;

import 'coin_text.dart' show Text;

import 'discovery_dialog.dart';
import 'region.dart';
import 'rules.dart';

enum FrontierChoiceResult { locate, resolved }

class FrontierChoiceDialog extends StatefulWidget {
  const FrontierChoiceDialog(
    this.region,
    this.find, {
    super.key,
    this.art = const {},
    required this.choose,
  });

  final SettlementRegion region;
  final FrontierFind find;
  final Map<String, Sprite> art;
  final bool Function(FrontierResolution) choose;

  @override
  State<FrontierChoiceDialog> createState() => _FrontierChoiceDialogState();
}

class _FrontierChoiceDialogState extends State<FrontierChoiceDialog> {
  String? notice;

  void resolve(FrontierResolution resolution) {
    if (widget.choose(resolution)) {
      Navigator.pop(context, FrontierChoiceResult.resolved);
    } else {
      setState(() {
        notice =
            widget.region.frontierIssue(widget.find, resolution: resolution) ??
            'No untouched clearing is available for the village yet.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final region = widget.region, find = widget.find;
    final issue = region.frontierIssue(find);
    final (title, outcome) = switch (find.kind) {
      FrontierKind.ruins => (
        'Study the ruins',
        'Bring ${Rules.coins(region.frontierReward(find))} coins and up to 2 Materials back to town.',
      ),
      FrontierKind.treasure => (
        'Open the cache',
        'Bring ${Rules.coins(region.frontierReward(find))} coins back to the town treasury.',
      ),
      FrontierKind.village when find.localVillage != null => (
        'Meet the village',
        find.localVillage!.managed
            ? 'Exchange greetings and keep the current building arrangements.'
            : 'Exchange greetings and leave the village in charge of its own building.',
      ),
      FrontierKind.village => (
        'Find the village',
        'Reveal the community on your map so you can connect to its lanes.',
      ),
    };
    final stock = find.supplyReward;
    final stewardship = find.localVillage?.managed == false;
    final alternate = stock != null
        ? FrontierResolution.supplies
        : stewardship
        ? FrontierResolution.stewardship
        : null;
    final alternateIssue = alternate == null
        ? null
        : region.frontierIssue(find, resolution: alternate);
    final amount = region.frontierSupplyAmount(find);
    final alternateTitle = switch (alternate) {
      FrontierResolution.supplies =>
        stock == TradeGood.provisions
            ? 'Stock the pantry'
            : 'Salvage loose stone',
      FrontierResolution.stewardship => 'Take stewardship',
      _ => 'Survey the landscape',
    };
    final survey =
        find.expedition?.report ??
        switch (find.kind) {
          FrontierKind.ruins => 'The road crew found old stonework.',
          FrontierKind.treasure =>
            'A surveyor found a cache near the new road.',
          FrontierKind.village =>
            'The road crew heard from a nearby community.',
        };

    return DecisionOffersDialog(
      title: find.label,
      description: notice ?? '',
      dialogue: [
        (
          name: 'The road surveyor',
          sprite: 'person-hood-v1-teal',
          words: survey,
        ),
      ],
      offers: [
        DecisionOffer(
          identifier: 'frontier-explore',
          title: title,
          terms: [('Gain', outcome), if (issue != null) ('Required', issue)],
        ),
        if (alternate != null)
          DecisionOffer(
            identifier: 'frontier-alternative',
            title: alternateTitle,
            terms: [
              (
                'Outcome',
                stock == null
                    ? 'Your town takes charge of future construction here.'
                    : amount == 0
                    ? 'The town stores are full.'
                    : 'Bring $amount ${stock.label.toLowerCase()} to the town stores. This uses the expedition’s reward.',
              ),
              if (alternateIssue != null) ('Required', alternateIssue),
            ],
          ),
      ],
      actions: [
        DecisionUtility(
          label: 'Consider later',
          sprite: 'round3-scroll',
          onPressed: () => Navigator.pop(context),
        ),
        DecisionUtility(
          label: 'Show on map',
          sprite: 'gate-sign',
          onPressed: () => Navigator.pop(context, FrontierChoiceResult.locate),
        ),
        if (alternate == null)
          DecisionUtility(
            label: alternateTitle,
            sprite: 'round3-written-scroll',
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => FrontierLifeView(
                find,
                region.active.colony.world.seed,
                widget.art,
              ),
            ),
          )
        else
          FilledButton(
            onPressed: alternateIssue == null ? () => resolve(alternate) : null,
            child: Text(alternateTitle),
          ),
        FilledButton(
          onPressed: issue == null
              ? () => resolve(FrontierResolution.explore)
              : null,
          child: Text(title),
        ),
      ],
    );
  }
}

class FrontierAction {
  final FrontierFind find;
  final bool visit;
  const FrontierAction(this.find, {this.visit = false});
}

class FrontierDialog extends StatefulWidget {
  final SettlementRegion region;
  final Map<String, Sprite> art;
  final VoidCallback? onChanged;
  final FrontierFind find;
  final bool Function(FrontierFind)? restore;
  const FrontierDialog(
    this.region, {
    super.key,
    required this.find,
    this.art = const {},
    this.onChanged,
    this.restore,
  });
  @override
  State<FrontierDialog> createState() => _FrontierDialogState();
}

class _FrontierDialogState extends State<FrontierDialog> {
  Timer? refresh;
  String notice = '';
  @override
  void initState() {
    super.initState();
    refresh = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    refresh?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final region = widget.region;
    final find = widget.find;
    return AlertDialog(
      title: Text(find.label),
      content: SizedBox(
        width: 540,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (notice.isNotEmpty) Text(notice),
              Row(
                children: [
                  Image.asset(
                    'assets/images/${find.sprite}.png',
                    width: 36,
                    height: 36,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.none,
                    color: const Color(0xffe4cc92),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Surveyed at ${find.focusCell.x + 1}, ${find.focusCell.y + 1}',
                      style: const TextStyle(color: Color(0xffead39b)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                find.localVillage != null
                    ? '${find.localVillage!.homes.where(region.active.colony.world.cottages.containsKey).length} homes · ${find.localVillage!.layout}. '
                          '${region.active.colony.world.pathComponent(region.active.colony.world.arrival).contains(find.localVillage!.root) ? 'Connected to your town.' : 'Independent local lanes; join them to your town with roads.'} '
                          'Click any house to inspect its resident. People use real local jobs and social spaces. '
                          '${find.localVillage!.managed ? 'You are managing further building.' : 'This community can grow toward six homes; building here puts you in charge.'}'
                    : find.kind == FrontierKind.village
                    ? find.villageSite != null
                          ? 'Previously discovered regional village: ${region.towns[find.villageSite]!.name}. Its existing map, residents and progress are preserved.'
                          : 'Reveal an older discovery in an available clearing on this map. Existing buildings and roads are kept.'
                    : 'The expedition has returned from this site.',
              ),
              const SizedBox(height: 8),
              if (!find.claimed && region.frontierIssue(find) != null)
                Text(
                  region.frontierIssue(find)!,
                  style: const TextStyle(color: Color(0xffd6b797)),
                ),
              if (find.claimed) const Text('Explored · outcome saved'),
              if (find.ruinTheme != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Restore as ${find.ruinTheme!.tool.label}: ${region.freeBuild ? 'free' : '${Rules.coins(Rules.cost(find.ruinTheme!.tool.name))} coins'}. '
                  'The restored site uses ordinary construction and can house residents. Exploration rewards are not repeated. Keep the site cell clear and a connected road beside it.',
                ),
                if (region.ruinRestored(find))
                  const Text('Restored · civic site on the town map')
                else if (find.claimed &&
                    region.ruinRestorationIssue(find) != null)
                  Text(region.ruinRestorationIssue(find)!),
                if (find.claimed &&
                    !region.ruinRestored(find) &&
                    widget.restore != null)
                  FilledButton(
                    onPressed: region.ruinRestorationIssue(find) == null
                        ? () {
                            notice = widget.restore!(find)
                                ? 'Restored on the town map.'
                                : 'Restoration could not be completed; the map was kept.';
                            setState(() {});
                          }
                        : null,
                    child: const Text('Restore heritage site'),
                  ),
              ],

              Wrap(
                spacing: 12,
                children: [
                  TextButton(
                    onPressed: () =>
                        Navigator.pop(context, FrontierAction(find)),
                    child: Text(
                      find.localVillage != null
                          ? 'View village'
                          : 'Show on map',
                    ),
                  ),
                  if (region.journeyVersion > 0)
                    TextButton(
                      onPressed: () => showDialog<void>(
                        context: context,
                        builder: (_) => FrontierLifeView(
                          find,
                          region.active.colony.world.seed,
                          widget.art,
                        ),
                      ),
                      child: const Text('Survey landscape'),
                    ),
                  if (region.journeyVersion > 0)
                    TextButton(
                      onPressed: () => showDialog<void>(
                        context: context,
                        builder: (_) => FrontierLifeView(
                          find,
                          region.active.colony.world.seed,
                          widget.art,
                          district: true,
                        ),
                      ),
                      child: const Text('Survey working district'),
                    ),
                  if (find.claimed && find.kind == FrontierKind.ruins)
                    TextButton(
                      onPressed: () async {
                        final started = await showDialog<bool>(
                          context: context,
                          builder: (_) => RuinView(
                            region: region,
                            find: find,
                            art: widget.art,
                            onChanged: () {
                              widget.onChanged?.call();
                            },
                          ),
                        );
                        if (context.mounted && started == true) {
                          Navigator.pop(context);
                        }
                      },
                      child: const Text('Survey ruins'),
                    ),
                  if (find.villageSite != null)
                    FilledButton(
                      onPressed: () => Navigator.pop(
                        context,
                        FrontierAction(find, visit: true),
                      ),
                      child: const Text('Visit village'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Back to town'),
        ),
      ],
    );
  }
}

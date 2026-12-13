import 'dart:async';

import 'package:flame/components.dart' show Sprite;

import 'package:material_ui/material_ui.dart' hide Text;

import 'coin_text.dart' show Text;

import 'decision_dialogue.dart' show DecisionLine;
import 'discovery_dialog.dart';
import 'region.dart';
import 'rules.dart';

enum FrontierChoiceResult { locate, resolved }

DecisionLine _surveyor(String words) =>
    (name: 'The road surveyor', sprite: 'person-hood-v1-teal', words: words);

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
    final alternateIssue = alternate == null || issue != null
        ? null
        : region.frontierIssue(find, resolution: alternate);
    final amount = region.frontierSupplyAmount(find);
    final alternateTitle = switch (alternate) {
      FrontierResolution.supplies =>
        stock == TradeGood.provisions
            ? 'Stock the pantry'
            : 'Salvage loose stone',
      FrontierResolution.stewardship => 'Take stewardship',
      _ => '',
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
      description: notice ?? issue ?? '',
      dialogue: [_surveyor(survey)],
      offers: [
        DecisionOffer(
          identifier: 'frontier-explore',
          title: title,
          terms: [('Gain', outcome)],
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
          onPressed: () => Navigator.pop(context),
        ),
        DecisionUtility(
          label: 'Show on map',
          onPressed: () => Navigator.pop(context, FrontierChoiceResult.locate),
        ),
        if (alternate != null)
          FilledButton(
            onPressed: issue == null && alternateIssue == null
                ? () => resolve(alternate)
                : null,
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
    final region = widget.region, find = widget.find;
    final plan = find.ruinTheme?.tool;
    final restored = plan != null && region.ruinRestored(find);
    final restoreIssue = plan != null && find.claimed && !restored
        ? region.ruinRestorationIssue(find)
        : null;
    final issue = find.claimed ? null : region.frontierIssue(find);
    final canRequestConservation =
        find.kind == FrontierKind.ruins && find.claimed && !restored;
    final conservation = region.active.conservation.orders[find.id];
    final conservationIssue = canRequestConservation && conservation == null
        ? region.conservationIssue(find)
        : null;
    final words = notice.isNotEmpty
        ? notice
        : restored
        ? 'The crew finished the ${plan.label}. You can see our work on the town map.'
        : switch (find.kind) {
            FrontierKind.ruins when find.keptSupplies =>
              'We salvaged the loose stone and sent it to the town stores.',
            FrontierKind.ruins when find.claimed => 'We finished studying the ruins and brought our finds back to town.',
            FrontierKind.treasure when find.keptSupplies =>
              'We took the provisions from the cache to the town stores.',
            FrontierKind.treasure when find.claimed =>
              'We opened the cache and brought the coins back to town.',
            FrontierKind.village when find.villageSite != null =>
              'I marked ${region.towns[find.villageSite]!.name} on the regional map. You can visit the village from here.',
            FrontierKind.village =>
              'I’ve marked the settlement our crew heard about.',
            _ => 'I’ve marked the site the crew reported.',
          };
    final proposal = plan == null || restored
        ? ''
        : 'We can restore the site as a ${plan.label}. Leave the site clear and keep a connected road beside it.';

    return DecisionOffersDialog(
      title: find.label,
      dialogue: [
        _surveyor([words, proposal].where((text) => text.isNotEmpty).join(' ')),
      ],
      offers: [
        DecisionOffer(
          identifier: 'frontier-site-report',
          title: 'Survey notes',
          terms: [
            (
              'Location',
              'Surveyed at ${find.focusCell.x + 1}, ${find.focusCell.y + 1}',
            ),
            if (restored)
              ('Status', 'Restored as ${plan.label}.')
            else if (find.claimed)
              ('Status', 'Expedition complete. The reward has been collected.'),
            if (issue != null) ('Required', issue),
          ],
          details: Align(
            alignment: Alignment.centerLeft,
            child: Image.asset(
              'assets/images/${find.sprite}.png',
              width: 32,
              height: 32,
              filterQuality: FilterQuality.none,
              color: const Color(0xffe4cc92),
              excludeFromSemantics: true,
            ),
          ),
        ),
        if (plan != null && !restored)
          DecisionOffer(
            identifier: 'frontier-restoration',
            title: 'Restore as ${plan.label}',
            terms: [
              (
                'Cost',
                region.freeBuild
                    ? 'Free'
                    : '${Rules.coins(Rules.cost(plan.name))} coins',
              ),
              (
                'Outcome',
                'A functioning ${plan.label} built through ordinary construction.',
              ),
              if (restoreIssue != null) ('Required', restoreIssue),
            ],
          ),
        if (canRequestConservation)
          DecisionOffer(
            identifier: 'frontier-conservation',
            title: 'Conserve as a Ruin Court',
            terms: [
              (
                'Cost',
                region.freeBuild
                    ? 'One Material and one Ware.'
                    : 'One Material, one Ware and 7 coins.',
              ),
              (
                'Work',
                '24 productive seconds at an Archive after studying the records.',
              ),
              if (conservationIssue != null) ('Required', conservationIssue),
              if (conservation != null)
                (
                  'Status',
                  conservation.complete
                      ? 'The Ruin Court is open to visitors.'
                      : '${conservation.progress.toStringAsFixed(1)} of 24 productive seconds.',
                ),
            ],
          ),
      ],
      actions: [
        DecisionUtility(
          label: 'Back to town',
          onPressed: () => Navigator.pop(context),
        ),
        DecisionUtility(
          label: find.localVillage != null ? 'View village' : 'Show on map',
          onPressed: () => Navigator.pop(context, FrontierAction(find)),
        ),
        if (find.villageSite != null)
          DecisionUtility(
            label: 'Visit village',
            onPressed: () =>
                Navigator.pop(context, FrontierAction(find, visit: true)),
          ),
        if (canRequestConservation && conservation == null)
          FilledButton(
            onPressed: conservationIssue == null
                ? () {
                    if (!region.conserveRuin(find)) return;
                    widget.onChanged?.call();
                    setState(
                      () => notice =
                          'We’ll conserve the remains as a Ruin Court.',
                    );
                  }
                : null,
            child: const Text('Choose conservation'),
          ),
        if (plan != null && find.claimed && !restored && widget.restore != null)
          FilledButton(
            onPressed: restoreIssue == null
                ? () => setState(() {
                    notice = widget.restore!(find)
                        ? 'We’ll send builders to restore the site.'
                        : widget.region.active.colony.session.historyError ??
                              'The crew couldn’t schedule the restoration.';
                  })
                : null,
            child: const Text('Restore heritage site'),
          ),
      ],
    );
  }
}

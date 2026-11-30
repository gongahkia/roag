import 'package:material_ui/material_ui.dart';

import 'opening_guide.dart';
import 'region.dart';
import 'rules.dart';

class OpeningGuidePanel extends StatelessWidget {
  final OpeningGuide guide;
  final VoidCallback open;
  const OpeningGuidePanel(this.guide, {required this.open, super.key});
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Next · ${guide.title}',
            style: const TextStyle(fontSize: 11, color: Color(0xffead39b)),
          ),
          TextButton(
            onPressed: open,
            child: const Text(
              'View settlement checklist',
              style: TextStyle(fontSize: 10),
            ),
          ),
        ],
      ),
    ),
  );
}

class OpeningGuideDialog extends StatelessWidget {
  final SettlementRegion region;
  const OpeningGuideDialog(this.region, {super.key});
  @override
  Widget build(BuildContext context) {
    final guide = OpeningGuide.of(region);
    final choice = guide.choice, session = region.active.colony.session;
    final actionLabel =
        choice.tool?.label ??
        switch (choice.action) {
          'undo' => 'Undo last construction',
          'resume' => 'Run at 1×',
          'land' => 'Review land requirements',
          'discoveries' => 'Review discoveries',
          _ => 'Back to building',
        };
    return AlertDialog(
      title: Text(guide.title),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(guide.message),
              const SizedBox(height: 14),
              if (!region.freeBuild)
                for (final row in guide.requirements)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      '${row.met ? '✓ Met' : '○ Needed'} · ${row.label}',
                    ),
                  ),
              const SizedBox(height: 14),
              const Text(
                'Recovery: Escape cancels an unfinished stroke. Undo reverses construction while preserving elapsed time and earned income. Remove makes a new edit; it is not a refund.',
              ),
              if (!region.freeBuild) ...[
                const SizedBox(height: 10),
                Text(
                  'Run at 1× to watch work and recovery. The town grant is ${Rules.coins(Rules.grantPerDay)} coins per day; productive work adds income. Pause with Ⅱ while planning.',
                ),
              ],
              const SizedBox(height: 10),
              const Text(
                'Adjoining parcels share this town. The Region map discovers and founds separate towns.',
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Back to settlement'),
        ),
        if (choice.action != 'guide')
          FilledButton(
            onPressed: choice.action == 'undo' && !session.canUndo
                ? null
                : () => Navigator.pop(context, choice),
            child: Text(
              choice.tool != null ? 'Choose $actionLabel' : actionLabel,
            ),
          ),
      ],
    );
  }
}

import 'package:material_ui/material_ui.dart' hide Text;

import 'coin_text.dart' show Text;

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
            child: LayoutBuilder(
              builder: (_, bounds) => Text(
                bounds.maxWidth < 115
                    ? 'Checklist'
                    : 'View settlement checklist',
                semanticsLabel: 'View settlement checklist',
                style: const TextStyle(fontSize: 10),
              ),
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
    final choice = guide.choice;
    final actionLabel =
        choice.tool?.label ??
        switch (choice.action) {
          'resume' => 'Run at 2×',
          'knowledge' => 'Open tech tree',
          'land-offer' => 'Review land offer',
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
              if (choice.tool != null) ...[
                const SizedBox(height: 14),
                const Text(
                  'Escape stops a stroke. Right-click a plan to cancel it and recover its cost.',
                ),
              ],
              if (!region.freeBuild &&
                  (choice.tool != null || choice.action == 'resume')) ...[
                const SizedBox(height: 10),
                Text(
                  'The town receives ${Rules.coins(Rules.grantPerDay)} coins each day and productive work adds income.',
                ),
              ],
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
            onPressed: () => Navigator.pop(context, choice),
            child: Text(
              choice.tool != null ? 'Choose $actionLabel' : actionLabel,
            ),
          ),
      ],
    );
  }
}

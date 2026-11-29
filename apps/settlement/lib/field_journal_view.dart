import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'field_journal.dart';

class FieldJournalView extends StatefulWidget {
  final FieldJournal journal;
  final VoidCallback onChanged;
  final String Function(String)? siteName;
  const FieldJournalView({
    super.key,
    required this.journal,
    required this.onChanged,
    this.siteName,
  });
  @override
  State<FieldJournalView> createState() => _FieldJournalViewState();
}

class _FieldJournalViewState extends State<FieldJournalView> {
  Timer? timer;
  String last = '';
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      final j = widget.journal,
          now =
              '${j.reports.length}:${j.pending?.shipment}:${j.pending?.progress.toStringAsFixed(1)}';
      if (mounted && last != now) setState(() => last = now);
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final j = widget.journal;
    return AlertDialog(
      title: const Text('Field journal'),
      content: SizedBox(
        width: 620,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Collect observations from future freight deliveries. A staffed Archive consumes one Ware and twelve productive seconds to write each first route-direction report. Copies add no reward. Instruments and fantasy scrolls are study displays; they reveal no unseen ground.',
              ),
              TextButton(
                onPressed: () {
                  setState(() => j.enabled = !j.enabled);
                  widget.onChanged();
                },
                child: Text(
                  j.enabled
                      ? 'Pause journey collection'
                      : 'Collect future journeys',
                ),
              ),
              Text(
                '${j.reports.values.where((r) => r.complete).length} written · ${j.reports.values.where((r) => !r.complete).length} awaiting Archive work · capacity 128 distinct directions',
              ),
              if (j.reports.isEmpty)
                const Text(
                  'No recorded deliveries yet. Establish a staffed regional freight route; cancelled or returned cargo earns no report.',
                ),
              for (final r in j.reports.values)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    '${widget.siteName?.call(r.origin) ?? r.origin} → ${widget.siteName?.call(r.destination) ?? r.destination} · ${r.complete ? 'Written report' : '${r.progress.toStringAsFixed(1)}/12s'}\n${r.quantity} ${r.good} · ${(r.delivered - r.departed).toStringAsFixed(1)}s journey · ${r.path.length} recorded route ${r.path.length == 1 ? 'leg' : 'legs'} · Shipment #${r.shipment.split('-').last}',
                  ),
                ),
              const SizedBox(height: 12),
              const Text('Waystation and study collection'),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final p in JourneyArt.props.entries)
                    SizedBox(
                      width: 126,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(
                            'assets/images/${p.key}.png',
                            width: 36,
                            height: 36,
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.none,
                            color: const Color(0xffd4c598),
                            colorBlendMode: BlendMode.srcIn,
                          ),
                          Text(p.value, style: const TextStyle(fontSize: 11)),
                        ],
                      ),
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
          child: const Text('Close field journal'),
        ),
      ],
    );
  }
}

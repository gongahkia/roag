import 'dart:async';

import 'package:material_ui/material_ui.dart' hide Text;

import 'coin_text.dart' show Text;

import 'colony.dart';
import 'model.dart';

class FerryDialog extends StatefulWidget {
  final Colony colony;
  final VoidCallback changed;
  const FerryDialog(this.colony, {super.key, required this.changed});
  @override
  State<FerryDialog> createState() => _FerryDialogState();
}

class _FerryDialogState extends State<FerryDialog> {
  String? a, b;
  Timer? refresh;
  @override
  void initState() {
    super.initState();
    final docks = widget.colony.places(Place.ferryLanding).toList();
    a = docks.firstOrNull?.key;
    b = docks.length > 1 ? docks[1].key : null;
    refresh = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    refresh?.cancel();
    super.dispose();
  }

  String landing(String id) {
    final cell = widget.colony.world.places[id];
    return cell == null
        ? 'Removed landing'
        : 'Landing at ${cell.x + 1}, ${cell.y + 1}';
  }

  void change(bool Function() edit) {
    if (edit()) {
      widget.changed();
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.colony, docks = c.places(Place.ferryLanding).toList();
    final issue = c.ferryConnectionIssue(a, b);
    return AlertDialog(
      title: const Text('Passenger ferries'),
      content: SizedBox(
        width: 580,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Pair two Ferry Landings across connected, unbridged water. Each landing costs 12 coins in Survival and includes a road approach; pairing has no extra charge. One actual dockkeeper at either end runs departures. Boats carry two passengers at a time.',
              ),
              const SizedBox(height: 14),
              if (docks.length < 2)
                const Text(
                  'Build two Ferry Landings beside water to connect them.',
                ),
              if (docks.isNotEmpty) ...[
                DropdownButtonFormField<String>(
                  key: ValueKey('from-$a'),
                  initialValue: docks.any((d) => d.key == a) ? a : null,
                  decoration: const InputDecoration(labelText: 'First landing'),
                  items: [
                    for (final d in docks)
                      DropdownMenuItem(
                        value: d.key,
                        child: Text(landing(d.key)),
                      ),
                  ],
                  onChanged: (v) => setState(() => a = v),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  key: ValueKey('to-$b'),
                  initialValue: docks.any((d) => d.key == b) ? b : null,
                  decoration: const InputDecoration(labelText: 'Other landing'),
                  items: [
                    for (final d in docks)
                      DropdownMenuItem(
                        value: d.key,
                        child: Text(landing(d.key)),
                      ),
                  ],
                  onChanged: (v) => setState(() => b = v),
                ),
                if (issue != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(issue),
                  ),
                FilledButton(
                  onPressed: issue == null
                      ? () => change(() => c.connectFerry(a!, b!))
                      : null,
                  child: const Text('Connect landings'),
                ),
              ],
              for (final f in c.ferries) ...[
                const Divider(height: 28),
                Row(
                  children: [
                    Image.asset(
                      'assets/images/ferry-hull.png',
                      width: 36,
                      height: 36,
                      filterQuality: FilterQuality.none,
                      color: const Color(0xffe4cc92),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text('${landing(f.a)} ↔ ${landing(f.b)}')),
                  ],
                ),
                const SizedBox(height: 8),
                Text(c.ferryStatus(f)),
                Text(
                  '${f.delivered} passenger journeys delivered · ${f.trips} voyages',
                ),
                if (f.passengers.isNotEmpty)
                  Text(
                    'Aboard: ${f.passengers.map((id) => c.actor(id)?.name ?? 'Departed passenger').join(', ')}',
                  ),
                if (c.ferryQueue(f).isNotEmpty ||
                    c.ferryQueue(f, other: true).isNotEmpty)
                  Text(
                    'Waiting: ${[...c.ferryQueue(f), ...c.ferryQueue(f, other: true)].map((p) => p.name).join(', ')}',
                  ),
                Wrap(
                  spacing: 10,
                  children: [
                    TextButton(
                      onPressed: () =>
                          change(() => c.setFerryPaused(f.id, !f.paused)),
                      child: Text(
                        f.paused ? 'Resume departures' : 'Pause departures',
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context, f.id),
                      child: const Text('View ferry deck'),
                    ),
                    if (f.underway && !f.returning)
                      TextButton(
                        onPressed: () => change(() => c.returnFerry(f.id)),
                        child: const Text('Return to departure landing'),
                      ),
                    TextButton(
                      onPressed: !f.underway && f.passengers.isEmpty
                          ? () => change(() => c.removeFerry(f.id))
                          : null,
                      child: const Text('Remove connection'),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              const Text(
                'Wind and snow hold new departures. A boat already sailing can finish, wait for access, or return along its travelled course. Restore blocked water and landing roads before resuming. Work and visits complete only after passengers physically arrive.',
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

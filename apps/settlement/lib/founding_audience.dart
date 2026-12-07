import 'package:material_ui/material_ui.dart';

import 'discovery_dialog.dart';
import 'region.dart';

class FoundingAudience extends StatefulWidget {
  const FoundingAudience(this.region, {super.key});

  final SettlementRegion region;

  @override
  State<FoundingAudience> createState() => _FoundingAudienceState();
}

class _FoundingAudienceState extends State<FoundingAudience> {
  late String name = widget.region.capital.name;
  String? issue;

  void accept() {
    final region = widget.region;
    try {
      if (region.rename(region.capital.siteId, name)) {
        Navigator.pop(context, true);
      }
    } on FormatException catch (error) {
      setState(() => issue = error.message);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    child: DecisionOffersDialog(
      title: 'An audience with the King',
      dialogue: const [
        (
          name: 'The King',
          sprite: 'person-librarian-body-v1-cream',
          words: 'I grant you the land at the end of this road. Build a town there. What name shall my scribe enter in the charter?',
        ),
      ],
      offers: [
        DecisionOffer(
          identifier: 'founding-plot',
          title: 'The founding plot',
          terms: const [
            ('Grant', 'Your first plot of land, a gift from the Crown.'),
          ],
          details: TextFormField(
            initialValue: name,
            maxLength: 32,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: 'Town name',
              errorText: issue,
            ),
            onChanged: (value) {
              name = value;
              if (issue != null) setState(() => issue = null);
            },
            onFieldSubmitted: (_) => accept(),
          ),
        ),
      ],
      actions: [
        FilledButton(onPressed: accept, child: const Text('Accept the land')),
      ],
    ),
  );
}

import 'dart:async';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart' hide Text;

import 'coin_text.dart' show Text;

import 'actor_atlas.dart';
import 'appearance.dart';
import 'climate.dart' show Calendar;
import 'colony.dart';
import 'model.dart' show Place;
import 'resident_identity.dart';
import 'residents.dart';
import 'region.dart';
import 'rules.dart';
import 'special_event.dart';
import 'town_noticeboard.dart';

class TownLifeDialog extends StatefulWidget {
  const TownLifeDialog({super.key, required this.region, this.atlas});

  final SettlementRegion region;
  final ui.Image? atlas;

  @override
  State<TownLifeDialog> createState() => _TownLifeDialogState();
}

class _Townsperson {
  _Townsperson(this.title, this.notes, [this.person])
    : searchName = title.toLowerCase();

  final String title, searchName;
  final String Function() notes;
  final Resident? person;

  bool matches(List<String> terms) {
    if (terms.every(searchName.contains)) return true;
    final full = '$searchName ${notes().toLowerCase()}';
    return terms.every(full.contains);
  }
}

class _TownLifeDialogState extends State<TownLifeDialog> {
  final _updates = ValueNotifier(0);
  final _scroll = ScrollController();
  late final Timer _refresh;
  late Colony _colony;
  late Map<String, (Resident, String)> _residents;
  late Map<String, Visit> _visitors;
  late int _familyDay;
  List<String> _terms = const [];
  List<_Townsperson> _roster = const [], _visible = const [];

  @override
  void initState() {
    super.initState();
    _rebuildRoster();
    _refresh = Timer.periodic(const Duration(seconds: 1), (_) {
      final colony = widget.region.active.colony;
      if (!_sameRoster(colony)) {
        setState(_rebuildRoster);
      } else if (_terms.isNotEmpty) {
        final next = _filter();
        if (next.length != _visible.length ||
            next.indexed.any(
              (entry) => !identical(entry.$2, _visible[entry.$1]),
            )) {
          setState(() => _visible = next);
        }
      }
      _updates.value++;
    });
  }

  bool _sameRoster(Colony colony) =>
      identical(_colony, colony) &&
      _familyDay == colony.households.updated &&
      _residents.length == colony.people.length &&
      _visitors.length == colony.visits.length &&
      colony.people.entries.every(
        (entry) => _residents[entry.key] == (entry.value, entry.value.name),
      ) &&
      colony.visits.entries.every(
        (entry) => identical(_visitors[entry.key], entry.value),
      );

  @override
  void dispose() {
    _refresh.cancel();
    _updates.dispose();
    _scroll.dispose();
    super.dispose();
  }

  List<_Townsperson> _filter() => _terms.isEmpty
      ? _roster
      : _roster.where((person) => person.matches(_terms)).toList();

  void _search(String text) {
    final value = text.trim().toLowerCase();
    setState(() {
      _terms = value.isEmpty ? const [] : value.split(RegExp(r'\s+'));
      _visible = _filter();
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Townsfolk'),
    content: SizedBox(
      width: 500,
      height: (MediaQuery.sizeOf(context).height * .57).clamp(110, 510),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.region.active.name, style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 12),
          TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              labelText: 'Search townsfolk',
            ),
            onChanged: _search,
          ),
          const SizedBox(height: 10),
          Expanded(
            child: _visible.isEmpty
                ? Align(
                    alignment: Alignment.topLeft,
                    child: Text(
                      _terms.isNotEmpty
                          ? 'No matches.'
                          : 'No one lives here yet.',
                    ),
                  )
                : Scrollbar(
                    controller: _scroll,
                    thumbVisibility: true,
                    child: ListView.separated(
                      controller: _scroll,
                      primary: false,
                      addAutomaticKeepAlives: false,
                      itemCount: _visible.length,
                      separatorBuilder: (_, _) => const Divider(height: 16),
                      itemBuilder: (context, index) =>
                          _row(context, _visible[index]),
                    ),
                  ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Close'),
      ),
    ],
  );

  Widget _row(BuildContext context, _Townsperson row) {
    final person = row.person, atlas = widget.atlas;
    return Semantics(
      label: person == null ? null : 'Follow ${row.title}',
      button: person != null,
      child: InkWell(
        onTap: person == null
            ? null
            : () => Navigator.pop(context, person.homeId),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (person != null)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: atlas == null
                    ? Image.asset(
                        'assets/images/${Appearance.sprite(person.bodyId, person.palette)}.png',
                        excludeFromSemantics: true,
                        width: 84,
                        height: 84,
                        filterQuality: FilterQuality.none,
                      )
                    : RepaintBoundary(
                        child: CustomPaint(
                          size: const Size.square(84),
                          painter: _TownPortrait(
                            atlas,
                            ActorAtlas.frame(person.bodyId, person.palette),
                          ),
                        ),
                      ),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row.title,
                    style: const TextStyle(
                      color: Color(0xffead39b),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  ValueListenableBuilder<int>(
                    valueListenable: _updates,
                    builder: (_, _, _) => Text(
                      row.notes(),
                      style: const TextStyle(height: 1.4, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _rebuildRoster() {
    final colony = _colony = widget.region.active.colony;
    _familyDay = colony.households.updated;
    _residents = colony.people.map(
      (id, person) => MapEntry(id, (person, person.name)),
    );
    _visitors = Map.of(colony.visits);
    final residents = colony.people.values.toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    final counts = <String, int>{};
    for (final person in residents) {
      counts.update(person.name, (n) => n + 1, ifAbsent: () => 1);
      for (final relative in colony.familyOf(person.homeId)) {
        counts.update(relative.name, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    String titleAt(String name, String home) {
      final cell = colony.world.cottages[home];
      return counts[name] == 1 || cell == null
          ? name
          : '$name · Home ${cell.x + 1}, ${cell.y + 1}';
    }

    _roster = [
      for (final person in residents) ...[
        _Townsperson(
          titleAt(person.name, person.homeId),
          () => residentNotes(colony, person),
          person,
        ),
        for (final relative in colony.familyOf(person.homeId))
          _Townsperson(
            titleAt(relative.name, person.homeId),
            () =>
                '${titleAt(person.name, person.homeId)}’s ${relative.relationship(colony.day)}. '
                'Lives in the same home.',
          ),
      ],
      for (final visit in _visitors.values)
        _Townsperson(
          visit.actor.name,
          () => '${visit.role.label}. ${visit.state}.',
          visit.actor,
        ),
    ];
    _visible = _filter();
  }
}

class _TownPortrait extends CustomPainter {
  const _TownPortrait(this.atlas, this.bounds);

  final ui.Image atlas;
  final Rect bounds;
  static final _paint = Paint()..filterQuality = FilterQuality.none;

  @override
  void paint(Canvas canvas, Size size) =>
      canvas.drawImageRect(atlas, bounds, Offset.zero & size, _paint);

  @override
  bool shouldRepaint(_TownPortrait oldDelegate) =>
      oldDelegate.atlas != atlas || oldDelegate.bounds != bounds;
}

class TownChroniclePanel extends StatefulWidget {
  const TownChroniclePanel({
    super.key,
    required this.region,
    required this.town,
    required this.controller,
    required this.searchFocus,
    required this.header,
    this.landOffer,
    this.onNoticeboardChanged,
    this.letters = const {},
    this.frontierChoices = const [],
    this.readFrontier,
  });

  final SettlementRegion region;
  final RegionalTown town;
  final ScrollController controller;
  final FocusNode searchFocus;
  final Widget header;
  final VoidCallback? landOffer;
  final ValueChanged<bool>? onNoticeboardChanged;
  final Map<
    String,
    ({VoidCallback open, int pending, String sprite, String? summary})
  >
  letters;
  final List<FrontierFind> frontierChoices;
  final ValueChanged<FrontierFind>? readFrontier;

  List<TownNotice> get notices => <TownNotice>[
    if (landOffer case final open?)
      TownNotice(
        title: region.landOfferReminder,
        sprite: 'round3-scroll',
        pending: 1,
        open: open,
      ),
    for (final letter in letters.entries)
      TownNotice(
        title: letter.key,
        sprite: letter.value.sprite,
        detail: letter.value.summary,
        pending: letter.value.pending,
        open: letter.value.open,
      ),
    if (readFrontier case final read?)
      for (final find in frontierChoices)
        TownNotice(
          title: find.label,
          category: 'Survey · ${find.cell.x + 1}, ${find.cell.y + 1}',
          detail: find.surveySummary,
          sprite: find.sprite,
          pending: 1,
          open: () => read(find),
        ),
  ];

  Future<void> openNoticeboard(
    BuildContext context,
    List<TownNotice> entries,
  ) async {
    final changed = onNoticeboardChanged;
    final TownNotice? selected;
    changed?.call(true);
    try {
      selected = await showDialog<TownNotice>(
        context: context,
        builder: (_) => TownNoticeboard(town.name, [
          ...entries.where((notice) => notice.pending > 0),
          ...entries.where((notice) => notice.pending == 0),
        ]),
      );
    } finally {
      // release the board before the selected letter opens its own decision.
      changed?.call(false);
    }
    if (context.mounted) selected?.open();
  }

  @override
  State<TownChroniclePanel> createState() => _TownChroniclePanelState();
}

class _TownChroniclePanelState extends State<TownChroniclePanel> {
  Timer? refresh;
  Object? stamp;
  Calendar? calendar;
  Map<Key, _ChronicleLine> entries = const {};
  Widget? newsList;
  List<String> terms = const [];

  @override
  void initState() {
    super.initState();
    syncNews();
    refresh = Timer.periodic(const Duration(seconds: 1), (_) {
      if (syncNews()) setState(() {});
    });
  }

  @override
  void didUpdateWidget(TownChroniclePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.town, widget.town) ||
        !identical(oldWidget.region, widget.region)) {
      entries = const {};
      stamp = null;
      syncNews();
    }
  }

  @override
  void dispose() {
    refresh?.cancel();
    super.dispose();
  }

  bool syncNews() {
    final town = widget.town, colony = town.colony, region = widget.region;
    final currentCalendar = colony.climate.calendar;
    final current = (
      town,
      town.chronicle.revision,
      currentCalendar,
      colony.special,
      colony.stories.lastOrNull,
      colony.incidentHistory.lastOrNull,
      colony.visitHistory.lastOrNull,
      Object.hashAll(
        colony.visits.values.map((visit) => (visit.id, visit.state)),
      ),
      region.history.lastOrNull,
    );
    if (stamp == current) return false;
    stamp = current;
    final previous = identical(calendar, currentCalendar)
        ? entries
        : const <Key, _ChronicleLine>{};
    calendar = currentCalendar;
    final occurrences = <ChronicleNews, int>{};
    final next = <Key, _ChronicleLine>{};
    for (final entry in townNews(region, town)) {
      final occurrence = occurrences.update(
        entry,
        (count) => count + 1,
        ifAbsent: () => 0,
      );
      final key = ValueKey((entry, occurrence));
      next[key] = previous[key] ?? _ChronicleLine(key, entry, currentCalendar);
    }
    entries = next;
    filter();
    return true;
  }

  void filter() {
    final rows = entries.values
        .where((row) => terms.isEmpty || terms.every(row.searchText.contains))
        .toList(growable: false);
    final indices = {for (final (index, row) in rows.indexed) row.key: index};
    newsList = rows.isEmpty
        ? null
        : SliverPadding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 18),
            sliver: SliverList.builder(
              addAutomaticKeepAlives: false,
              itemCount: rows.length,
              findChildIndexCallback: (key) => indices[key],
              itemBuilder: (_, index) => rows[index].widget,
            ),
          );
  }

  void search(String value) {
    final query = value.trim().toLowerCase();
    setState(() {
      terms = query.isEmpty ? const [] : query.split(RegExp(r'\s+'));
      filter();
    });
    if (widget.controller.hasClients) widget.controller.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final colony = widget.town.colony;
    final inbox = widget.notices;
    final pending = inbox.fold(0, (count, entry) => count + entry.pending);
    final date = Text(
      'Day ${colony.day} · ${colony.phase}',
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.bold,
        color: Color(0xffe8d096),
      ),
    );
    final inboxButton = inbox.isEmpty
        ? null
        : TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size(0, 30),
              padding: const EdgeInsets.symmetric(horizontal: 3),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: () => widget.openNoticeboard(context, inbox),
            child: _InboxLabel(pending),
          );
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 5),
          child: LayoutBuilder(
            builder: (_, constraints) {
              final narrow = constraints.maxWidth < 240;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Town chronicle', style: TextStyle(fontSize: 13)),
                  const SizedBox(height: 6),
                  if (narrow || inboxButton == null)
                    date
                  else
                    Row(
                      children: [
                        Expanded(child: date),
                        Flexible(child: inboxButton),
                      ],
                    ),
                  Text(
                    '${colony.season.label} · ${colony.weather.label}',
                    style: const TextStyle(
                      fontSize: 10,
                      color: Color(0xffb8b894),
                    ),
                  ),
                  if (narrow && inboxButton != null) inboxButton,
                  TextField(
                    focusNode: widget.searchFocus,
                    style: const TextStyle(fontSize: 11),
                    decoration: InputDecoration(
                      isDense: true,
                      label: Text(
                        constraints.maxWidth < 142
                            ? 'Search'
                            : 'Search chronicle',
                        semanticsLabel: 'Search chronicle',
                      ),
                      labelStyle: const TextStyle(fontSize: 12),
                      prefixIcon: narrow
                          ? null
                          : const Icon(Icons.search, size: 16),
                    ),
                    onChanged: search,
                  ),
                ],
              );
            },
          ),
        ),
        Expanded(
          child: Scrollbar(
            controller: widget.controller,
            thumbVisibility: true,
            child: CustomScrollView(
              controller: widget.controller,
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  sliver: SliverToBoxAdapter(child: widget.header),
                ),
                if (newsList case final list?)
                  list
                else
                  SliverPadding(
                    padding: const EdgeInsets.all(12),
                    sliver: SliverToBoxAdapter(
                      child: Text(
                        terms.isEmpty
                            ? 'There is no town news yet.'
                            : 'No matches.',
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

enum NewsTone {
  routine('', Icons.circle, Color(0xffb8b894)),
  good('Good news', Icons.wb_sunny_outlined, Color(0xffbbd69c)),
  warning('Warning', Icons.warning_amber, Color(0xffffbd9d)),
  milestone('Milestone', Icons.flag_outlined, Color(0xffebcf88));

  const NewsTone(this.label, this.icon, this.color);
  final String label;
  final IconData icon;
  final Color color;
}

typedef ChronicleNews = ({double at, String text, NewsTone tone});

class _InboxLabel extends StatelessWidget {
  const _InboxLabel(this.pending);

  final int pending;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      hint: pending > 0 ? '$pending pending' : null,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.inbox_outlined, size: 14),
          const SizedBox(width: 5),
          const Flexible(
            child: Text('Town inbox', style: TextStyle(fontSize: 11)),
          ),
          if (pending > 0) ...[
            const SizedBox(width: 7),
            ExcludeSemantics(child: PendingNoticeBadge(pending)),
          ],
        ],
      ),
    );
  }
}

class _ChronicleLine {
  _ChronicleLine(this.key, this.entry, this.calendar);

  final Key key;
  final ChronicleNews entry;
  final Calendar calendar;
  late final date =
      '${newsDate(entry.at)} · ${calendar.season(entry.at).label}';
  late final searchText = '$date ${entry.tone.label} ${entry.text}'
      .toLowerCase();
  late final widget = _ChronicleRow(key: key, entry: entry, date: date);
}

class _ChronicleRow extends StatelessWidget {
  const _ChronicleRow({super.key, required this.entry, required this.date});
  final ChronicleNews entry;
  final String date;

  @override
  Widget build(BuildContext context) {
    final tone = entry.tone;
    final notable = tone != NewsTone.routine;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              date,
              style: const TextStyle(fontSize: 10, color: Color(0xffc5c6a6)),
            ),
            if (notable)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(tone.icon, size: 13, color: tone.color),
                  const SizedBox(width: 4),
                  Text(
                    tone.label,
                    style: TextStyle(
                      fontSize: 9,
                      color: tone.color,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          entry.text,
          style: TextStyle(
            fontSize: 11,
            height: 1.4,
            color: notable ? tone.color : null,
          ),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: notable
          ? Semantics(
              identifier: 'chronicle-${tone.name}',
              container: true,
              child: Container(
                decoration: BoxDecoration(
                  color: tone.color.withValues(alpha: .085),
                  border: Border(left: BorderSide(color: tone.color, width: 3)),
                ),
                padding: const EdgeInsets.fromLTRB(9, 7, 8, 8),
                child: content,
              ),
            )
          : content,
    );
  }
}

final _goodLocalNews = {
  SpecialEvent.newsFor(SpecialKind.harvest),
  SpecialEvent.newsFor(SpecialKind.marketDay),
};

NewsTone _regionalTone(Map<String, Object?> fact) => switch (fact['kind']) {
  'land-unlocked' ||
  'founding' ||
  'development' ||
  'project' ||
  'technology-learned' ||
  'discovery-chosen' ||
  'ruin-restored' ||
  'ruin-conserved' ||
  'village-revealed' ||
  'harbour-charted' => NewsTone.milestone,
  'delivery' ||
  'regional-recovery' ||
  'craft-commission' ||
  'civic-order-complete' => NewsTone.good,
  'civic-order' => NewsTone.milestone,
  'regional-interruption' ||
  'merchant-warning' ||
  'shipment-cancelled' ||
  'shipment-lost' => NewsTone.warning,
  'patron' when (fact['text'] as String).contains('withdrew their letters') =>
    NewsTone.warning,
  'patron'
      when (fact['text'] as String).startsWith('Letters of charter arrived') =>
    NewsTone.milestone,
  _ => NewsTone.routine,
};

List<ChronicleNews> townNews(SettlementRegion region, RegionalTown town) {
  final colony = town.colony;
  final incidents = {
    for (final incident in colony.incidentHistory) incident.id: incident,
  };
  final entries = <ChronicleNews>[
    for (final entry in town.chronicle.entries)
      (
        at: entry.at,
        text: entry.text,
        tone: switch (entry.text) {
          final line when line.endsWith('The household is in mourning.') =>
            NewsTone.warning,
          final line
              when _goodLocalNews.contains(line) ||
                  line.endsWith('The household welcomed a child.') ||
                  line.endsWith('began helping the household.') =>
            NewsTone.good,
          _ => NewsTone.routine,
        },
      ),
    if (colony.special case final event?)
      if (!town.chronicle.entries.any(
        (entry) => entry.at == event.starts && entry.text == event.news,
      ))
        (
          at: event.starts,
          text: event.news,
          tone: event.kind == SpecialKind.rain
              ? NewsTone.routine
              : NewsTone.good,
        ),
    for (final fact in colony.stories)
      if (fact.kind != 'scenario' &&
          (fact.kind == 'warning' ||
              fact.kind == 'passage' ||
              !incidents.containsKey(fact.source)))
        (
          at: fact.time,
          text: storyText(colony, fact),
          tone: switch (fact.kind) {
            'warning' => NewsTone.warning,
            'passage' || 'recovery' => NewsTone.good,
            _ => NewsTone.routine,
          },
        ),
    for (final incident in incidents.values)
      (
        at: incident.ends,
        text: incidentText(incident),
        tone: incident.damage > 0 ? NewsTone.warning : NewsTone.good,
      ),
    for (final visit in colony.visits.values)
      if (!visit.completed && visit.freight == null)
        (
          at: visit.starts,
          text: '${visit.actor.name} is visiting. ${visit.state}.',
          tone: NewsTone.routine,
        ),
    for (final visit in colony.visitHistory)
      (at: visit.at, text: visitText(visit), tone: NewsTone.routine),
    for (final fact in region.history)
      if (fact['site'] == town.siteId || fact['kind'] == 'patron')
        (
          at: (fact['at'] as num).toDouble(),
          text: regionalNews(town, fact),
          tone: _regionalTone(fact),
        ),
  ]..sort((a, b) => b.at.compareTo(a.at));
  return entries;
}

String residentNotes(Colony colony, Resident person) {
  final workplace = colony.kind(person.workId);
  final preference = switch (person.trait) {
    Trait.brisk => 'Walks at a brisk pace.',
    Trait.sociable => 'Enjoys spending time with neighbours.',
    Trait.greenThumb => 'Prefers farm work.',
  };
  final mood = colony.happiness(person);
  final feeling = mood >= 70
      ? 'Seems content.'
      : mood >= 45
      ? 'Seems settled.'
      : 'Seems uneasy.';
  final constructionRole = colony.construction.roleOf(person);
  final work = constructionRole != null
      ? 'Working as a ${constructionRole.toLowerCase()}.'
      : workplace == null
      ? 'Looking for work.'
      : workplace == Place.surveyCamp
      ? 'Surveys ridges and checks retaining works at the Survey Camp.'
      : workplace.occupation != null
      ? 'Works at the ${workplace.label} as ${workplace.occupation}'
      : 'Works at the ${workplace.label}.';
  final home = !person.arrived
      ? 'Still moving in.'
      : !colony.connected(person)
      ? 'The road from home is cut off.'
      : '';
  final earnings = person.earned == 0
      ? ''
      : 'Has earned ${Rules.coins(person.earned)} coins through work.';
  return [
    '${person.peopleKind.label} · ${person.activity.label}.',
    preference,
    work,
    feeling,
    if ((colony.households.homes[person.homeId]?.mourningUntil ?? 0) >
        colony.day)
      'Their household is in mourning.',
    if (home.isNotEmpty) home,
    if (earnings.isNotEmpty) earnings,
  ].join(' ');
}

String newsDate(double clock) {
  final time = clock % Rules.day;
  final phase = time < Rules.morningEnd
      ? 'Morning'
      : time < Rules.eveningStart
      ? 'Day'
      : time < Rules.nightStart
      ? 'Evening'
      : 'Night';
  return 'Day ${(clock / Rules.day).floor() + 1} · $phase';
}

String storyText(Colony colony, StoryFact fact) {
  if (fact.kind == 'warning') {
    final subject = fact.outcome.split(' warning at ').first;
    final regional = IncidentKind.values
        .where((kind) => kind.regionalTitle == subject)
        .firstOrNull;
    if (regional?.regionalDescription case final words?) return words;
    return 'Word went around town about ${subject.toLowerCase()}.';
  }
  if (fact.kind == 'passage') {
    return 'The road to the far plateau stayed open, and people carried on working there.';
  }
  final names = fact.participants
      .map((id) => colony.actor(id)?.name)
      .nonNulls
      .toSet()
      .join(', ');
  return names.isEmpty
      ? fact.outcome
      : '${fact.outcome} People involved included $names.';
}

String incidentText(IncidentMemory incident) {
  final subject = switch (incident.kind) {
    'fire' => 'The fire',
    'wildlife' => 'The disturbance in the fields',
    'flood' => 'The storm surge',
    'raiders' => 'The trouble with the road brigand',
    'caravan' => 'The stranded caravan’s stop',
    'coldSnap' => 'The cold front',
    'caveObstruction' => 'The trouble with loose stone',
    'groveCat' => 'The grove cat’s visit',
    'caveBats' => 'The disturbance in the caverns',
    'riverFlood' => 'The river went down and the banks reopened.',
    'rockfall' => 'The pass reopened after the rockfall.',
    'windthrow' => 'The wind dropped and the woodland road reopened.',
    'bogRoad' => 'The bog road firmed up and travellers set out again.',
    'drySpell' => 'The dry spell broke and the fields began to recover.',
    'harvestFrost' => 'The frost lifted and the fields began to recover.',
    'piracy' =>
      incident.outcome == 'the harbour watch drove off the sail'
          ? 'The harbour watch drove off the suspicious sail.'
          : 'The suspicious sail moved on and harbour traffic resumed.',
    'harbourGale' => 'The wind dropped and the harbour reopened.',
    'hailstorm' => 'The hail passed and work resumed in the fields.',
    'typhoon' => 'The typhoon passed and the tide receded.',
    'earthquake' => 'The ground stopped shaking and the road reopened.',
    'eruption' => 'The ash settled and the roads reopened.',
    'forestFire' => 'The woodland fire',
    'woodlandDecline' =>
      incident.outcome == 'new planting restored the timber stand'
          ? 'New planting restored the timber stand.'
          : 'Foresters returned to work among the surviving trees.',
    'outbreak' =>
      incident.outcome == 'care reached the households'
          ? 'Care reached the sick households and the spread slowed.'
          : 'The household illness subsided.',
    'strike' =>
      incident.outcome == 'neighbours reached an agreement and work resumed'
          ? 'Neighbours reached an agreement and work resumed.'
          : 'Workers returned after the stoppage.',
    'riot' =>
      incident.outcome == 'the watch and neighbours reopened the street'
          ? 'The Watch and neighbours reopened the street.'
          : 'The crowd dispersed and the street reopened.',
    'violentCrime' =>
      incident.outcome == 'the Watch restored safety to the streets'
          ? 'The Watch restored safety to the streets.'
          : 'The attacks stopped and neighbours ventured out.',
    'borderRaid' => 'The trouble with the border raiders',
    _ => 'The incident',
  };
  return [
    subject.endsWith('.') ? subject : '$subject came to an end.',
    if (incident.kind == 'caravan' &&
        incident.outcome == 'assisted and departed')
      'The caravan left with help from the town.',
    if (incident.kind == 'raiders' && incident.outcome == 'driven away')
      'The brigand was driven off.',
    if (incident.sheltered > 0) 'Some residents took shelter.',
    if (incident.responders > 0) 'People from town came to help.',
    if (incident.damage > 0) 'The trouble left damage behind.',
  ].join(' ');
}

String visitText(VisitMemory visit) {
  final deed = switch (visit.role) {
    VisitorRole.merchant => 'finished trading at the Market',
    VisitorRole.storyteller => 'finished telling stories in town',
    VisitorRole.guide => 'shared news of the local trails',
    VisitorRole.librarian => 'held a public reading',
    VisitorRole.musician => 'finished a concert',
  };
  return '${visit.name ?? visit.role.personName} $deed.';
}

String regionalNews(RegionalTown town, Map<String, Object?> fact) {
  final text = fact['text'] as String;
  return switch (fact['kind']) {
    'founding' => '${town.name} was founded with a treasury of 50 coins.',
    'communities' => 'The town welcomed neighbours from across the region.',
    'new-frontiers' =>
      'Travellers brought word of inhabited country beyond the old trails.',
    'discovery-offer' => 'Word of a new discovery reached town.',
    'merchant-opportunity' =>
      'Word of the town’s wares reached a travelling merchant.',
    _ => text,
  };
}

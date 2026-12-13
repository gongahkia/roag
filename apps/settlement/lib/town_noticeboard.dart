import 'package:material_ui/material_ui.dart';

class TownNotice {
  const TownNotice({
    required this.title,
    required this.sprite,
    required this.pending,
    required this.open,
    this.category,
    this.detail,
  });

  final String title, sprite;
  final String? category, detail;
  final int pending;
  final VoidCallback open;
}

class PendingNoticeBadge extends StatelessWidget {
  const PendingNoticeBadge(this.count, {super.key});

  final int count;

  @override
  Widget build(BuildContext context) => Badge.count(
    count: count,
    backgroundColor: const Color(0xffaa4738),
    textColor: const Color(0xfffff1df),
    textStyle: const TextStyle(fontFamily: 'BigBlue', fontSize: 10),
  );
}

class TownNoticeboard extends StatelessWidget {
  const TownNoticeboard(this.town, this.notices, {super.key});

  final String town;
  final List<TownNotice> notices;
  int get pending => notices.fold(0, (count, notice) => count + notice.pending);

  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
    constraints: const BoxConstraints(maxWidth: 760, maxHeight: 620),
    backgroundColor: const Color(0xff493021),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(6)),
      side: BorderSide(color: Color(0xff936a44), width: 2),
    ),
    child: Padding(
      padding: const EdgeInsets.all(10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 2, 2, 9),
            child: Row(
              children: [
                const _NoticeSprite('gate-sign', 32, color: Color(0xffe4bc77)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: const Text(
                          'Town noticeboard',
                          style: TextStyle(
                            fontSize: 19,
                            color: Color(0xfff3dfad),
                          ),
                        ),
                      ),
                      Text(
                        '$town · $pending pending',
                        style: const TextStyle(color: Color(0xffdcc4a0)),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Close noticeboard',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: Color(0xfff3dfad)),
                ),
              ],
            ),
          ),
          Flexible(
            child: ClipRect(
              child: CustomPaint(
                painter: const _BoardPlanks(),
                child: LayoutBuilder(
                  builder: (context, bounds) => GridView.builder(
                    primary: false,
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
                    addAutomaticKeepAlives: false,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: bounds.maxWidth >= 690
                          ? 3
                          : bounds.maxWidth >= 470
                          ? 2
                          : 1,
                      mainAxisExtent:
                          MediaQuery.textScalerOf(context).scale(112) + 46,
                      crossAxisSpacing: 13,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: notices.length,
                    itemBuilder: (context, index) =>
                        _PinnedFlyer(notices[index]),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _PinnedFlyer extends StatelessWidget {
  const _PinnedFlyer(this.notice);

  final TownNotice notice;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.topCenter,
    children: [
      Positioned.fill(
        top: 5,
        child: Material(
          color: notice.pending > 0
              ? const Color(0xffeedbb0)
              : const Color(0xffdcd0af),
          elevation: 3,
          borderRadius: const BorderRadius.all(Radius.circular(2)),
          child: InkWell(
            onTap: () => Navigator.pop(context, notice),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 11, 12, 9),
              child: DefaultTextStyle(
                style: DefaultTextStyle.of(context).style
                    .copyWith(color: const Color(0xff38291f)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _NoticeSprite(
                          notice.sprite,
                          26,
                          color: const Color(0xff75452c),
                        ),
                        if (notice.category case final category?) ...[
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              category,
                              style: const TextStyle(fontSize: 10),
                            ),
                          ),
                        ],
                        if (notice.pending > 1) ...[
                          const Spacer(),
                          PendingNoticeBadge(notice.pending),
                        ],
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(
                      notice.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (notice.detail case final detail?) ...[
                      const SizedBox(height: 5),
                      Flexible(
                        child: Text(
                          detail,
                          maxLines: 5,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xff674936),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: notice.pending > 0
                ? const Color(0xffd9a355)
                : const Color(0xff928466),
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xff755134), width: 2),
            boxShadow: const [
              BoxShadow(color: Color(0x66342015), offset: Offset(1, 2)),
            ],
          ),
          child: const SizedBox.square(dimension: 11),
        ),
      ),
    ],
  );
}

class _NoticeSprite extends StatelessWidget {
  const _NoticeSprite(this.sprite, this.size, {required this.color});

  final String sprite;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/images/$sprite.png',
    width: size,
    height: size,
    fit: BoxFit.contain,
    filterQuality: FilterQuality.none,
    color: color,
    excludeFromSemantics: true,
  );
}

class _BoardPlanks extends CustomPainter {
  const _BoardPlanks();

  static const _wood = [
    Color(0xff76502f),
    Color(0xff805837),
    Color(0xff70492e),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final brush = Paint()..isAntiAlias = false;
    for (var row = 0; row * 48 < size.height; row++) {
      final y = row * 48.0;
      canvas.drawRect(
        Rect.fromLTWH(0, y, size.width, 48),
        brush..color = _wood[row % _wood.length],
      );
      canvas.drawRect(
        Rect.fromLTWH(0, y, size.width, 2),
        brush..color = const Color(0xff4a3121),
      );
      canvas.drawRect(
        Rect.fromLTWH(0, y + 2, size.width, 2),
        brush..color = const Color(0x449e7447),
      );
      for (var x = -row % 71; x < size.width; x += 86) {
        canvas.drawRect(
          Rect.fromLTWH(
            x.toDouble(),
            y + 15 + (x + row) % 23,
            24 + (x + row) % 26,
            1,
          ),
          brush..color = const Color(0x38503423),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BoardPlanks oldDelegate) => false;
}

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'menu.dart';
import 'sprites.dart';
import 'town_name.dart';

class NewTown extends StatefulWidget {
  const NewTown({
    super.key,
    required this.savedName,
    required this.create,
    required this.reopen,
  });

  final String? Function(int) savedName;
  final ValueChanged<String> create;
  final ValueChanged<int> reopen;

  @override
  State<NewTown> createState() => _NewTownState();
}

class _NewTownState extends State<NewTown> with SingleTickerProviderStateMixin {
  // the title, village and prompt fade in and rise, one after another.
  late final _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  final _name = TextEditingController();
  final _focus = FocusNode();
  final _random = Random();
  late final _village = _random.nextInt(1 << 31);
  String? _existing;
  SpriteAtlas? _atlas;

  @override
  void initState() {
    super.initState();
    _entrance.forward();
    SpriteAtlas.load().then((atlas) {
      if (!mounted) {
        atlas.image.dispose();
        return;
      }
      setState(() => _atlas = atlas);
    });
  }

  @override
  void dispose() {
    _entrance.dispose();
    _name.dispose();
    _focus.dispose();
    _atlas?.image.dispose();
    super.dispose();
  }

  void _submit() {
    final name = tidyName(_name.text);
    if (name.isEmpty) return;
    final saved = widget.savedName(townSeed(name));
    if (saved == null) {
      widget.create(name);
    } else {
      setState(() => _existing = saved);
    }
  }

  void _suggest() {
    String suggestion;
    do {
      suggestion = randomTownName(_random);
    } while (suggestion == _name.text);
    setState(() => _name.text = suggestion);
  }

  @override
  Widget build(BuildContext context) {
    const subtitle = TextStyle(color: Color(0xffd8e6c8));
    const outline = OutlineInputBorder(
      borderRadius: BorderRadius.zero,
      borderSide: BorderSide(color: leaf, width: 2),
    );
    if (MediaQuery.disableAnimationsOf(context)) _entrance.value = 1;
    // step [i] of the entrance: fades in while rising 6 pixels.
    Widget rise(int i, Widget child) {
      final start = i * .12;
      final t = CurvedAnimation(
        parent: _entrance,
        curve: Interval(start, min(1, start + .45), curve: Curves.easeOut),
      );
      return FadeTransition(
        opacity: t,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, .1),
            end: Offset.zero,
          ).animate(t),
          child: child,
        ),
      );
    }

    Widget primary(String label, VoidCallback? action) => FilledButton(
      onPressed: action,
      style: FilledButton.styleFrom(
        minimumSize: const Size(double.infinity, 48),
        shape: const RoundedRectangleBorder(),
        backgroundColor: leaf,
        foregroundColor: pine,
        disabledBackgroundColor: const Color(0xff36584a),
        disabledForegroundColor: const Color(0xffc0d1b5),
      ),
      child: Text(label),
    );
    final existing = _existing;
    return Scaffold(
      backgroundColor: pine,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, size) {
            final compact = size.maxHeight < 400;
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: SizedBox(
                  width: 384,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!compact) ...[
                        rise(
                          0,
                          const Text(
                            'ROAG',
                            style: TextStyle(
                              fontSize: 45,
                              height: 1.2,
                              letterSpacing: 8,
                              color: cream,
                            ),
                          ),
                        ),
                        rise(
                          1,
                          AspectRatio(
                            aspectRatio: 128 / 42,
                            child: CustomPaint(
                              painter: _Village(_atlas, _village),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                      ],
                      if (existing == null) ...[
                        rise(
                          2,
                          const Text(
                            'Name your town',
                            style: TextStyle(
                              fontSize: 27,
                              height: 1.3,
                              color: cream,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        rise(
                          3,
                          const Text(
                            'The name shapes the landscape.',
                            style: subtitle,
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(height: 18),
                        rise(
                          4,
                          TextField(
                            controller: _name,
                            focusNode: _focus,
                            autofocus: size.maxWidth > 600,
                            maxLength: 24,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: cream),
                            cursorColor: leaf,
                            textCapitalization: TextCapitalization.words,
                            decoration: InputDecoration(
                              hintText: 'Town name',
                              counterText: '',
                              enabledBorder: outline,
                              focusedBorder: const OutlineInputBorder(
                                borderRadius: BorderRadius.zero,
                                borderSide: BorderSide(color: cream, width: 2),
                              ),
                              filled: true,
                              fillColor: const Color(0xff162f2b),
                              // balances the button so the name stays centred.
                              prefixIcon: const SizedBox(width: 48),
                              suffixIcon: NameButton(
                                send: _name.text.trim().isNotEmpty,
                                roll: _suggest,
                                submit: _submit,
                              ),
                            ),
                            onChanged: (_) => setState(() {}),
                            onSubmitted: (_) => _submit(),
                          ),
                        ),
                      ] else ...[
                        Text(
                          existing,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 27,
                            height: 1.3,
                            color: cream,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          tidyName(existing).toLowerCase() ==
                                  tidyName(_name.text).toLowerCase()
                              ? 'This town is already saved here.'
                              : 'This landscape already belongs to a saved town.',
                          textAlign: TextAlign.center,
                          style: subtitle,
                        ),
                        const SizedBox(height: 18),
                        primary(
                          'Reopen Town',
                          () => widget.reopen(townSeed(_name.text)),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() => _existing = null);
                            _name.selection = TextSelection(
                              baseOffset: 0,
                              extentOffset: _name.text.length,
                            );
                            _focus.requestFocus();
                          },
                          child: const Text(
                            'Choose another name',
                            style: subtitle,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// beside the town name: a die that tumbles and rolls a random name while
/// the field is empty, and an arrow that creates the town once it isn't.
class NameButton extends StatefulWidget {
  const NameButton({
    super.key,
    required this.send,
    required this.roll,
    required this.submit,
  });
  final bool send;
  final VoidCallback roll, submit;

  @override
  State<NameButton> createState() => _NameButtonState();
}

class _NameButtonState extends State<NameButton>
    with SingleTickerProviderStateMixin {
  late final _tumble = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );
  var _face = 4, _hover = false;

  @override
  void dispose() {
    _tumble.dispose();
    super.dispose();
  }

  Future<void> _roll() async {
    if (_tumble.isAnimating) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      widget.roll();
      return;
    }
    await _tumble.forward(from: 0);
    if (!mounted) return;
    _face = Random().nextInt(6) + 1;
    widget.roll();
  }

  @override
  Widget build(BuildContext context) {
    final send = widget.send && !_tumble.isAnimating;
    return Semantics(
      button: true,
      label: send ? 'Create town' : 'Random name',
      excludeSemantics: true,
      child: InkWell(
        onTap: send ? widget.submit : _roll,
        onHover: (h) => setState(() => _hover = h),
        customBorder: const RoundedRectangleBorder(),
        child: SizedBox(
          width: 48,
          height: 48,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 120),
            child: AnimatedBuilder(
              key: ValueKey(send),
              animation: _tumble,
              builder: (context, _) {
                // a quick pixel flip through faces, no smooth rotation.
                final t = _tumble.value;
                final face = _tumble.isAnimating
                    ? (_face + (t * 6).floor()) % 6 + 1
                    : _face;
                final lift = _tumble.isAnimating
                    ? -(sin(t * pi) * 3).roundToDouble()
                    : 0.0;
                return CustomPaint(
                  painter: _Glyph(
                    send: send,
                    face: face,
                    tilt: _tumble.isAnimating && (t * 6).floor().isOdd,
                    lift: lift,
                    color: _hover ? cream : const Color(0xffd8e6c8),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

// a 12-pixel die or arrow, drawn at the UI's 2x pixel scale.
class _Glyph extends CustomPainter {
  _Glyph({
    required this.send,
    required this.face,
    required this.tilt,
    required this.lift,
    required this.color,
  });
  final bool send, tilt;
  final int face;
  final double lift;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2 - 12, size.height / 2 - 12 + lift);
    canvas.scale(2);
    final ink = Paint()
      ..isAntiAlias = false
      ..color = color;
    void px(num x, num y, [num w = 1, num h = 1]) => canvas.drawRect(
      Rect.fromLTWH(x.toDouble(), y.toDouble(), w.toDouble(), h.toDouble()),
      ink,
    );
    if (send) {
      // an arrow pointing right.
      px(2, 5, 6, 2);
      for (var i = 0; i < 4; i++) {
        px(6 + i, 2 + i, 1, 8 - 2 * i);
      }
      return;
    }
    if (tilt) {
      // mid-tumble: a die turned on its corner.
      for (var i = 0; i < 6; i++) {
        px(5 - i, 1 + i, 2 + 2 * i, 1);
        px(5 - i, 10 - i, 2 + 2 * i, 1);
      }
      ink.color = pine;
      px(5, 5, 2, 2);
      return;
    }
    px(2, 1, 8, 1);
    px(2, 10, 8, 1);
    px(1, 2, 1, 8);
    px(10, 2, 1, 8);
    px(2, 2, 8, 8);
    ink.color = pine;
    const spots = {
      1: [(5, 5)],
      2: [(3, 3), (7, 7)],
      3: [(3, 3), (5, 5), (7, 7)],
      4: [(3, 3), (7, 3), (3, 7), (7, 7)],
      5: [(3, 3), (7, 3), (5, 5), (3, 7), (7, 7)],
      6: [(3, 3), (7, 3), (3, 5), (7, 5), (3, 7), (7, 7)],
    };
    for (final (x, y) in spots[face]!) {
      px(x, y, 2, 2);
    }
  }

  @override
  bool shouldRepaint(_Glyph old) =>
      send != old.send ||
      face != old.face ||
      tilt != old.tilt ||
      lift != old.lift ||
      color != old.color;
}

class _Village extends CustomPainter {
  _Village(this.atlas, this.seed);
  final SpriteAtlas? atlas;
  final int seed; // a new village each time the screen opens

  @override
  void paint(Canvas canvas, Size size) {
    final sheet = atlas;
    if (sheet == null) return;
    final r = Random(seed);
    double between(num a, num b) =>
        (a + r.nextDouble() * (b - a)).roundToDouble();
    T pick<T>(List<T> items) => items[r.nextInt(items.length)];
    canvas.scale(size.width / 128);
    final ink = Paint()..isAntiAlias = false;
    void box(double x, double y, double w, double h, int color) =>
        canvas.drawRect(Rect.fromLTWH(x, y, w, h), ink..color = Color(color));
    void tile(String sprite, double x, double y, int color) => sheet.draw(
      canvas,
      sprite,
      Rect.fromLTWH(x, y, 12, 12),
      paint: Paint()
        ..filterQuality = FilterQuality.none
        ..colorFilter = ColorFilter.mode(Color(color), BlendMode.srcIn),
    );

    // dusk over the water, in the same 12-pixel scale as the loading village.
    const sun = 0xffffcf7d, grass = 0xff96bf79, water = 0xff4d8988;
    final sx = between(16, 104), sy = between(-2, 3);
    box(sx + 2, 5 + sy, 7, 13, sun);
    box(sx, 6 + sy, 11, 11, sun);
    box(sx - 1, 8 + sy, 13, 7, sun);
    box(sx - 4, 14, 20, 1, pine.toARGB32());
    box(sx - 2, 16, 16, 2, pine.toARGB32());
    for (var k = 0; k < 2 + r.nextInt(3); k++) {
      final x = between(4, 112), y = between(5, 15);
      box(x, y, 12, 1, 0xff689382);
      box(x + 3, y - 1, 6, 1, 0xff689382);
    }
    final a1 = 2 + r.nextDouble() * 2, a2 = 1 + r.nextDouble() * 2;
    final f1 = .07 + r.nextDouble() * .08, f2 = .15 + r.nextDouble() * .1;
    final p1 = r.nextDouble() * 2 * pi, p2 = r.nextDouble() * 2 * pi;
    for (var x = 4; x < 124; x += 2) {
      final y = (21 + sin(x * f1 + p1) * a1 + sin(x * f2 + p2) * a2)
          .roundToDouble()
          .clamp(15.0, 26.0);
      box(x.toDouble(), y, 2, 28 - y, 0xff386653);
    }
    box(4, 28, 120, 4, water);
    box(10, 32, 108, 3, water);
    box(20, 35, 87, 2, water);
    box(35, 37, 54, 1, water);
    for (var k = 0; k < 6; k++) {
      final x = between(8, 112);
      box(x, 29 + x % 3, 6, 1, 0xff8dc1ab);
      box(x + 2, 33, 3, 1, 0xff8dc1ab);
    }
    final glint = sx.clamp(14.0, 106.0);
    box(glint, 29, 10, 1, sun);
    box(glint + 3, 31, 5, 1, sun);
    box(glint + 1, 34, 4, 1, sun);

    // two grassy shores with a bay between them.
    final left = between(42, 78),
        right = min(between(left + 18, left + 36), 112.0);
    box(1, 26, left - 1, 2, grass);
    box(7, 28, left - 13, 2, 0xff46754e);
    box(right, 26, 127 - right, 2, grass);
    box(right + 5, 28, 121 - right - 5, 2, 0xff46754e);
    // 12-pixel plots along each shore; houses cluster on the wider one.
    final plots = <double>[
      for (var x = 2.0; x + 12 <= left; x += 12) x,
      for (var x = right + 1; x + 12 <= 126; x += 12) x,
    ];
    final westWide = left - 1 > 127 - right;
    final homes = plots.where((x) => westWide ? x < left : x >= right).toList();
    final count = min(homes.length, 2 + r.nextInt(3));
    final first = homes.isEmpty ? 0 : r.nextInt(homes.length - count + 1);
    final built = homes.skip(first).take(count).toSet();
    const roofs = [0xfff2a66e, sun, 0xfff4eedc, 0xffe39a8a, 0xffc9dbe6];
    var hall = r.nextDouble() < .6;
    for (final x in built) {
      final sprite = hall && r.nextBool()
          ? 'council-house'
          : 'cottage${r.nextInt(7)}';
      if (sprite == 'council-house') hall = false;
      tile(sprite, x, 14, pick(roofs));
    }
    for (final x in plots) {
      if (built.contains(x) || r.nextDouble() < .35) continue;
      final oak = r.nextDouble() < .35;
      tile(
        oak ? 'oak' : 'spruce',
        x + between(-2, 2),
        oak ? 15 : 14,
        oak ? grass : 0xff70a673,
      );
    }
    if (r.nextDouble() < .8) {
      final bay = right - left > 14;
      final x = bay ? between(left, right - 12) : between(10, 106);
      tile(
        r.nextDouble() < .7 ? 'fishing-skiff' : 'village-sailboat',
        x,
        bay ? 22 : 24,
        0xfff4eedc,
      );
    }
  }

  @override
  bool shouldRepaint(_Village oldDelegate) =>
      atlas != oldDelegate.atlas || seed != oldDelegate.seed;
}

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
    this.back,
  });

  final String? Function(int) savedName;
  final ValueChanged<String> create;
  final ValueChanged<int> reopen;
  final VoidCallback? back;

  @override
  State<NewTown> createState() => _NewTownState();
}

class _NewTownState extends State<NewTown> {
  final _name = TextEditingController();
  final _focus = FocusNode();
  final _random = Random();
  String? _existing;
  SpriteAtlas? _atlas;

  @override
  void initState() {
    super.initState();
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
                        const Text(
                          'ROAG',
                          style: TextStyle(
                            fontSize: 45,
                            height: 1.2,
                            letterSpacing: 8,
                            color: cream,
                          ),
                        ),
                        AspectRatio(
                          aspectRatio: 128 / 42,
                          child: CustomPaint(painter: _Village(_atlas)),
                        ),
                        const SizedBox(height: 18),
                      ],
                      if (existing == null) ...[
                        const Text(
                          'Name your town',
                          style: TextStyle(
                            fontSize: 27,
                            height: 1.3,
                            color: cream,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'The name shapes the landscape.',
                          style: subtitle,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 18),
                        TextField(
                          controller: _name,
                          focusNode: _focus,
                          autofocus: size.maxWidth > 600,
                          maxLength: 24,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: cream),
                          cursorColor: leaf,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            hintText: 'Town name',
                            counterText: '',
                            enabledBorder: outline,
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.zero,
                              borderSide: BorderSide(color: cream, width: 2),
                            ),
                            filled: true,
                            fillColor: Color(0xff162f2b),
                          ),
                          onChanged: (_) => setState(() {}),
                          onSubmitted: (_) => _submit(),
                        ),
                        TextButton(
                          onPressed: _suggest,
                          child: const Text('Random name', style: subtitle),
                        ),
                        primary(
                          'Create Town',
                          _name.text.trim().isEmpty ? null : _submit,
                        ),
                        if (widget.back != null)
                          TextButton(
                            onPressed: widget.back,
                            child: const Text('Back', style: subtitle),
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

class _Village extends CustomPainter {
  _Village(this.atlas);
  final SpriteAtlas? atlas;

  @override
  void paint(Canvas canvas, Size size) {
    final sheet = atlas;
    if (sheet == null) return;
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
    box(82, 5, 7, 13, sun);
    box(80, 6, 11, 11, sun);
    box(79, 8, 13, 7, sun);
    box(76, 14, 20, 1, pine.toARGB32());
    box(78, 16, 16, 2, pine.toARGB32());
    for (final (x, y) in const [(18.0, 12.0), (52.0, 7.0), (103.0, 15.0)]) {
      box(x, y, 12, 1, 0xff689382);
      box(x + 3, y - 1, 6, 1, 0xff689382);
    }
    for (var x = 4; x < 124; x += 2) {
      final y = (21 + sin(x * .11) * 3 + sin(x * .18) * 2).roundToDouble();
      box(x.toDouble(), y, 2, 28 - y, 0xff386653);
    }
    box(4, 28, 120, 4, water);
    box(10, 32, 108, 3, water);
    box(20, 35, 87, 2, water);
    box(35, 37, 54, 1, water);
    for (final x in [10.0, 27.0, 48.0, 68.0, 99.0, 111.0]) {
      box(x, 29 + x % 3, 6, 1, 0xff8dc1ab);
      box(x + 2, 33, 3, 1, 0xff8dc1ab);
    }
    box(80, 29, 10, 1, sun);
    box(83, 31, 5, 1, sun);
    box(81, 34, 4, 1, sun);
    box(1, 26, 69, 2, grass);
    box(7, 28, 57, 2, 0xff46754e);
    box(93, 26, 34, 2, grass);
    box(98, 28, 26, 2, 0xff46754e);
    for (final x in [5.0, 14.0, 55.0, 99.0, 111.0]) {
      tile('spruce', x, 14, 0xff70a673);
    }
    tile('oak', 11, 15, grass);
    tile('oak', 103, 15, grass);
    tile('cottage1', 23, 14, 0xfff2a66e);
    tile('council-house', 35, 14, sun);
    tile('cottage3', 47, 14, 0xfff4eedc);
    tile('fishing-skiff', 65, 22, 0xfff4eedc);
  }

  @override
  bool shouldRepaint(_Village oldDelegate) => atlas != oldDelegate.atlas;
}

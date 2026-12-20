import 'package:material_ui/material_ui.dart';

import 'game.dart';
import 'pixel_icons.dart';
import 'seasons.dart';

const cream = Color(0xfff4eedc),
    pine = Color(0xff223e37),
    leaf = Color(0xffa2c57a);
// two screen pixels per pixel of Pixeloid's nine-pixel grid.
const _text = TextStyle(
  fontSize: 18,
  height: 24 / 18,
  letterSpacing: 0,
  fontWeight: FontWeight.normal,
);
final gameTheme = ThemeData(
  brightness: Brightness.dark,
  fontFamily: 'PixeloidSans',
  colorSchemeSeed: leaf,
  textTheme: const TextTheme(
    bodyMedium: _text,
    bodyLarge: _text,
    labelLarge: _text,
  ),
);

const frame = BoxDecoration(
  color: pine,
  border: Border.fromBorderSide(BorderSide(color: leaf, width: 2)),
  boxShadow: [BoxShadow(color: Color(0x66000000), offset: Offset(2, 3))],
);

class TownMenu extends StatefulWidget {
  const TownMenu({
    super.key,
    required this.game,
    required this.recent,
    this.names = const {},
    required this.open,
    required this.changed,
    required this.close,
    required this.screenshot,
  });
  final RoagGame game;
  final List<int> recent;
  final Map<int, String> names;
  final void Function(int?) open;
  final VoidCallback changed, close, screenshot;
  @override
  State<TownMenu> createState() => _TownMenuState();
}

class _TownMenuState extends State<TownMenu> {
  bool help = false, worlds = false;
  String seed = '';
  void change(VoidCallback action) {
    setState(action);
    widget.changed();
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game, sound = game.sound;
    final still = MediaQuery.disableAnimationsOf(context);
    Duration motion(int ms) => Duration(milliseconds: still ? 0 : ms);
    Widget button(String label, VoidCallback action, {bool selected = false}) =>
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: selected ? pine : cream,
            backgroundColor: selected ? leaf : null,
            minimumSize: const Size(42, 40),
            padding: const EdgeInsets.symmetric(horizontal: 5),
            shape: const RoundedRectangleBorder(),
          ),
          onPressed: action,
          child: Text(label),
        );
    Widget volume(String label, double value, ValueChanged<double> update) =>
        Row(
          children: [
            SizedBox(width: 64, child: Text(label)),
            Expanded(
              child: Slider(
                value: value,
                activeColor: leaf,
                semanticFormatterCallback: (v) =>
                    '$label ${(v * 100).round()}%',
                onChanged: (v) => change(() => update(v)),
              ),
            ),
            Text('${(value * 100).round()}%'),
          ],
        );
    final target = int.tryParse(seed);
    return Container(
      width: 310,
      decoration: frame,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (worlds || help)
                  GlyphButton(
                    Glyph.back,
                    'Back',
                    () => setState(() {
                      worlds = help = false;
                      seed = '';
                    }),
                  ),
                Expanded(
                  child: Text(
                    game.townName == null
                        ? 'World ${game.seed}'
                        : '${game.townName} (${game.seed})',
                    style: const TextStyle(color: leaf),
                  ),
                ),
                GlyphButton(Glyph.close, 'Close', widget.close),
              ],
            ),
            // sections cross-fade while the panel resizes to fit.
            AnimatedSize(
              duration: motion(150),
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              child: AnimatedSwitcher(
                duration: motion(150),
                layoutBuilder: (current, previous) => Stack(
                  alignment: Alignment.topLeft,
                  children: [...previous, ?current],
                ),
                child: Column(
                  key: ValueKey((worlds, help)),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (worlds) ...[
                      GlyphButton(
                        Glyph.plus,
                        'New town',
                        () => widget.open(null),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                hintText: 'Enter seed',
                              ),
                              onChanged: (v) => setState(() => seed = v.trim()),
                              onSubmitted: (_) {
                                if (target != null) widget.open(target);
                              },
                            ),
                          ),
                          GlyphButton(
                            Glyph.go,
                            'Open',
                            target == null ? null : () => widget.open(target),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Text('Recent towns', style: TextStyle(color: leaf)),
                      for (final id in widget.recent)
                        button(
                          '${widget.names[id] ?? id}${id == game.seed ? ' · here' : ''}',
                          () => id == game.seed
                              ? widget.close()
                              : widget.open(id),
                        ),
                    ] else if (help) ...[
                      const Text(
                        'Left click to build. Click a roof to add a floor. Right click to remove. Drag to paint or erase.\n\n'
                        'On touch, choose Build or Remove, then tap or drag. Undo and Redo step back and forth one stroke. Pan or pinch with two fingers.\n\n'
                        'Pan with WASD, arrows, middle drag or Space + drag. Zoom with the wheel or pinch.',
                        style: TextStyle(height: 1.5),
                      ),
                      const SizedBox(height: 20),
                      for (final (key, action) in const [
                        ('Ctrl Z', 'Undo a stroke (Cmd on a Mac)'),
                        ('Ctrl Y', 'Redo (or Ctrl Shift Z)'),
                        ('Space', 'Pause / resume'),
                        ('-  +', 'Change speed'),
                        ('M', 'Mute / unmute'),
                        ('P', 'Save PNG (2×)'),
                        ('Esc', 'Close menu'),
                      ])
                        Row(
                          children: [
                            SizedBox(width: 80, child: Text(key)),
                            Expanded(child: Text(action)),
                          ],
                        ),
                    ] else ...[
                      button(
                        'New town / recent towns',
                        () => setState(() => worlds = true),
                      ),
                      GlyphButton(
                        Glyph.camera,
                        'Save PNG, 2×',
                        widget.screenshot,
                      ),
                      const Divider(color: leaf),
                      Text(
                        game.landscape.label,
                        style: const TextStyle(color: leaf),
                      ),
                      Text(Seasons(game.day).label),
                      Wrap(
                        children: [
                          GlyphButton(
                            Glyph.pause,
                            game.timePaused ? 'Resume' : 'Pause',
                            () => change(game.togglePause),
                            selected: game.timePaused,
                          ),
                          for (var i = 0; i < 4; i++)
                            GlyphButton(
                              const [
                                Glyph.half,
                                Glyph.normal,
                                Glyph.twice,
                                Glyph.fourTimes,
                              ][i],
                              const [
                                'Half speed',
                                'Normal speed',
                                'Double speed',
                                'Four times speed',
                              ][i],
                              () => change(
                                () => game.changeSpeed(i - game.speedIndex),
                              ),
                              selected:
                                  !game.timePaused && game.speedIndex == i,
                            ),
                        ],
                      ),
                      const Divider(color: leaf),
                      volume(
                        'Music',
                        sound.musicVolume,
                        (v) => sound.musicVolume = v,
                      ),
                      volume(
                        'Sound',
                        sound.soundVolume,
                        (v) => sound.soundVolume = v,
                      ),
                      Wrap(
                        children: [
                          GlyphButton(
                            sound.muted ? Glyph.mute : Glyph.sound,
                            sound.muted ? 'Unmute' : 'Mute',
                            () => change(game.toggleMute),
                            selected: sound.muted,
                          ),
                          GlyphButton(
                            Glyph.keys,
                            'Controls',
                            () => setState(() => help = true),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

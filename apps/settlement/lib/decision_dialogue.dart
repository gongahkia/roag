import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart' hide Text;
import 'package:material_ui/material_ui.dart' as ui show Text;

import 'coin_text.dart' show Text;

typedef DecisionLine = ({String name, String sprite, String words});

class DecisionVoice extends InheritedWidget {
  const DecisionVoice({required this.play, required super.child, super.key});

  final ValueChanged<int> play;

  @override
  bool updateShouldNotify(DecisionVoice oldWidget) => play != oldWidget.play;
}

class DecisionDialogue extends StatefulWidget {
  const DecisionDialogue(this.lines, {super.key});

  final List<DecisionLine> lines;

  @override
  State<DecisionDialogue> createState() => _DecisionDialogueState();
}

class _DecisionDialogueState extends State<DecisionDialogue> {
  static const _beat = Duration(milliseconds: 28);
  Timer? _timer;
  var _line = 0, _shown = 0, _spoken = 0;
  var _reducedMotion = false;
  final _ends = <int>[];
  final _letters = <String>[];

  DecisionLine get line => widget.lines[_line];
  bool get complete => _shown == _ends.length;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    if (_letters.isEmpty) preparePortraits();
    if (_letters.isEmpty || reduced != _reducedMotion) {
      _reducedMotion = reduced;
      start(_line);
    }
  }

  @override
  void didUpdateWidget(DecisionDialogue oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.lines.any((line) => !oldWidget.lines.contains(line))) {
      preparePortraits();
    }
    if (_line >= widget.lines.length || oldWidget.lines[_line] != line) {
      start(0);
    }
  }

  void preparePortraits() {
    for (final sprite in widget.lines.map((line) => line.sprite).toSet()) {
      unawaited(precacheImage(portrait(sprite), context));
    }
  }

  AssetImage portrait(String sprite) => AssetImage('assets/images/$sprite.png');

  void start(int index) {
    _timer?.cancel();
    _line = index;
    _ends.clear();
    _letters
      ..clear()
      ..addAll(line.words.characters);
    var offset = 0;
    for (final letter in _letters) {
      offset += letter.length;
      _ends.add(offset);
    }
    _shown = _reducedMotion ? _ends.length : 0;
    _spoken = 0;
    if (complete) return;
    _timer = Timer.periodic(_beat, (timer) {
      if (ModalRoute.isCurrentOf(context) == false) return;
      final glyph = _letters[_shown];
      if (glyph.trim().isNotEmpty && !'.,!?‘’“”:;—'.contains(glyph)) {
        if (_spoken++ % 4 == 0) {
          final voice = context
              .getInheritedWidgetOfExactType<DecisionVoice>()
              ?.play;
          final family =
              line.sprite.codeUnits.fold<int>(0, (sum, code) => sum + code) % 3;
          voice?.call(family * 4 + glyph.runes.first % 4);
        }
      }
      setState(() => _shown++);
      if (complete) timer.cancel();
    });
  }

  void advance() {
    if (!complete) {
      _timer?.cancel();
      setState(() => _shown = _ends.length);
    } else {
      setState(() => start((_line + 1) % widget.lines.length));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).shortestSide < 600;
    final offset = _shown == 0 ? 0 : _ends[_shown - 1];
    final motion = complete ? 0.0 : math.sin(_shown * .43);
    return RepaintBoundary(
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: Color(0xc4121f19),
          border: Border.symmetric(
            horizontal: BorderSide(color: Color(0xff7d7957)),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Transform.translate(
                offset: Offset(motion * 2, -motion.abs() * 3),
                child: Transform.rotate(
                  angle: motion * .035,
                  child: Image(
                    image: portrait(line.sprite),
                    height: compact ? 60 : 96,
                    width: compact ? 60 : 84,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.none,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      line.name,
                      style: const TextStyle(
                        color: Color(0xfff3cf84),
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Semantics(
                      label: line.words,
                      excludeSemantics: true,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 94),
                        child: SingleChildScrollView(
                          key: ValueKey(line),
                          primary: false,
                          child: ui.Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(text: line.words.substring(0, offset)),
                                TextSpan(
                                  text: line.words.substring(offset),
                                  style: const TextStyle(
                                    color: Colors.transparent,
                                  ),
                                ),
                              ],
                            ),
                            style: const TextStyle(
                              color: Color(0xfff1ead4),
                              fontSize: 12,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (!complete || widget.lines.length > 1)
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (widget.lines.length > 1)
                            IconButton(
                              tooltip: 'Previous speaker',
                              icon: const Icon(Icons.chevron_left, size: 18),
                              onPressed: () => setState(
                                () => start((_line - 1) % widget.lines.length),
                              ),
                            ),
                          TextButton(
                            onPressed: advance,
                            child: Text(
                              !complete ? 'Show full line' : 'Next speaker',
                            ),
                          ),
                          if (widget.lines.length > 1)
                            Text(
                              '${_line + 1} / ${widget.lines.length}',
                              style: const TextStyle(color: Color(0xffcbd0b9)),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

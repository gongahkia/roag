import 'package:material_ui/material_ui.dart' as ui;

final _currency = RegExp(r'\s+coins?\b(?=\s|[.,;:/)]|$)', caseSensitive: false);

ui.InlineSpan coinSpan(String text, {double size = 13}) {
  final spans = <ui.InlineSpan>[];
  var start = 0;
  for (final match in _currency.allMatches(text)) {
    spans.add(ui.TextSpan(text: text.substring(start, match.start)));
    spans.add(
      ui.WidgetSpan(
        alignment: ui.PlaceholderAlignment.middle,
        child: ui.Padding(
          padding: const ui.EdgeInsets.symmetric(horizontal: 3),
          child: ui.Image.asset(
            'assets/images/coin.png',
            width: size,
            height: size,
            filterQuality: ui.FilterQuality.none,
            semanticLabel: 'coins',
          ),
        ),
      ),
    );
    start = match.end;
  }
  return spans.isEmpty
      ? ui.TextSpan(text: text)
      : ui.TextSpan(
          children: [
            ...spans,
            ui.TextSpan(text: text.substring(start)),
          ],
        );
}

class Text extends ui.StatelessWidget {
  const Text(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.overflow,
    this.maxLines,
    this.semanticsLabel,
  });

  final String data;
  final ui.TextStyle? style;
  final ui.TextAlign? textAlign;
  final ui.TextOverflow? overflow;
  final int? maxLines;
  final String? semanticsLabel;

  @override
  ui.Widget build(ui.BuildContext context) {
    if (!_currency.hasMatch(data)) {
      return ui.Text(
        data,
        style: style,
        textAlign: textAlign,
        overflow: overflow,
        maxLines: maxLines,
        semanticsLabel: semanticsLabel,
      );
    }
    return ui.Text.rich(
      coinSpan(
        data,
        size:
            style?.fontSize ??
            ui.DefaultTextStyle.of(context).style.fontSize ??
            13,
      ),
      style: style,
      textAlign: textAlign,
      overflow: overflow,
      maxLines: maxLines,
      semanticsLabel: semanticsLabel,
    );
  }
}

class Tooltip extends ui.StatelessWidget {
  const Tooltip({required this.message, required this.child, super.key});
  final String message;
  final ui.Widget child;

  @override
  ui.Widget build(ui.BuildContext context) => _currency.hasMatch(message)
      ? ui.Tooltip(richMessage: coinSpan(message), child: child)
      : ui.Tooltip(message: message, child: child);
}

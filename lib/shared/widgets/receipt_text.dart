import 'package:pdf/widgets.dart' as pw;

/// Keep logical text untouched. RTL controls page/run positioning, not the
/// character order inside Latin names, identifiers, decimals or dates.
class ReceiptTextRun {
  final String text;
  final pw.TextDirection direction;
  const ReceiptTextRun(this.text, this.direction);
}

class ReceiptText extends pw.StatelessWidget {
  final String text;
  final pw.TextStyle? style;
  final pw.TextAlign alignment;
  ReceiptText(this.text, {this.style, this.alignment = pw.TextAlign.start});

  static final _arabic = RegExp(
    r'[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF\uFB50-\uFDFF\uFE70-\uFEFF]',
  );
  static final _letterOrNumber = RegExp(r'[\p{L}\p{N}]', unicode: true);
  static final _digit = RegExp(r'\p{N}', unicode: true);
  static final _bidiControls = RegExp(
    r'[\u061C\u200E\u200F\u202A-\u202E\u2066-\u2069]',
  );

  static pw.TextDirection? _strongDirection(String character) {
    if (_digit.hasMatch(character)) {
      return pw.TextDirection.ltr;
    }
    if (_arabic.hasMatch(character) && _letterOrNumber.hasMatch(character)) {
      return pw.TextDirection.rtl;
    }
    if (_letterOrNumber.hasMatch(character)) {
      return pw.TextDirection.ltr;
    }
    return null;
  }

  static List<ReceiptTextRun> runsFor(String raw) {
    final text = raw.replaceAll(_bidiControls, '');
    final runs = <ReceiptTextRun>[];
    var buffer = StringBuffer();
    pw.TextDirection? direction;
    for (final rune in text.runes) {
      final character = String.fromCharCode(rune);
      final next = _strongDirection(character);
      if (next != null && direction != null && next != direction) {
        runs.add(ReceiptTextRun(buffer.toString(), direction));
        buffer = StringBuffer();
      }
      direction = next ?? direction;
      buffer.write(character);
    }
    if (buffer.isNotEmpty) {
      runs.add(
        ReceiptTextRun(buffer.toString(), direction ?? pw.TextDirection.ltr),
      );
    }
    return runs;
  }

  @override
  pw.Widget build(pw.Context context) {
    final runs = runsFor(text);
    if (runs.isEmpty) {
      return pw.SizedBox();
    }
    // A pure English/numeric field must never inherit the receipt's RTL.
    if (runs.length == 1) {
      return pw.Text(
        runs.single.text,
        textDirection: runs.single.direction,
        textAlign: alignment,
        style: style,
      );
    }
    final direction = runs.first.direction;
    final wrapAlignment = switch (alignment) {
      pw.TextAlign.center => pw.WrapAlignment.center,
      pw.TextAlign.right =>
        direction == pw.TextDirection.rtl
            ? pw.WrapAlignment.start
            : pw.WrapAlignment.end,
      pw.TextAlign.left =>
        direction == pw.TextDirection.ltr
            ? pw.WrapAlignment.start
            : pw.WrapAlignment.end,
      pw.TextAlign.end => pw.WrapAlignment.end,
      _ => pw.WrapAlignment.start,
    };
    return pw.Directionality(
      textDirection: direction,
      child: pw.Wrap(
        alignment: wrapAlignment,
        crossAxisAlignment: pw.WrapCrossAlignment.center,
        children: runs
            .map(
              (run) =>
                  pw.Text(run.text, textDirection: run.direction, style: style),
            )
            .toList(),
      ),
    );
  }
}

import 'package:fadl/core/madinah_text.dart';
import 'package:fadl/core/mushaf_kashida.dart';
import 'package:fadl/core/mushaf_layout.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MushafLayout layout;
  setUpAll(() async {
    layout = await MushafLayout.load();
    final font = rootBundle.load('assets/fonts/Al-Madinah.ttf');
    await (FontLoader('AlMadinah')..addFont(font)).load();
  });

  List<String> lengthened(MushafLine line, double width) => [
    for (final MapEntry(key: word, value: stroke) in MushafLineFit(
      line,
    ).elongationsFor(width).entries)
      madinahUnits(line.tokens[word].text!)[stroke.unit].text,
  ];

  test('a line that already fills the page keeps its letters at rest', () {
    final line = layout.lines(5).first;
    final fit = MushafLineFit(line);
    final full = fit.natural + fit.gaps * comfortableSpace;
    expect(fit.elongationsFor(full), isEmpty);
  });

  test('a short line lengthens the closing nuns first', () {
    // فوقها فأما الذين ءامنوا فيعلمون أنه الحق من
    final line = layout.lines(5)[5];
    final fit = MushafLineFit(line);
    final full = fit.natural + fit.gaps * comfortableSpace;
    expect(lengthened(line, full + 1), everyElement('ن'));
    expect(lengthened(line, full + 1), isNotEmpty);
  });

  test('no full line of the mushaf is pushed past the page', () {
    for (var page = 1; page <= 604; page++) {
      for (final line in layout.lines(page)) {
        if (line.tokens.isEmpty) continue;
        final fit = MushafLineFit(line);
        final full = fit.natural + fit.gaps * comfortableSpace;
        if (full < 17) continue;
        expect(fit.elongationsFor(17), isEmpty, reason: 'page $page');
      }
    }
  });
}

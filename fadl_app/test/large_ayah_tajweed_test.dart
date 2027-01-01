import 'dart:io';

import 'package:fadl/core/madinah_text.dart';
import 'package:fadl/core/mushaf_layout.dart';
import 'package:fadl/core/offline_tajweed.dart';
import 'package:fadl/core/quran_data.dart';
import 'package:fadl/core/tajweed_schemes.dart';
import 'package:fadl/widgets/large_ayah_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final markup = parseTajweedVerses(
    gzip.decode(File(tajweedAsset).readAsBytesSync()),
  );
  List<TajweedPiece> pieces(String key) => parseTajweedMarkup(markup[key]!);

  test('the tajweed text of every ayah is the text the mushaf page draws', () async {
    final layout = await MushafLayout.load();
    final words = <String, String>{};
    for (var page = 1; page <= 604; page++) {
      for (final line in layout.lines(page)) {
        for (final token in line.tokens) {
          if (!token.isEnd) {
            words[token.ayahKey] = (words[token.ayahKey] ?? '') + token.text!;
          }
        }
      }
    }
    final spaces = RegExp(r'\s+');
    expect(words, hasLength(6236));
    for (final MapEntry(:key, :value) in words.entries) {
      expect(
        pieces(key).map((p) => p.text).join().replaceAll(spaces, ''),
        value.replaceAll(spaces, ''),
        reason: key,
      );
    }
  });

  testWidgets('large text is coloured when tajweed is on', (tester) async {
    // Tall enough for the list to build every ayah of the page.
    tester.view.physicalSize = const Size(1200, 12000);
    addTearDown(tester.view.reset);
    late Map<String, dynamic> data;
    await tester.runAsync(() async {
      data = (await QuranData.load()).page(1);
      await KfgqpcText.load();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: LargeAyahView(
          data: data,
          fontSize: 36,
          textColor: Colors.black,
          pageColor: Colors.white,
          mutedColor: Colors.grey,
          highlightColor: Colors.yellow,
          selectedKey: null,
          onAyahTap: (_, _) {},
          onEmptyTap: () {},
          tajweed: pieces,
          scheme: TajweedScheme.simple,
        ),
      ),
    );
    // The text future was completed in the real zone; let it deliver there.
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();

    final colors = <Color>{};
    var drawn = '';
    for (final text in tester.widgetList<RichText>(find.byType(RichText))) {
      text.text.visitChildren((span) {
        if (span is TextSpan && span.text != null) {
          drawn += span.text!;
          if (span.style?.color != null) colors.add(span.style!.color!);
        }
        return true;
      });
    }
    final rule = pieces('1:1').firstWhere((p) => p.rule != null).rule;
    expect(colors, contains(TajweedScheme.simple.colorFor(rule, dark: false)));
    // Every letter of the last ayah is there, encoded for the mushaf font.
    expect(
      drawn,
      contains(madinahText(pieces('1:7').map((p) => p.text).join())),
    );
  });
}

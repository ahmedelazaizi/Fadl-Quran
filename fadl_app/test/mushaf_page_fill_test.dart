import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:fadl/core/app_state.dart';
import 'package:fadl/core/mushaf_layout.dart';
import 'package:fadl/core/quran_data.dart';
import 'package:fadl/core/theme.dart';
import 'package:fadl/l10n/app_localizations.dart';
import 'package:fadl/screens/quran/mushaf_reader_screen.dart';
import 'package:fadl/widgets/ayah_marker.dart';
import 'package:fadl/widgets/page_frame.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Opens the reader at [page] on a screen of [size] logical pixels.
Future<void> openPage(WidgetTester tester, int page, Size size) async {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (_) async => '${Directory.systemTemp.path}/fadl_mushaf_fill_test',
      );
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  // A notch and a gesture bar, which shorten the lines' height.
  tester.view.padding = const FakeViewPadding(top: 120, bottom: 60);
  tester.view.viewPadding = const FakeViewPadding(top: 120, bottom: 60);
  addTearDown(tester.view.reset);
  final state = AppState();
  await tester.runAsync(state.load);
  await tester.pumpWidget(
    ChangeNotifierProvider.value(
      value: state,
      child: MaterialApp(
        theme: buildTheme(Brightness.light),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MushafReaderScreen(initialPage: page),
      ),
    ),
  );
  for (var i = 0; i < 3; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// Each text line on the open page, top to bottom: where its words start and
/// end, its middle, and the widest space between two of its words.
List<({double left, double right, double centre, double gap})> lineExtents(
  WidgetTester tester,
) => [
  for (final row in find.byType(Row).evaluate())
    if ((row.widget as Row).mainAxisAlignment == MainAxisAlignment.spaceBetween)
      () {
        final words = [
          for (final word in (row.widget as Row).children)
            tester.getRect(find.byWidget(word)),
        ];
        var gap = 0.0;
        for (var i = 1; i < words.length; i++) {
          gap = math.max(gap, words[i - 1].left - words[i].right);
        }
        return (
          left: words.last.left,
          right: words.first.right,
          centre: words.first.center.dy,
          gap: gap,
        );
      }(),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await QuranData.load();
    await MushafLayout.load();
    for (final (family, file) in const [
      ('AlMadinah', 'Al-Madinah.ttf'),
      ('Tajawal', 'Tajawal-Regular.ttf'),
    ]) {
      final font = rootBundle.load('assets/fonts/$file');
      await (FontLoader(family)..addFont(font)).load();
    }
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  const phone = Size(392, 858);
  const margin = 10.0;

  // The last set holds the closing lines that stay centred, by index.
  for (final (page, lineCount, centred) in const [
    (1, 7, {6}),
    (2, 6, {5}),
    (5, 15, <int>{}),
    (12, 15, <int>{}),
    (106, 13, <int>{}),
    (205, 15, <int>{}),
    (603, 9, <int>{}),
    (604, 9, {7, 8}),
  ]) {
    testWidgets('page $page fills its width, short closings centred', (
      tester,
    ) async {
      await openPage(tester, page, phone);
      final lines = lineExtents(tester);
      expect(lines, hasLength(lineCount));
      for (final (index, line) in lines.indexed) {
        final reason = 'line ${index + 1}';
        if (centred.contains(index)) {
          expect(line.left, greaterThan(margin + 30), reason: reason);
          expect(
            line.left + line.right,
            closeTo(phone.width, 0.5),
            reason: reason,
          );
        } else {
          expect(line.left, closeTo(margin, 0.5), reason: reason);
          expect(
            line.right,
            closeTo(phone.width - margin, 0.5),
            reason: reason,
          );
          // The letters stretch to fill the line, not the spaces.
          expect(line.gap, lessThan(30), reason: reason);
        }
      }
    });
  }

  testWidgets('the opening pages use the whole height', (tester) async {
    await openPage(tester, 2, phone);
    final lastLine = lineExtents(tester).last.centre;
    final badge = tester.getRect(find.byType(PageNumberBadge));
    final spacing = lastLine - lineExtents(tester)[4].centre;
    expect(badge.top - lastLine, lessThan(spacing));
  });

  testWidgets('a wide screen does not pull the words far apart', (
    tester,
  ) async {
    await openPage(tester, 5, const Size(1280, 800));
    for (final line in lineExtents(tester)) {
      expect(line.right - line.left, lessThan(700));
      expect(line.left + line.right, closeTo(1280, 0.5));
    }
  });

  testWidgets('the ayah number is centred in its rosette', (tester) async {
    for (final number in [7, 25, 286]) {
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.light),
          home: Material(
            type: MaterialType.transparency,
            child: Center(
              child: RepaintBoundary(
                key: key,
                child: AyahMarker(
                  number: number,
                  fontSize: 100,
                  // Only the digits are drawn in an opaque colour.
                  gold: const Color(0x00000000),
                  fill: const Color(0x00000000),
                  numberColor: const Color(0xFF000000),
                ),
              ),
            ),
          ),
        ),
      );
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final (pixels, width, height) = (await tester.runAsync(() async {
        final image = await boundary.toImage();
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        return (data!.buffer.asUint8List(), image.width, image.height);
      }))!;
      Rect? ink;
      for (var y = 0; y < height; y++) {
        for (var x = 0; x < width; x++) {
          // The painter's inner ring is gold at partial alpha.
          if (pixels[(y * width + x) * 4 + 3] < 200) continue;
          final dot = Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1);
          ink = ink?.expandToInclude(dot) ?? dot;
        }
      }
      final centre = Offset(width / 2, height / 2);
      expect((ink!.center - centre).distance, lessThan(3), reason: '$number');
    }
  });
}

import 'dart:io';

import 'package:fadl/core/app_state.dart';
import 'package:fadl/core/mushaf_layout.dart';
import 'package:fadl/core/quran_data.dart';
import 'package:fadl/l10n/app_localizations.dart';
import 'package:fadl/screens/quran/mushaf_reader_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  testWidgets('a large system font never pushes mushaf lines off the page', (
    tester,
  ) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => '${Directory.systemTemp.path}/fadl_mushaf_scale_test',
        );
    // A small 360×740 phone with the system font set to its largest, the way
    // Android below 14 applies it (linearly).
    tester.view.physicalSize = const Size(1080, 2220);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final state = AppState();
    await tester.runAsync(state.load);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(
          locale: Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MushafReaderScreen(initialPage: 3),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }

    // A RenderFlex overflow is reported as a test exception.
    expect(tester.takeException(), isNull);
  });
}

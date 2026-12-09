import 'package:fadl/core/madinah_text.dart';
import 'package:fadl/core/mushaf_layout.dart';
import 'package:fadl/core/quran_data.dart';
import 'package:flutter_test/flutter_test.dart';

bool _isMark(int rune) =>
    (rune >= 0x064B && rune <= 0x065F) ||
    rune == 0x0670 ||
    (rune >= 0x06D6 && rune <= 0x06ED) ||
    (rune >= 0x08F0 && rune <= 0x08F2);

/// Letters only: marks, tatweel, spaces and formatting characters dropped,
/// letter variants (alef/hamza carriers, dotless ya) unified. Used to compare
/// two spellings of the same verse independent of their mark encoding.
String _skeleton(String text) {
  final out = StringBuffer();
  for (final rune in text.runes) {
    if (_isMark(rune) ||
        rune == 0x0640 ||
        rune == 0x0621 ||
        rune <= 0x0020 ||
        (rune >= 0x200C && rune <= 0x200F) ||
        rune == 0x061C) {
      continue;
    }
    out.writeCharCode(switch (rune) {
      0x0623 || 0x0625 || 0x0622 || 0x0671 => 0x0627, // alef variants
      0x0649 || 0x0626 => 0x064A, // alef maqsura, ya with hamza
      0x0624 => 0x0648, // waw with hamza
      _ => rune,
    });
  }
  return out.toString();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('madinahText', () {
    test('open tanween loses its small meem', () {
      // «عِزَّةٍ» as stored: kasratan + small high meem (Tanzil's open mark).
      expect(
        madinahText('عِزَّةٍۢ'),
        'عِزَّةࣲ',
        reason: 'open kasratan has its own glyph, no meem',
      );
      expect(madinahText('ًۭ'), 'ࣰ');
      expect(madinahText('ٌۭ'), 'ࣱ');
    });

    test('iqlab keeps its small meem, written as vowel + meem', () {
      expect(madinahText('ًۢ'), 'َۢ');
      expect(madinahText('ٌۢ'), 'ُۢ');
      expect(madinahText('ٍۭ'), 'ِۭ');
    });

    test('imala / ishmam marks use the font code points', () {
      expect(madinahText('۪'), 'ٜ');
      expect(madinahText('۫'), '۬');
    });

    test('plain text and tatweel are untouched', () {
      const plain = 'يَـٰصَـٰحِبَىِ ٱلسِّجْنِ';
      expect(madinahText(plain), plain);
    });

    test('waqf signs get their own Amiri span and an extra gap', () {
      final spans = madinahSpans('ٱلْمَوْتِ \u06DA');
      expect(spans.map((span) => span.text), ['ٱلْمَوْتِ  ', '\u06DA']);
      expect(spans.first.style, isNull);
      expect(spans.last.style?.fontFamily, waqfFontFamily);
      // A mark inside a word (small high seen) stays with the word's font.
      expect(madinahSpans('وَيَبْصُ\u06DCطُ'), hasLength(1));
    });

    test('units keep the source length of merged pairs', () {
      final units = madinahUnits('ةٍۢا');
      expect(units.map((unit) => unit.sourceRunes), [1, 2, 1]);
    });
  });

  group('printed pages', () {
    test(
      'a small meem is only drawn where the next letter is baa (iqlab)',
      () async {
        final layout = await MushafLayout.load();
        // Base letters of the whole mushaf in reading order. The first
        // letter of the basmala (baa) follows every surah except At-Tawba.
        final letters = <int>[];
        final meemAt = <int>[]; // indices into [letters] of preceding meems
        final seated = <int>{}; // meems after a fathatan: its alef comes first
        final where = <int, String>{};
        String? previousSurah;
        for (var page = 1; page <= 604; page++) {
          for (final line in layout.lines(page)) {
            for (final token in line.tokens) {
              final surah = token.ayahKey.split(':').first;
              if (previousSurah != null &&
                  surah != previousSurah &&
                  surah != '9') {
                letters.add(0x0628); // basmala starts with baa
              }
              previousSurah = surah;
              if (token.isEnd) continue;
              var previous = 0;
              for (final rune in madinahText(token.text!).runes) {
                final after = previous;
                previous = rune;
                if (rune == 0x06E2 || rune == 0x06ED) {
                  if (after == 0x064E) seated.add(letters.length);
                  meemAt.add(letters.length);
                  where[letters.length] = '${token.ayahKey} p$page';
                } else if (!_isMark(rune) && rune > 0x0020 && rune != 0x0640) {
                  letters.add(rune);
                }
              }
            }
          }
        }
        final offenders = <String>[
          for (final index in meemAt)
            if (index >= letters.length ||
                letters[seated.contains(index) &&
                            letters[index] == 0x0627 &&
                            index + 1 < letters.length
                        ? index + 1
                        : index] !=
                    0x0628)
              where[index]!,
        ];
        expect(offenders, isEmpty, reason: 'small meem not before a baa');
        expect(meemAt.length, greaterThan(100));
      },
    );

    test('no open-tanween pair survives into the drawn text', () async {
      final layout = await MushafLayout.load();
      final open = RegExp('[ًٌ]ۭ|ٍۢ');
      for (var page = 1; page <= 604; page++) {
        for (final line in layout.lines(page)) {
          for (final token in line.tokens) {
            if (token.isEnd) continue;
            expect(
              open.hasMatch(madinahText(token.text!)),
              isFalse,
              reason: '${token.ayahKey} p$page',
            );
          }
        }
      }
    });

    test('mushaf text matches the full Quran text letter for letter', () async {
      final layout = await MushafLayout.load();
      final quran = await QuranData.load();
      final byKey = <String, StringBuffer>{};
      for (var page = 1; page <= 604; page++) {
        for (final line in layout.lines(page)) {
          for (final token in line.tokens) {
            if (token.isEnd) continue;
            (byKey[token.ayahKey] ??= StringBuffer()).write(token.text);
          }
        }
      }
      // Both texts are verified against the printed Madinah mushaf. These two
      // verses differ only in how the source spells the same words:
      // «يَـٰصَـٰحِبَىِ» (here) vs «يَٰصَىٰحِبَىِ» (Tanzil, with a stray ya), and
      // «ٱلْـَٔاخَرُ» vs «ٱلْءَاخَرُ».
      const knownSpellingVariants = {'12:39', '12:41'};
      var ayahs = 0;
      final mismatches = <String>[];
      for (var page = 1; page <= 604; page++) {
        for (final ayah
            in (quran.page(page)['ayahs'] as List)
                .cast<Map<String, dynamic>>()) {
          final key = ayah['key'] as String;
          if (key == '1:1') continue; // basmala is drawn as its own line
          ayahs++;
          final mushaf = byKey[key]?.toString() ?? '';
          if (_skeleton(mushaf) != _skeleton(ayah['text'] as String) &&
              !knownSpellingVariants.contains(key)) {
            mismatches.add(key);
          }
        }
      }
      expect(mismatches, isEmpty);
      expect(ayahs, greaterThan(6200));
    });
  });
}

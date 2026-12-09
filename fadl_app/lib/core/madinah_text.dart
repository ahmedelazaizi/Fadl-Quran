/// Adapts the stored Quran text (Tanzil / Quran.com encoding) to the way the
/// Al-Madinah mushaf font (DigitalKhatt, OFL) expects it to be written.
///
/// The stored text is never changed — search, copy and share keep using it.
/// Only what is drawn with that font is re-encoded, because the two schemes
/// write the same marks differently:
///
/// * Tanzil writes an *open* tanween (idgham / ikhfa) as the tanween followed
///   by a small meem sign, and an *iqlab* tanween the other way round. The
///   font draws any small meem literally, so every open tanween would show a
///   meem it must not have. The font has dedicated open-tanween glyphs
///   (U+08F0..U+08F2), used here.
/// * Iqlab is written by the font as a plain vowel plus the small meem
///   (fatha / damma + U+06E2, kasra + U+06ED).
/// * The imala / ishmam signs are U+065C / U+06EC in the font.
/// * Its waqf signs (ۖ ۗ ۘ ۙ ۚ ۛ) are zero-width glyphs drawn on the baseline,
///   so after a space they land on top of the previous word. They are drawn
///   with the Amiri Quran font instead, which raises them into the gap
///   between the words as in the printed mushaf.
library;

import 'package:flutter/painting.dart';

const _fathatan = 0x064B;
const _dammatan = 0x064C;
const _kasratan = 0x064D;
const _highMeem = 0x06E2; // small high meem (meem iqlab)
const _lowMeem = 0x06ED; // small low meem

/// A run of source code points and what the font should draw for it.
typedef MadinahUnit = ({String text, int sourceRunes});

/// Open tanween: tanween + the "other" small meem. Returns the font's
/// open-tanween code point, or null when [a] + [b] is not such a pair.
int? _openTanween(int a, int b) {
  if (a == _fathatan && b == _lowMeem) return 0x08F0;
  if (a == _dammatan && b == _lowMeem) return 0x08F1;
  if (a == _kasratan && b == _highMeem) return 0x08F2;
  return null;
}

/// Iqlab: tanween + its own small meem, written as vowel + meem.
(int, int)? _iqlab(int a, int b) {
  if (a == _fathatan && b == _highMeem) return (0x064E, b);
  if (a == _dammatan && b == _highMeem) return (0x064F, b);
  if (a == _kasratan && b == _lowMeem) return (0x0650, b);
  return null;
}

/// Splits [text] into units, each a source piece (one code point, or a
/// tanween + meem pair) with the text the font needs for it. Keeping the
/// source length lets per-letter colouring stay aligned with the original.
List<MadinahUnit> madinahUnits(String text) {
  final runes = text.runes.toList(growable: false);
  final units = <MadinahUnit>[];
  var i = 0;
  while (i < runes.length) {
    final rune = runes[i];
    if (i + 1 < runes.length) {
      final next = runes[i + 1];
      final open = _openTanween(rune, next);
      if (open != null) {
        units.add((text: String.fromCharCode(open), sourceRunes: 2));
        i += 2;
        continue;
      }
      final iqlab = _iqlab(rune, next);
      if (iqlab != null) {
        units.add((
          text: String.fromCharCodes([iqlab.$1, iqlab.$2]),
          sourceRunes: 2,
        ));
        i += 2;
        continue;
      }
    }
    final single = switch (rune) {
      0x06EA => 0x065C,
      0x06EB => 0x06EC,
      _ => rune,
    };
    units.add((text: String.fromCharCode(single), sourceRunes: 1));
    i++;
  }
  return units;
}

/// [text] re-encoded for the Al-Madinah font.
String madinahText(String text) =>
    madinahUnits(text).map((unit) => unit.text).join();

/// Whether [text] is a single waqf sign (U+06D6..U+06DB) standing between words.
bool isWaqfSign(String text) {
  if (text.runes.length != 1) return false;
  final rune = text.runes.first;
  return rune >= 0x06D6 && rune <= 0x06DB;
}

/// Extra space put before every waqf sign.
const waqfGap = ' ';

/// The font that draws waqf signs; see the library notes.
const waqfFontFamily = 'AmiriQuran';

/// [text] as spans for the Al-Madinah font: the text itself, with every waqf
/// sign switched to [waqfFontFamily].
List<TextSpan> madinahSpans(String text) {
  final spans = <TextSpan>[];
  final run = StringBuffer();
  void flush() {
    if (run.isEmpty) return;
    spans.add(TextSpan(text: run.toString()));
    run.clear();
  }

  for (final unit in madinahUnits(text)) {
    if (isWaqfSign(unit.text)) {
      // The sign is drawn over the space before it and is wider than one
      // space: a second space keeps it clear of the previous word.
      run.write(waqfGap);
      flush();
      spans.add(
        TextSpan(
          text: unit.text,
          style: const TextStyle(fontFamily: waqfFontFamily),
        ),
      );
    } else {
      run.write(unit.text);
    }
  }
  flush();
  return spans;
}

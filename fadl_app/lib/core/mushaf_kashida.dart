/// Where the printed mushaf lengthens a letter to fill a line, and by how much.
///
/// A calligrapher does not stretch every join. A line gets one or two long
/// strokes, where the script allows them: the bowl of a closing nun or ya, the
/// tail of a closing ba or sin, or the join before a word's last letter. The
/// remaining room goes evenly between the words. The Al-Madinah font draws
/// these forms itself (its `cv01` feature); the text never changes.
library;

import 'dart:math' as math;

import 'package:flutter/painting.dart';

import 'madinah_text.dart';
import 'mushaf_layout.dart';
import 'theme.dart';
import '../widgets/ayah_marker.dart';

/// A letter to lengthen: its place in [madinahUnits] of the word, and how far.
typedef Elongation = ({int unit, int level});

/// One letter of a word that may be lengthened. [gain] is the width, in text
/// sizes, that each level adds.
typedef _Option = ({int word, int unit, int rank, double gain, int maxLevel});

/// The font feature that lengthens a letter towards the next one.
const kashidaFeature = 'cv01';

/// The space between words, in text sizes, that a line keeps before any letter
/// is lengthened.
const comfortableSpace = 0.42;

const _size = 100.0;

/// Below this a lengthened letter looks like a slip rather than a stroke.
const _minLevel = 2;

/// Long strokes a line gets before its words would stand too far apart.
const _usualStrokes = 3;

/// Spaces wider than this, in text sizes, call for more strokes.
const _wideSpace = 0.75;

/// Joins are lengthened only where the spaces would otherwise be wider than
/// this, in text sizes. Bowls and tails come first.
const _joinSpace = 0.55;
const _joinRank = 2;

/// Closing letters whose bowl or tail spreads, best looking first. The fa is
/// left out: its dot would move off its head and sit over the tail.
const _bowls = 'نىي';
const _tails = 'بتثكسشصض';

/// Letters that join to the next one.
const _joining = 'بتثجحخسشصضطظعغفقكلمنهيئ';

/// Letters that a join must not be lengthened towards: they climb onto the
/// letter before them, or form one shape with it.
const _climbing = 'اأإآٱرزىيجحخنم';
const _alefs = 'اأإآٱ';

/// The style of a letter lengthened to [level].
TextStyle elongated(int level) =>
    TextStyle(fontFeatures: [FontFeature(kashidaFeature, level)]);

class MushafLineFit {
  MushafLineFit._(this.natural, this._options, this.words);

  factory MushafLineFit(MushafLine line) => _cache[line] ??= _measure(line);

  static final _cache = Expando<MushafLineFit>();

  /// Width of the words with every letter at rest, in text sizes.
  final double natural;
  final int words;
  final List<_Option> _options;

  int get gaps => math.max(0, words - 1);

  /// Width of the words with one letter in each fully lengthened.
  double get longest {
    final byWord = <int, double>{};
    for (final option in _options) {
      final gain = option.gain * option.maxLevel;
      byWord[option.word] = math.max(byWord[option.word] ?? 0, gain);
    }
    return natural + byWord.values.fold(0.0, (sum, gain) => sum + gain);
  }

  /// The letters to lengthen, by word, so that the line fills [width] text
  /// sizes with comfortable spaces.
  Map<int, Elongation> elongationsFor(double width) {
    final spare = width - natural - gaps * comfortableSpace;
    final chosen = <_Option>[];
    var room = 0.0;
    for (final option in _options) {
      if (room >= spare || spare < option.gain * _minLevel) break;
      if (chosen.any((other) => other.word == option.word)) continue;
      final space = comfortableSpace + (spare - room) / gaps;
      if (chosen.length >= _usualStrokes && space < _wideSpace) break;
      if (option.rank >= _joinRank && space < _joinSpace) break;
      chosen.add(option);
      room += option.gain * option.maxLevel;
    }
    // The strokes of a line share the length, so they look alike.
    final share = room == 0 ? 0 : math.min(1, spare / room);
    return {
      for (final option in chosen)
        option.word: (
          unit: option.unit,
          level: math.max(_minLevel, (share * option.maxLevel).floor()),
        ),
    };
  }

  static final _style = FadlFonts.mushaf(
    size: _size,
    height: 1.8,
  ).copyWith(letterSpacing: 0, wordSpacing: 0);

  static MushafLineFit _measure(MushafLine line) {
    final painter = TextPainter(textDirection: TextDirection.rtl);
    double width(List<MadinahUnit> units, [Elongation? stretched]) {
      painter.text = TextSpan(
        style: _style,
        children: [
          for (final (index, unit) in units.indexed)
            TextSpan(
              text: unit.text,
              style: index == stretched?.unit
                  ? elongated(stretched!.level)
                  : null,
            ),
        ],
      );
      painter.layout();
      return painter.width / _size;
    }

    var natural = 0.0;
    final options = <_Option>[];
    for (final (word, token) in line.tokens.indexed) {
      if (token.isEnd) {
        natural += AyahMarker.widthFor(_size) / _size;
        continue;
      }
      final units = madinahUnits(token.text!);
      final rest = width(units);
      natural += rest;
      for (final (:unit, :rank, :maxLevel) in _candidates(units)) {
        final wide = width(units, (unit: unit, level: maxLevel));
        final gain = (wide - rest) / maxLevel;
        if (gain < 0.03) continue;
        options.add((
          word: word,
          unit: unit,
          rank: rank,
          gain: gain,
          maxLevel: maxLevel,
        ));
      }
    }
    painter.dispose();
    options.sort((a, b) {
      final byRank = a.rank.compareTo(b.rank);
      return byRank != 0 ? byRank : a.word.compareTo(b.word);
    });
    return MushafLineFit._(natural, options, line.tokens.length);
  }

  static Iterable<({int unit, int rank, int maxLevel})> _candidates(
    List<MadinahUnit> units,
  ) sync* {
    final letters = [
      for (final (index, unit) in units.indexed)
        if (_letter(unit.text) case final letter?) (index, letter),
    ];
    if (letters.length < 2) return;
    final (last, closing) = letters.last;
    // A small alef belongs above the start of the ya, not over its tail.
    final smallAlef = units.skip(last + 1).any((unit) => unit.text == '\u0670');
    if (_bowls.contains(closing) && !smallAlef) {
      yield (unit: last, rank: 0, maxLevel: 6);
    }
    if (_tails.contains(closing)) yield (unit: last, rank: 1, maxLevel: 6);
    if (letters.length < 3) return;
    // The join before the last letter first, then the ones before it. The lam
    // of a word's "al" is never lengthened.
    for (var i = letters.length - 2; i >= 0; i--) {
      final (unit, letter) = letters[i];
      final article =
          letter == 'ل' && i > 0 && _alefs.contains(letters[i - 1].$2);
      if (article || !_joining.contains(letter)) continue;
      if (_climbing.contains(letters[i + 1].$2)) continue;
      yield (
        unit: unit,
        rank: i == letters.length - 2 ? _joinRank : _joinRank + 1,
        maxLevel: 4,
      );
    }
  }

  static String? _letter(String text) {
    if (text.isEmpty) return null;
    final rune = text.runes.first;
    final isLetter =
        (rune >= 0x0621 && rune <= 0x064A && rune != 0x0640) || rune == 0x0671;
    return isLetter ? String.fromCharCode(rune) : null;
  }
}

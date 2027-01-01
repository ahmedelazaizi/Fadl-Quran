import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/madinah_text.dart';
import '../core/offline_tajweed.dart';
import '../core/tajweed_schemes.dart';
import '../core/theme.dart';
import 'common.dart';

/// Ayah text of the King Fahd Complex "Hafs Smart" data, by "surah:ayah".
/// The file and its font are the Complex's, unmodified (assets/kfgqpc/read.me
/// states they are meant for verse-level display, not the printed page).
/// The text must only be drawn with that font.
class KfgqpcText {
  static Future<Map<String, String>>? _ayahs;

  static Future<Map<String, String>> load() => _ayahs ??= rootBundle
      .loadString('assets/kfgqpc/hafs_smart_v8.json')
      .then(
        (json) => {
          for (final a in (jsonDecode(json.replaceFirst('\uFEFF', '')) as List))
            '${a['sura_no']}:${a['aya_no']}': a['aya_text'] as String,
        },
      );
}

/// One mushaf page as flowing verses at a large size, for readers who need
/// bigger text than a fixed fifteen-line page can hold.
class LargeAyahView extends StatelessWidget {
  const LargeAyahView({
    super.key,
    required this.data,
    required this.fontSize,
    required this.textColor,
    required this.pageColor,
    required this.mutedColor,
    required this.highlightColor,
    required this.selectedKey,
    required this.onAyahTap,
    required this.onEmptyTap,
    this.tajweed,
    this.scheme = TajweedScheme.simple,
    this.dark = false,
  });

  final Map<String, dynamic> data;
  final double fontSize;
  final Color textColor;
  final Color pageColor;
  final Color mutedColor;
  final Color highlightColor;
  final String? selectedKey;
  final void Function(Map<String, dynamic>, String) onAyahTap;
  final VoidCallback onEmptyTap;

  /// The tajweed pieces of an ayah, when colours are on. Their positions are
  /// marked on the mushaf page's text, not the Complex's, so a coloured ayah is
  /// drawn with that text and its font.
  final List<TajweedPiece>? Function(String key)? tajweed;
  final TajweedScheme scheme;
  final bool dark;

  /// One span to a letter, encoded for the mushaf font, each in its rule's colour.
  List<TextSpan> _colored(List<TajweedPiece> pieces) {
    final rules = [
      for (final piece in pieces)
        for (var i = 0; i < piece.text.runes.length; i++) piece.rule,
    ];
    var offset = 0;
    final spans = <TextSpan>[];
    for (final unit in madinahUnits(pieces.map((p) => p.text).join())) {
      final color = scheme.colorFor(rules[offset], dark: dark);
      offset += unit.sourceRunes;
      spans.add(
        TextSpan(
          text: unit.text,
          style: color == null ? null : TextStyle(color: color),
        ),
      );
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final names = {
      for (final s in (data['surahs'] as List).cast<Map<String, dynamic>>())
        s['id'] as int: s['nameAr'] as String,
    };
    final ayahs = (data['ayahs'] as List).cast<Map<String, dynamic>>();
    final style = TextStyle(
      fontFamily: 'KfgqpcHafs',
      fontSize: fontSize,
      height: 1.9,
      color: textColor,
    );
    final coloredStyle = FadlFonts.mushaf(
      size: fontSize,
      color: textColor,
      height: 2.1,
    );
    Widget verse(String key, String complexText, {int? number}) {
      final pieces = tajweed?.call(key);
      if (pieces == null) {
        return Text(
          complexText,
          textAlign: TextAlign.center,
          textDirection: TextDirection.rtl,
          style: style,
        );
      }
      return Text.rich(
        TextSpan(
          children: [
            ..._colored(pieces),
            if (number != null)
              TextSpan(
                text: ' ${ayahMarker(number)}',
                style: const TextStyle(color: FadlColors.gold),
              ),
          ],
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.rtl,
        style: coloredStyle,
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onEmptyTap,
      child: ColoredBox(
        color: pageColor,
        child: FutureBuilder<Map<String, String>>(
          future: KfgqpcText.load(),
          builder: (context, snapshot) {
            final text = snapshot.data;
            if (text == null) {
              return const Center(child: CircularProgressIndicator());
            }
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final ayah in ayahs) ...[
                  if (ayah['number'] == 1) ...[
                    Text(
                      'سورة ${names[ayah['surahId']]}',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 18, color: mutedColor),
                    ),
                    // Al-Fatihah numbers it as an ayah; At-Tawbah has none.
                    if (ayah['surahId'] != 1 && ayah['surahId'] != 9)
                      // 1:1 is the basmala; drop its ayah number.
                      verse(
                        '1:1',
                        text['1:1']!.substring(
                          0,
                          text['1:1']!.lastIndexOf(' '),
                        ),
                      ),
                  ],
                  GestureDetector(
                    onTap: () => onAyahTap(ayah, names[ayah['surahId']]!),
                    child: ColoredBox(
                      color: ayah['key'] == selectedKey
                          ? highlightColor
                          : Colors.transparent,
                      child: verse(
                        ayah['key'] as String,
                        text[ayah['key']]!,
                        number: ayah['number'] as int,
                      ),
                    ),
                  ),
                ],
                Text(
                  tajweed == null
                      ? 'الخط: مجمع الملك فهد لطباعة المصحف الشريف'
                      : 'التجويد: $tajweedSource',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: mutedColor),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

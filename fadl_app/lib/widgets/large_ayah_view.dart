import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
                      Text(
                        // 1:1 is the basmala; drop its ayah number.
                        text['1:1']!.substring(
                          0,
                          text['1:1']!.lastIndexOf(' '),
                        ),
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl,
                        style: style,
                      ),
                  ],
                  GestureDetector(
                    onTap: () => onAyahTap(ayah, names[ayah['surahId']]!),
                    child: ColoredBox(
                      color: ayah['key'] == selectedKey
                          ? highlightColor
                          : Colors.transparent,
                      child: Text(
                        text[ayah['key']]!,
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl,
                        style: style,
                      ),
                    ),
                  ),
                ],
                Text(
                  'الخط: مجمع الملك فهد لطباعة المصحف الشريف',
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

import 'package:fadl/core/quran_data.dart';
import 'package:fadl/widgets/large_ayah_view.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the Complex text covers every ayah of the mushaf', () async {
    final text = await KfgqpcText.load();
    final quran = await QuranData.load();
    for (var page = 1; page <= 604; page++) {
      for (final ayah in (quran.page(page)['ayahs'] as List)) {
        expect(text[ayah['key']], isNotEmpty, reason: '${ayah['key']}');
      }
    }
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:sermons_almawi/data/sermons_data.dart';
import 'package:sermons_almawi/utils/arabic_normalizer.dart';

void main() {
  test('ArabicNormalizer strips tashkeel and unifies characters', () {
    expect(
      ArabicNormalizer.normalize('الإِبتِلاءُ بالفَقْرِ وَالغِنَى'),
      'الابتلاء بالفقر والغني',
    );
    expect(
      ArabicNormalizer.normalize('خُطْبَةُ الجُمُعَةِ'),
      'خطبه الجمعه',
    );
  });

  test('Offline catalog contains all 26 sermons with valid metadata', () {
    expect(kSermons.length, 26);
    final numbers = kSermons.map((s) => s.n).toSet();
    expect(numbers.length, 26);
    for (int i = 1; i <= 26; i++) {
      expect(numbers.contains(i), isTrue);
    }
    for (final sermon in kSermons) {
      expect(sermon.title.trim().isNotEmpty, isTrue);
      expect(sermon.sizeBytes, greaterThan(0));
      expect(sermon.assetPath, 'assets/audio/${sermon.n}.m4a');
    }
  });
}

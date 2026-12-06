import 'package:flutter_test/flutter_test.dart';
import 'package:readingbook/domain/models.dart';

PassageSummary _summary({String? titleZh, String? titleEn}) => PassageSummary(
  key: '2024-A-T1',
  year: 2024,
  part: 'A',
  textNo: 1,
  titleZh: titleZh,
  titleEn: titleEn,
  wordCount: 100,
  partBType: null,
  displayOrder: 1,
);

Passage _passage({String? titleZh, String? titleEn}) => Passage(
  key: '2024-A-T1',
  year: 2024,
  part: 'A',
  textNo: 1,
  titleZh: titleZh,
  titleEn: titleEn,
  sourceNote: null,
  wordCount: 100,
  partBType: null,
  displayOrder: 1,
);

void main() {
  group('PassageSummary title fallback', () {
    test('falls back to label when both titles are missing', () {
      final summary = _summary();
      expect(summary.hasTitle, isFalse);
      expect(summary.displayTitle, 'Part A · Text 1');
    });

    test('treats blank and placeholder titles as missing', () {
      for (final value in ['', '   ', '.', '。']) {
        final summary = _summary(titleZh: value);
        expect(summary.hasTitle, isFalse, reason: value);
        expect(summary.displayTitle, 'Part A · Text 1', reason: value);
      }
    });

    test('uses a trimmed Chinese title', () {
      final summary = _summary(titleZh: '  古罗马钉子的启示  ');
      expect(summary.hasTitle, isTrue);
      expect(summary.displayTitle, '古罗马钉子的启示');
    });

    test('falls back to English when the Chinese title is a placeholder', () {
      final summary = _summary(titleZh: '.', titleEn: 'A Title');
      expect(summary.hasTitle, isTrue);
      expect(summary.displayTitle, 'A Title');
    });
  });

  group('Passage title fallback', () {
    test('falls back to label for a placeholder title', () {
      final passage = _passage(titleZh: '.');
      expect(passage.hasTitle, isFalse);
      expect(passage.displayTitle, 'Part A · Text 1');
    });

    test('uses a meaningful Chinese title', () {
      final passage = _passage(titleZh: '标题');
      expect(passage.hasTitle, isTrue);
      expect(passage.displayTitle, '标题');
    });
  });
}

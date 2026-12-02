import 'package:flutter_test/flutter_test.dart';
import 'package:readingbook/domain/models.dart';
import 'package:readingbook/reader/text_selection.dart';

Paragraph _paragraph(String key, String text, {String? translation}) =>
    Paragraph(
      key: key,
      ordinal: 1,
      label: null,
      headingEn: null,
      headingZh: null,
      speaker: null,
      textEn: text,
      textZh: translation ?? '译文',
      translationSource: 'source',
      translationStatus: 'source',
    );

Sentence _sentence(
  String key,
  int ordinal,
  String text, [
  String? translation,
]) => Sentence(
  key: key,
  ordinal: ordinal,
  textEn: text,
  textZh: translation,
  examNo: null,
);

void main() {
  group('countWords', () {
    test('按 Unicode 空白切分并忽略首尾标点', () {
      expect(countWords('Accounted for,'), 2);
      expect(countWords('state-of-the-art'), 1);
      expect(countWords('—hello—'), 1);
      expect(countWords("don't"), 1);
      expect(countWords('café'), 1);
      expect(countWords('中文 词'), 2);
      expect(countWords('  multiple   spaces  '), 2);
    });

    test('空文本与纯标点不计词', () {
      expect(countWords(''), 0);
      expect(countWords('   '), 0);
      expect(countWords(' , . ; — '), 0);
    });
  });

  group('normalizeQuery', () {
    test('裁剪、折叠空白、转小写并去掉首尾非字母数字', () {
      expect(normalizeQuery('  Accounted   FOR, '), 'accounted for');
      expect(normalizeQuery('(Hello)'), 'hello');
      expect(normalizeQuery('“Word.”'), 'word');
      expect(normalizeQuery('state-of-the-art'), 'state-of-the-art');
      expect(normalizeQuery("Don't"), "don't");
      expect(normalizeQuery('（中文）'), '中文');
    });

    test('空串与纯标点返回空串', () {
      expect(normalizeQuery(''), '');
      expect(normalizeQuery('   '), '');
      expect(normalizeQuery(' , . ; '), '');
    });
  });

  group('ParagraphSelectionMapper', () {
    const text = 'First sentence here. Second sentence follows now.';
    final paragraph = _paragraph('P01', text);
    final sentences = [
      _sentence('S01', 1, 'First sentence here.', '第一句。'),
      _sentence('S02', 2, 'Second sentence follows now.', '第二句。'),
    ];

    test('按句序得到连续的 UTF-16 区间', () {
      final mapper = ParagraphSelectionMapper.build(
        passageKey: 'passage',
        paragraph: paragraph,
        sentences: sentences,
      );
      expect(mapper.isMappable, isTrue);
      expect(mapper.ranges, hasLength(2));
      expect(mapper.ranges.first.start, 0);
      expect(mapper.ranges.first.end, 'First sentence here.'.length);
      expect(
        mapper.ranges.last.start,
        text.indexOf('Second sentence follows now.'),
      );
      expect(mapper.ranges.last.end, text.length);
      expect(mapper.ranges.first.contains(0), isTrue);
      expect(mapper.ranges.first.contains(mapper.ranges.first.end), isFalse);
    });

    test('重复句文本按 cursor 顺序定位', () {
      const repeated = 'However, it rained. However, we went.';
      final repeatedParagraph = _paragraph('P02', repeated);
      final mapper = ParagraphSelectionMapper.build(
        passageKey: 'passage',
        paragraph: repeatedParagraph,
        sentences: [
          _sentence('S01', 1, 'However, it rained.'),
          _sentence('S02', 2, 'However, we went.'),
        ],
      );
      expect(mapper.isMappable, isTrue);
      expect(mapper.ranges.last.start, repeated.lastIndexOf('However'));
    });

    test('任一句无法定位时整段不可映射且不猜测', () {
      final mapper = ParagraphSelectionMapper.build(
        passageKey: 'passage',
        paragraph: paragraph,
        sentences: [
          _sentence('S01', 1, 'First sentence here.'),
          _sentence('S02', 2, 'Not in the paragraph.'),
        ],
      );
      expect(mapper.isMappable, isFalse);
      expect(mapper.infoFor(start: 0, end: 8), isNull);
      expect(mapper.infoForText('First'), isNull);
    });

    test('没有句子时不可映射', () {
      final mapper = ParagraphSelectionMapper.build(
        passageKey: 'passage',
        paragraph: paragraph,
        sentences: const [],
      );
      expect(mapper.isMappable, isFalse);
      expect(mapper.infoFor(start: 0, end: 5), isNull);
    });

    test('1–5 词且完全位于同一句时返回完整信息', () {
      final mapper = ParagraphSelectionMapper.build(
        passageKey: 'passage',
        paragraph: paragraph,
        sentences: sentences,
      );
      final info = mapper.infoFor(start: 0, end: 'First sentence'.length);
      expect(info, isNotNull);
      expect(info!.passageKey, 'passage');
      expect(info.paragraphKey, 'P01');
      expect(info.sentenceKey, 'S01');
      expect(info.selectedText, 'First sentence');
      expect(info.normalizedText, 'first sentence');
      expect(info.startOffset, 0);
      expect(info.endOffset, 'First sentence'.length);
      expect(info.sentenceText, 'First sentence here.');
      expect(info.sentenceTranslation, '第一句。');
      expect(info.paragraphText, text);
      expect(info.wordCount, 2);
    });

    test('选区首尾空白被裁剪后再判断句内位置', () {
      final mapper = ParagraphSelectionMapper.build(
        passageKey: 'passage',
        paragraph: paragraph,
        sentences: sentences,
      );
      final info = mapper.infoFor(start: 0, end: text.indexOf('Second'));
      expect(info, isNotNull);
      expect(info!.selectedText, 'First sentence here.');
      expect(info.startOffset, 0);
      expect(info.endOffset, 'First sentence here.'.length);
    });

    test('超过 5 词时 infoFor 返回 null', () {
      const longText = 'One two three four five six seven.';
      final mapper = ParagraphSelectionMapper.build(
        passageKey: 'passage',
        paragraph: _paragraph('P03', longText),
        sentences: [_sentence('S01', 1, longText)],
      );
      expect(
        mapper.infoFor(start: 0, end: 'One two three four five six'.length),
        isNull,
      );
      expect(
        mapper.infoForRange(
          start: 0,
          end: 'One two three four five six'.length,
        ),
        isNotNull,
      );
    });

    test('跨句选区返回 null', () {
      final mapper = ParagraphSelectionMapper.build(
        passageKey: 'passage',
        paragraph: paragraph,
        sentences: sentences,
      );
      expect(
        mapper.infoFor(
          start: text.indexOf('here.'),
          end: text.indexOf('Second') + 'Second'.length,
        ),
        isNull,
      );
    });

    test('空选区、越界与空文本选区返回 null', () {
      final mapper = ParagraphSelectionMapper.build(
        passageKey: 'passage',
        paragraph: paragraph,
        sentences: sentences,
      );
      expect(mapper.infoFor(start: 3, end: 3), isNull);
      expect(mapper.infoFor(start: 0, end: text.length + 1), isNull);
      expect(mapper.infoFor(start: -1, end: 4), isNull);
      expect(
        mapper.infoFor(
          start: text.indexOf('Second') - 1,
          end: text.indexOf('Second'),
        ),
        isNull,
      );
    });

    test('infoForText 定位句子区间内的文本', () {
      final mapper = ParagraphSelectionMapper.build(
        passageKey: 'passage',
        paragraph: paragraph,
        sentences: sentences,
      );
      final info = mapper.infoForText('Second sentence');
      expect(info, isNotNull);
      expect(info!.sentenceKey, 'S02');
      expect(info.startOffset, text.indexOf('Second sentence'));
      expect(mapper.infoForText('missing text'), isNull);
      expect(mapper.infoForText(''), isNull);
    });

    test('infoForText 可按句键限定，不取前一句的同词', () {
      final mapper = ParagraphSelectionMapper.build(
        passageKey: 'passage',
        paragraph: paragraph,
        sentences: sentences,
      );
      final unrestricted = mapper.infoForText('sentence');
      expect(unrestricted?.sentenceKey, 'S01');

      final scoped = mapper.infoForText('sentence', sentenceKey: 'S02');
      expect(scoped, isNotNull);
      expect(scoped!.sentenceKey, 'S02');
      expect(
        scoped.startOffset,
        text.indexOf('sentence', unrestricted!.endOffset),
      );

      expect(mapper.infoForText('sentence', sentenceKey: 'S99'), isNull);
    });
  });
}

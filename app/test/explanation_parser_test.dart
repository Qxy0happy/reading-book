import 'package:flutter_test/flutter_test.dart';
import 'package:readingbook/ai/explanation_parser.dart';

void main() {
  group('parseExplanation', () {
    test('解析词条原形与三大节，空构词方法为 null', () {
      final parsed = parseExplanation(
        '词条原形：account for\n\n'
        '【本句语境释义】\n本句中表示“解释、说明”。\n\n'
        '【构词方法】\n\n'
        '【常用用法】\naccount for the delay 说明延误的原因。',
        fallbackLemma: 'accounted for',
      );

      expect(parsed.lemma, 'account for');
      expect(parsed.contextMeaning, '本句中表示“解释、说明”。');
      expect(parsed.hasMorphology, isFalse);
      expect(parsed.morphology, isNull);
      expect(parsed.usage, 'account for the delay 说明延误的原因。');
    });

    test('兼容 JSON 首行词条原形', () {
      final parsed = parseExplanation(
        '{"lemma":"run out"}\n'
        '【本句语境释义】\n用完。\n'
        '【构词方法】\nrun + out\n'
        '【常用用法】\nrun out of time',
        fallbackLemma: 'run out',
      );

      expect(parsed.lemma, 'run out');
      expect(parsed.contextMeaning, '用完。');
      expect(parsed.morphology, 'run + out');
      expect(parsed.usage, 'run out of time');
    });

    test('首行不是元数据时保留为正文，并使用 fallback lemma', () {
      final parsed = parseExplanation(
        '这里解释了整段含义。\n第二行。',
        fallbackLemma: 'accounted for',
      );

      expect(parsed.lemma, 'accounted for');
      expect(parsed.contextMeaning, '这里解释了整段含义。\n第二行。');
    });

    test('只有其他节但没有语境释义节时仍按整段正文兜底', () {
      final parsed = parseExplanation(
        '词条原形：take on\n【常用用法】\ntake on a task',
        fallbackLemma: 'take on',
      );

      expect(parsed.contextMeaning, contains('take on a task'));
      expect(parsed.usage, 'take on a task');
    });

    test('没有语境释义节时整段正文作为语境释义', () {
      final parsed = parseExplanation(
        '词条原形：take on\n\n这里表示“承担”。',
        fallbackLemma: 'take on',
      );

      expect(parsed.contextMeaning, '这里表示“承担”。');
    });

    test('去掉代码围栏行', () {
      final parsed = parseExplanation(
        '```text\n词条原形：yield\n```\n'
        '【本句语境释义】\n产生。\n```',
        fallbackLemma: 'yield',
      );

      expect(parsed.lemma, 'yield');
      expect(parsed.contextMeaning, '产生。');
    });

    test('正文为空时抛出 FormatException', () {
      expect(
        () => parseExplanation('', fallbackLemma: 'word'),
        throwsFormatException,
      );
      expect(
        () => parseExplanation('词条原形：word\n', fallbackLemma: 'word'),
        throwsFormatException,
      );
    });

    test('语境释义节为空时抛出 FormatException', () {
      expect(
        () => parseExplanation(
          '词条原形：word\n【本句语境释义】\n【常用用法】\n用法',
          fallbackLemma: 'word',
        ),
        throwsFormatException,
      );
    });
  });

  group('parseExplanationPartial', () {
    test('未完成的首行元数据不进入正文', () {
      final parsed = parseExplanationPartial(
        '词条原形：acc',
        fallbackLemma: 'accounted for',
      );

      expect(parsed.lemma, 'acc');
      expect(parsed.contextMeaning, isEmpty);
    });

    test('未完成的 JSON 首行不进入正文', () {
      final parsed = parseExplanationPartial(
        '{"lemma":"acc',
        fallbackLemma: 'accounted for',
      );

      expect(parsed.lemma, 'acc');
      expect(parsed.contextMeaning, isEmpty);
    });

    test('部分值缺失时使用 fallback lemma', () {
      final parsed = parseExplanationPartial(
        '词条原形：\n【本句语境释义】\n本句',
        fallbackLemma: 'accounted for',
      );

      expect(parsed.lemma, 'accounted for');
      expect(parsed.contextMeaning, '本句');
    });

    test('节未闭合时返回已经到达的文本', () {
      final parsed = parseExplanationPartial(
        '词条原形：yield\n【本句语境释义】\n产生，',
        fallbackLemma: 'yield',
      );

      expect(parsed.contextMeaning, '产生，');
      expect(parsed.hasUsage, isFalse);
    });

    test('流式中未完成的节标题不进入正文', () {
      final parsed = parseExplanationPartial(
        '词条原形：yield\n【本句语境释义】\n产生。\n【构词方',
        fallbackLemma: 'yield',
      );

      expect(parsed.contextMeaning, '产生。');
      expect(parsed.morphology, isNull);
    });

    test('空内容返回空语境释义', () {
      final parsed = parseExplanationPartial('', fallbackLemma: 'word');

      expect(parsed.lemma, 'word');
      expect(parsed.contextMeaning, isEmpty);
    });
  });
}

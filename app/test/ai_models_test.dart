import 'package:flutter_test/flutter_test.dart';
import 'package:readingbook/domain/models.dart';

void main() {
  test('思考强度的 wireName 与 reasoningEffort', () {
    expect(ThinkingEffort.defaultEffort.wireName, 'default');
    expect(ThinkingEffort.defaultEffort.reasoningEffort, isNull);
    expect(ThinkingEffort.low.wireName, 'low');
    expect(ThinkingEffort.low.reasoningEffort, 'low');
    expect(ThinkingEffort.medium.reasoningEffort, 'medium');
    expect(ThinkingEffort.high.reasoningEffort, 'high');
    expect(ThinkingEffortWire.fromWire('high'), ThinkingEffort.high);
    expect(
      ThinkingEffortWire.fromWire('unknown'),
      ThinkingEffort.defaultEffort,
    );
    expect(ThinkingEffortWire.fromWire(null), ThinkingEffort.defaultEffort);
  });

  test('ExplanationKey 值相等并派生稳定 storageKey', () {
    const left = ExplanationKey(
      passageKey: '2024-A-T1',
      sentenceKey: '2024-A-T1-P01-S01',
      normalizedText: 'accounted for',
    );
    const right = ExplanationKey(
      passageKey: '2024-A-T1',
      sentenceKey: '2024-A-T1-P01-S01',
      normalizedText: 'accounted for',
    );
    const different = ExplanationKey(
      passageKey: '2024-A-T1',
      sentenceKey: '2024-A-T1-P01-S02',
      normalizedText: 'accounted for',
    );

    expect(left, right);
    expect(left.hashCode, right.hashCode);
    expect(left, isNot(different));
    expect(
      left.storageKey,
      '2024-A-T1\u00002024-A-T1-P01-S01\u0000accounted for',
    );
  });

  test('AI 方案 host 与释义可选字段判定', () {
    const config = AiConfig(
      id: 'c1',
      name: 'DeepSeek',
      baseUrl: 'https://api.deepseek.com/v1',
      model: 'deepseek-chat',
      thinkingEffort: ThinkingEffort.defaultEffort,
      isActive: true,
      createdAt: 1,
      updatedAt: 2,
    );
    expect(config.host, 'api.deepseek.com');

    const explanation = Explanation(
      id: 'e1',
      passageKey: '2024-A-T1',
      sentenceKey: '2024-A-T1-P01-S01',
      paragraphKey: '2024-A-T1-P01',
      selectedText: 'Accounted for',
      normalizedText: 'accounted for',
      lemma: 'account for',
      contextMeaning: '占（比例）',
      morphology: '  ',
      usage: null,
      reasoning: '推理',
      modelName: 'deepseek-chat',
      thinkingEffort: ThinkingEffort.defaultEffort,
      contentVersion: 'v1',
      createdAt: 1,
      updatedAt: 1,
    );
    expect(explanation.hasMorphology, isFalse);
    expect(explanation.hasUsage, isFalse);
    expect(explanation.hasReasoning, isTrue);
  });
}

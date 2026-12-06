import 'package:flutter_test/flutter_test.dart';
import 'package:readingbook/domain/models.dart';
import 'package:readingbook/questions/question_chat_prompt.dart';

import 'question_fixtures.dart';

void main() {
  test('讲题系统提示把原文放在题目之前', () {
    final prompt = buildQuestionChatSystemPrompt(
      content: contentFixture(),
      question: questionFixture(),
    );

    expect(prompt, startsWith('文章原文（段落编号）：'));
    expect(
      prompt.indexOf('[1] First paragraph about AI.'),
      lessThan(prompt.indexOf('题目：')),
    );
    expect(prompt, contains('答案：C'));
    expect(prompt, contains('资料解析正文。'));
    expect(prompt, contains('回答要求：'));
  });

  test('讲题消息只带最近 20 条历史', () {
    final history = List.generate(
      25,
      (index) => QuestionChatMessage(
        id: '$index',
        passageKey: '2024-A-T1',
        questionNumber: 21,
        role: index.isEven ? QuestionChatRole.user : QuestionChatRole.assistant,
        content: 'm$index',
        modelName: null,
        createdAt: index,
      ),
    );

    final messages = buildQuestionChatMessages(
      content: contentFixture(),
      question: questionFixture(),
      history: history,
      userMessage: '最后的问题',
    );

    expect(messages.first['role'], 'system');
    expect(messages, hasLength(22));
    expect(messages[1]['content'], 'm5');
    expect(messages[21]['role'], 'user');
    expect(messages[21]['content'], '最后的问题');
  });
}

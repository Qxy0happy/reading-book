import '../domain/models.dart';

const int questionChatHistoryLimit = 20;

String buildQuestionChatSystemPrompt({
  required PassageContent content,
  required Question question,
}) {
  final buffer = StringBuffer();
  buffer.writeln('文章原文（段落编号）：');
  for (final paragraph in content.paragraphs) {
    buffer.writeln('[${paragraph.ordinal}] ${paragraph.textEn}');
  }
  buffer.writeln();
  buffer.writeln('篇目：${content.passage.displayTitle}');
  buffer.writeln(
    '题目：${content.passage.year} 年英语（一） ${content.passage.label} '
    '第 ${question.number} 题',
  );
  buffer.writeln('题干：${question.stemEn}');
  for (final option in question.options) {
    buffer.writeln('${option.key}. ${option.textEn}');
  }
  buffer.writeln('答案：${question.answerKey}');
  final explanation = question.explanation?.trim();
  if (explanation != null && explanation.isNotEmpty) {
    buffer.writeln();
    buffer.writeln('资料解析：');
    buffer.writeln(explanation);
  }
  buffer.writeln();
  buffer.writeln('回答要求：');
  buffer.writeln(
    '你是考研英语阅读理解的讲题助手。请只依据上面的文章原文和题目资料回答，'
    '全部使用中文。',
  );
  buffer.writeln(
    '用纯文本分段，不要使用 Markdown 标记；先给结论，再给原文依据；'
    '引用段落编号；不编造原文没有的信息；资料解析与原文冲突时以原文为准。',
  );
  return buffer.toString().trim();
}

List<Map<String, String>> buildQuestionChatMessages({
  required PassageContent content,
  required Question question,
  required List<QuestionChatMessage> history,
  required String userMessage,
}) {
  final messages = <Map<String, String>>[
    {
      'role': 'system',
      'content': buildQuestionChatSystemPrompt(
        content: content,
        question: question,
      ),
    },
  ];
  final start = history.length > questionChatHistoryLimit
      ? history.length - questionChatHistoryLimit
      : 0;
  for (final message in history.skip(start)) {
    messages.add({
      'role': message.isUser ? 'user' : 'assistant',
      'content': message.content,
    });
  }
  messages.add({'role': 'user', 'content': userMessage});
  return messages;
}

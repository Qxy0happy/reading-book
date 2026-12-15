import 'package:flutter_test/flutter_test.dart';
import 'package:readingbook/ai/ai_request.dart';
import 'package:readingbook/domain/models.dart';
import 'package:readingbook/questions/question_chat_controller.dart';

import 'fakes.dart';
import 'question_fixtures.dart';

QuestionChatController _controller({
  required FakeQuestionChatRepository chat,
  required FakeAiGateway gateway,
  FakeAiConfigRepository? config,
}) => QuestionChatController(
  content: contentFixture(),
  question: questionFixture(),
  chatRepository: chat,
  aiRequest: AiRequestRunner(
    aiConfigRepository:
        config ?? FakeAiConfigRepository(active: testActiveAiConfig()),
    gateway: gateway,
  ),
);

void main() {
  test('发送时把原文放最前并保存回答', () async {
    final chat = FakeQuestionChatRepository();
    final gateway = FakeAiGateway();
    final controller = _controller(chat: chat, gateway: gateway);
    addTearDown(controller.dispose);

    await controller.load();
    await pumpEventQueue();
    expect(controller.hasUsableConfig, isTrue);
    expect(controller.configChecked, isTrue);

    await controller.send('为什么选 C？');
    await pumpEventQueue();

    expect(chat.messages, hasLength(1));
    expect(chat.messages.single.role, QuestionChatRole.user);
    final request = gateway.chatRequests.single;
    expect(request.first['role'], 'system');
    expect(request.first['content'], startsWith('文章原文（段落编号）：'));
    expect(request.last['role'], 'user');
    expect(request.last['content'], '为什么选 C？');

    gateway.lastStream.add(const AiContentDelta('因为原文第 2 段…'));
    gateway.lastStream.add(
      const AiStreamCompleted(
        content: '因为原文第 2 段…',
        reasoning: '',
        modelName: 'fake-model',
        reasoningDuration: Duration.zero,
      ),
    );
    await pumpEventQueue();

    expect(controller.isStreaming, isFalse);
    expect(controller.streamingText, isEmpty);
    expect(chat.messages, hasLength(2));
    expect(chat.messages.last.role, QuestionChatRole.assistant);
    expect(chat.messages.last.content, '因为原文第 2 段…');
    expect(chat.messages.last.modelName, 'fake-model');
  });

  test('没有可用方案时不写用户消息、不发起请求', () async {
    final chat = FakeQuestionChatRepository();
    final gateway = FakeAiGateway();
    final controller = _controller(
      chat: chat,
      gateway: gateway,
      config: FakeAiConfigRepository(active: null),
    );
    addTearDown(controller.dispose);

    await controller.load();
    await pumpEventQueue();
    await controller.send('问题');
    await pumpEventQueue();

    expect(controller.errorMessage, contains('没有可用的 API'));
    expect(chat.messages, isEmpty);
    expect(gateway.chatRequests, isEmpty);
  });

  test('停止后不保存半截回答', () async {
    final chat = FakeQuestionChatRepository();
    final gateway = FakeAiGateway();
    final controller = _controller(chat: chat, gateway: gateway);
    addTearDown(controller.dispose);

    await controller.load();
    await controller.send('问题');
    await pumpEventQueue();
    gateway.lastStream.add(const AiContentDelta('半句'));
    await pumpEventQueue();
    expect(controller.streamingText, '半句');

    controller.stop();
    await pumpEventQueue();

    expect(controller.isStreaming, isFalse);
    expect(controller.streamingText, isEmpty);
    expect(chat.messages, hasLength(1));
    expect(gateway.cancelled, isTrue);
  });

  test('清空会删除该题的全部记录', () async {
    final chat = FakeQuestionChatRepository();
    final gateway = FakeAiGateway();
    final controller = _controller(chat: chat, gateway: gateway);
    addTearDown(controller.dispose);

    await controller.load();
    await controller.send('问题');
    await pumpEventQueue();
    gateway.lastStream.add(
      const AiStreamCompleted(
        content: '回答',
        reasoning: '',
        modelName: 'fake-model',
        reasoningDuration: Duration.zero,
      ),
    );
    await pumpEventQueue();
    expect(chat.messages, hasLength(2));

    await controller.clear();
    await pumpEventQueue();

    expect(controller.messages, isEmpty);
    expect(chat.messages, isEmpty);
  });
}

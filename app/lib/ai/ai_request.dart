import 'dart:async';

import '../data/ai/secret_store.dart';
import '../domain/models.dart';
import '../domain/repositories.dart';
import 'ai_gateway.dart';
import 'ai_protocol.dart';

export 'ai_gateway.dart'
    show AiContentDelta, AiReasoningDelta, AiStreamCompleted, AiStreamEvent;

sealed class AiConfigResolution {
  const AiConfigResolution();

  /// 可直接展示给用户的失败原因；就绪或缺少方案时返回 null。
  String? get failureMessage => switch (this) {
    AiConfigReady() || AiConfigMissing() => null,
    AiConfigSecureStorageUnavailable(:final message) => '无法访问系统安全存储：$message',
    AiConfigLoadFailed(:final message) => '无法读取 API 方案：$message',
  };

  /// 供配置检查显示的原始错误详情；就绪或缺少方案时返回 null。
  String? get configError => switch (this) {
    AiConfigReady() || AiConfigMissing() => null,
    AiConfigSecureStorageUnavailable(:final message) => message,
    AiConfigLoadFailed(:final message) => message,
  };
}

final class AiConfigReady extends AiConfigResolution {
  const AiConfigReady(this.active);

  final ActiveAiConfig active;
}

final class AiConfigMissing extends AiConfigResolution {
  const AiConfigMissing();
}

final class AiConfigSecureStorageUnavailable extends AiConfigResolution {
  const AiConfigSecureStorageUnavailable(this.message);

  final String message;
}

final class AiConfigLoadFailed extends AiConfigResolution {
  const AiConfigLoadFailed(this.message);

  final String message;
}

sealed class AiRequest {
  const AiRequest();
}

final class AiExplanationRequest extends AiRequest {
  const AiExplanationRequest({
    required this.query,
    required this.sentence,
    required this.paragraph,
    required this.sentenceTranslation,
  });

  final String query;
  final String sentence;
  final String paragraph;
  final String? sentenceTranslation;
}

final class AiChatRequest extends AiRequest {
  AiChatRequest({required List<Map<String, String>> messages, this.maxTokens})
    : messages = List<Map<String, String>>.unmodifiable(messages);

  final List<Map<String, String>> messages;
  final int? maxTokens;
}

class AiRequestListener {
  const AiRequestListener({
    required this.onEvent,
    required this.onError,
    required this.onDone,
  });

  final void Function(AiStreamEvent event) onEvent;
  final void Function(String message) onError;
  final void Function() onDone;
}

class AiRequestHandle {
  AiRequestHandle._(this._subscription);

  StreamSubscription<AiStreamEvent>? _subscription;

  Future<void> cancel() {
    final subscription = _subscription;
    _subscription = null;
    return subscription?.cancel() ?? Future<void>.value();
  }
}

class AiRequestRunner {
  AiRequestRunner({required this.aiConfigRepository, required this.gateway});

  final AiConfigRepository aiConfigRepository;
  final AiGateway gateway;

  Future<AiConfigResolution> resolveConfig() async {
    try {
      final active = await aiConfigRepository.loadActive();
      return active == null ? const AiConfigMissing() : AiConfigReady(active);
    } on SecretStoreException catch (error) {
      return AiConfigSecureStorageUnavailable(error.message);
    } catch (error) {
      return AiConfigLoadFailed('$error');
    }
  }

  AiRequestHandle start({
    required ActiveAiConfig active,
    required AiRequest request,
    required AiRequestListener listener,
  }) {
    try {
      final stream = switch (request) {
        AiExplanationRequest() => gateway.streamExplanation(
          baseUrl: active.config.baseUrl,
          apiKey: active.apiKey,
          model: active.config.model,
          thinkingEffort: active.config.thinkingEffort,
          query: request.query,
          sentence: request.sentence,
          paragraph: request.paragraph,
          sentenceTranslation: request.sentenceTranslation,
        ),
        AiChatRequest() => gateway.streamChat(
          baseUrl: active.config.baseUrl,
          apiKey: active.apiKey,
          model: active.config.model,
          thinkingEffort: active.config.thinkingEffort,
          messages: request.messages,
          maxTokens: request.maxTokens,
        ),
      };
      final subscription = stream.listen(
        listener.onEvent,
        onError: (Object error, StackTrace stackTrace) {
          listener.onError(_messageFor(error));
        },
        onDone: listener.onDone,
        cancelOnError: true,
      );
      return AiRequestHandle._(subscription);
    } catch (error) {
      listener.onError(_messageFor(error));
      return AiRequestHandle._(null);
    }
  }

  static String _messageFor(Object error) {
    if (error is AiException) return error.userMessage;
    return '请求失败：$error';
  }
}

import '../domain/models.dart';

enum VocabularyEntryState {
  valid,
  contentUpdated,
  cacheMissing;

  bool get isValid => this == VocabularyEntryState.valid;

  String? get staleLabel => switch (this) {
    VocabularyEntryState.valid => null,
    VocabularyEntryState.contentUpdated => '内容已更新',
    VocabularyEntryState.cacheMissing => '缓存已失效',
  };
}

/// 失效生词判定优先级：
/// ① 条目版本落后 → 内容已更新；② 缓存缺失 → 缓存已失效；
/// ③ 缓存版本落后 → 内容已更新；④ 有效。
VocabularyEntryState classifyVocabularyEntryState({
  required VocabularyEntry entry,
  required Explanation? cached,
  required String contentVersion,
}) {
  if (entry.contentVersion != contentVersion) {
    return VocabularyEntryState.contentUpdated;
  }
  if (cached == null) {
    return VocabularyEntryState.cacheMissing;
  }
  if (cached.contentVersion != contentVersion) {
    return VocabularyEntryState.contentUpdated;
  }
  return VocabularyEntryState.valid;
}

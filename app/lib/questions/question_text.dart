String collapseExplanation(String text) {
  const limit = 600;
  if (text.length <= limit) return text;
  final newline = text.lastIndexOf('\n', limit);
  final end = newline > limit ~/ 2 ? newline : limit;
  return '${text.substring(0, end).trimRight()}\n…';
}

String questionExplanationSourceLabel(String? source) => switch (source) {
  'zhutijiexi' => '逐题细解',
  'huangpishu' => '黄皮书',
  _ => '资料',
};

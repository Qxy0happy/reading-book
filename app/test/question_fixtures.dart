import 'package:readingbook/domain/models.dart';

const testAiConfig = AiConfig(
  id: 'fake',
  name: 'Fake',
  baseUrl: 'https://api.example.com',
  model: 'fake-model',
  thinkingEffort: ThinkingEffort.defaultEffort,
  isActive: true,
  createdAt: 1,
  updatedAt: 1,
);

ActiveAiConfig testActiveAiConfig() =>
    const ActiveAiConfig(config: testAiConfig, apiKey: 'sk-test');

Question questionFixture({
  int number = 21,
  String? explanation = '资料解析正文。',
  String answerKey = 'C',
}) => Question(
  number: number,
  stemEn: 'What is the main idea?',
  options: const [
    QuestionOption(key: 'A', ordinal: 1, textEn: 'Art.'),
    QuestionOption(key: 'B', ordinal: 2, textEn: 'Science.'),
    QuestionOption(key: 'C', ordinal: 3, textEn: 'Preservation.'),
    QuestionOption(key: 'D', ordinal: 4, textEn: 'History.'),
  ],
  answerKey: answerKey,
  explanation: explanation,
  explanationSource: 'zhutijiexi',
);

PassageContent contentFixture({List<Question>? questions}) => PassageContent(
  passage: const Passage(
    key: '2024-A-T1',
    year: 2024,
    part: 'A',
    textNo: 1,
    titleZh: '测试文章',
    titleEn: null,
    sourceNote: null,
    wordCount: 10,
    partBType: null,
    displayOrder: 1,
  ),
  paragraphs: const [
    Paragraph(
      key: '2024-A-T1-P01',
      ordinal: 1,
      label: null,
      headingEn: null,
      headingZh: null,
      speaker: null,
      textEn: 'First paragraph about AI.',
      textZh: '第一段。',
      translationSource: 'huangpishu',
      translationStatus: 'source',
    ),
    Paragraph(
      key: '2024-A-T1-P02',
      ordinal: 2,
      label: null,
      headingEn: null,
      headingZh: null,
      speaker: null,
      textEn: 'Second paragraph about art.',
      textZh: '第二段。',
      translationSource: 'huangpishu',
      translationStatus: 'source',
    ),
  ],
  sentencesByParagraph: const {},
  gaps: const [],
  options: const [],
  questions: questions ?? [questionFixture()],
);

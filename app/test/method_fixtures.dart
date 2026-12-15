import 'package:readingbook/domain/models.dart';

MethodModule methodModuleFixture({
  String key = 'reading',
  String title = '阅读',
  String subtitle = '王无术考研英语阅读：一图流与套路二',
  String tagline = '一图流：先问能不能定位，再按四层比对选项。',
  int displayOrder = 3,
}) => MethodModule(
  key: key,
  title: title,
  subtitle: subtitle,
  tagline: tagline,
  author: '王无术',
  sourceNote: '来源：3 个视频转写',
  sourceList: '- 示例来源视频',
  scopeNote: '范围与限制正文。',
  displayOrder: displayOrder,
);

List<MethodModule> methodModulesFixture() => [
  methodModuleFixture(
    key: 'planning',
    title: '规划',
    subtitle: '0 基础考研极限规划思路',
    tagline: '用 100/42 小时预算决定先做什么、真题刷几遍。',
    displayOrder: 1,
  ),
  methodModuleFixture(
    key: 'vocab',
    title: '词汇',
    subtitle: '考研英语《救你命300》：王无术词表设计与背诵法',
    tagline: '选对词表，按三秒原则集中背词。',
    displayOrder: 2,
  ),
  methodModuleFixture(displayOrder: 3),
  methodModuleFixture(
    key: 'cloze',
    title: '完形',
    subtitle: '王无术：考研完形三大对应与 2026 真题拆解',
    tagline: '三大对应：找不到对应就不做。',
    displayOrder: 4,
  ),
  methodModuleFixture(
    key: 'writing',
    title: '写作',
    subtitle: '王无术考研英语写作：极简流氓模板与考场流程',
    tagline: '模板 90% + 抄题干，理由外壳只填主题词。',
    displayOrder: 5,
  ),
];

DecisionWizard decisionWizardFixture() => const DecisionWizard(
  prompt: '这道题现在是什么情况？',
  options: [
    WizardOption(
      ordinal: 1,
      label: '能定位，定位句能回答题干',
      resultTitle: '进入四层选项比对',
      resultBody: '先不看选项，确认定位句能回答问题。',
    ),
    WizardOption(
      ordinal: 2,
      label: '能定位，但定位句不能回答题干',
      resultTitle: '弃句，向下读',
      resultBody: '继续向下读，读下一句再判断。',
    ),
  ],
);

MethodModuleDetail methodModuleDetailFixture(MethodModule module) =>
    MethodModuleDetail(
      module: module,
      core: MethodDocument(
        kind: MethodDocumentKind.core,
        key: 'core',
        title: '核心框架',
        summary: '',
        ordinal: 0,
        markdown: '### 核心框架\n\n${module.title}的核心框架正文。',
      ),
      chapters: [
        MethodDocument(
          kind: MethodDocumentKind.chapter,
          key: 'ch01',
          title: '${module.title}第一章',
          summary: '第一章摘要',
          ordinal: 1,
          markdown: '第一章正文。',
        ),
        MethodDocument(
          kind: MethodDocumentKind.chapter,
          key: 'ch02',
          title: '${module.title}第二章',
          summary: '第二章摘要',
          ordinal: 2,
          markdown: '第二章正文。',
        ),
      ],
      cheatsheet: const MethodDocument(
        kind: MethodDocumentKind.cheatsheet,
        key: 'cheatsheet',
        title: '速查',
        summary: '',
        ordinal: 1,
        markdown: '速查正文。',
      ),
      glossary: const MethodDocument(
        kind: MethodDocumentKind.glossary,
        key: 'glossary',
        title: '术语',
        summary: '',
        ordinal: 1,
        markdown: '术语正文。',
      ),
      patterns: const MethodDocument(
        kind: MethodDocumentKind.patterns,
        key: 'patterns',
        title: '技法',
        summary: '',
        ordinal: 1,
        markdown: '技法正文。',
      ),
      wizard: decisionWizardFixture(),
    );

Map<String, MethodModuleDetail> methodDetailsFixture() => {
  for (final module in methodModulesFixture())
    module.key: methodModuleDetailFixture(module),
};

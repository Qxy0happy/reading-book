import 'package:drift/drift.dart';

import '../../domain/models.dart';
import '../../domain/repositories.dart';
import 'content_database.dart' as content_db;

class DriftContentRepository implements ContentRepository {
  DriftContentRepository(this._db);

  final content_db.ContentDatabase _db;

  @override
  Future<List<Paper>> listPapers() async {
    final rows = await (_db.select(
      _db.paper,
    )..orderBy([(table) => OrderingTerm.asc(table.year)])).get();
    return rows
        .map((row) => Paper(year: row.year, code: row.code, title: row.title))
        .toList(growable: false);
  }

  @override
  Future<List<PassageSummary>> listPassages() async {
    final query =
        _db.select(_db.passage).join([
          innerJoin(_db.paper, _db.paper.id.equalsExp(_db.passage.paperId)),
        ])..orderBy([
          OrderingTerm.asc(_db.paper.year),
          OrderingTerm.asc(_db.passage.displayOrder),
        ]);
    final rows = await query.get();
    return rows
        .map((row) {
          final passage = row.readTable(_db.passage);
          final paper = row.readTable(_db.paper);
          return PassageSummary(
            key: passage.key,
            year: paper.year,
            part: passage.part,
            textNo: passage.textNo,
            titleZh: passage.titleZh,
            titleEn: passage.titleEn,
            wordCount: passage.wordCount,
            partBType: passage.partBType,
            displayOrder: passage.displayOrder,
          );
        })
        .toList(growable: false);
  }

  @override
  Future<PassageContent> loadPassage(String passageKey) async {
    final passageRow = await (_db.select(
      _db.passage,
    )..where((table) => table.key.equals(passageKey))).getSingleOrNull();
    if (passageRow == null) {
      throw StateError('passage not found: $passageKey');
    }
    final paperRow = await (_db.select(
      _db.paper,
    )..where((table) => table.id.equals(passageRow.paperId))).getSingle();

    final paragraphRows =
        await (_db.select(_db.paragraph)
              ..where((table) => table.passageId.equals(passageRow.id))
              ..orderBy([(table) => OrderingTerm.asc(table.ordinal)]))
            .get();

    final paragraphKeyById = {
      for (final paragraph in paragraphRows) paragraph.id: paragraph.key,
    };
    final sentenceRows = paragraphRows.isEmpty
        ? <content_db.ContentSentenceRow>[]
        : await (_db.select(_db.sentence)
                ..where(
                  (table) =>
                      table.paragraphId.isIn(paragraphRows.map((p) => p.id)),
                )
                ..orderBy([
                  (table) => OrderingTerm.asc(table.paragraphId),
                  (table) => OrderingTerm.asc(table.ordinal),
                ]))
              .get();

    final sentencesByParagraph = <String, List<Sentence>>{};
    for (final row in sentenceRows) {
      final paragraphKey = paragraphKeyById[row.paragraphId];
      if (paragraphKey == null) continue;
      sentencesByParagraph
          .putIfAbsent(paragraphKey, () => [])
          .add(
            Sentence(
              key: row.key,
              ordinal: row.ordinal,
              textEn: row.textEn,
              textZh: row.textZh,
              examNo: row.examNo,
            ),
          );
    }

    final gapRows = await (_db.select(
      _db.gap,
    )..where((table) => table.passageId.equals(passageRow.id))).get();
    final optionRows =
        await (_db.select(_db.partBOption)
              ..where((table) => table.passageId.equals(passageRow.id))
              ..orderBy([(table) => OrderingTerm.asc(table.ordinal)]))
            .get();

    final questionRows =
        await (_db.select(_db.question)
              ..where((table) => table.passageId.equals(passageRow.id))
              ..orderBy([(table) => OrderingTerm.asc(table.number)]))
            .get();
    final questionIds = questionRows.map((row) => row.id).toList();
    final questionOptionRows = questionIds.isEmpty
        ? <content_db.ContentQuestionOptionRow>[]
        : await (_db.select(_db.questionOption)
                ..where((table) => table.questionId.isIn(questionIds))
                ..orderBy([
                  (table) => OrderingTerm.asc(table.questionId),
                  (table) => OrderingTerm.asc(table.ordinal),
                ]))
              .get();
    final optionsByQuestion = <int, List<QuestionOption>>{};
    for (final row in questionOptionRows) {
      optionsByQuestion
          .putIfAbsent(row.questionId, () => [])
          .add(
            QuestionOption(
              key: row.optionKey,
              ordinal: row.ordinal,
              textEn: row.textEn,
            ),
          );
    }
    final questions = questionRows
        .map(
          (row) => Question(
            number: row.number,
            stemEn: row.stemEn,
            options: optionsByQuestion[row.id] ?? const [],
            answerKey: row.answerKey,
            explanation: row.explanation,
            explanationSource: row.explanationSource,
          ),
        )
        .toList(growable: false);

    return PassageContent(
      questions: questions,
      passage: Passage(
        key: passageRow.key,
        year: paperRow.year,
        part: passageRow.part,
        textNo: passageRow.textNo,
        titleZh: passageRow.titleZh,
        titleEn: passageRow.titleEn,
        sourceNote: passageRow.sourceNote,
        wordCount: passageRow.wordCount,
        partBType: passageRow.partBType,
        displayOrder: passageRow.displayOrder,
      ),
      paragraphs: paragraphRows
          .map(
            (row) => Paragraph(
              key: row.key,
              ordinal: row.ordinal,
              label: row.label,
              headingEn: row.headingEn,
              headingZh: row.headingZh,
              speaker: row.speaker,
              textEn: row.textEn,
              textZh: row.textZh,
              translationSource: row.translationSource,
              translationStatus: row.translationStatus,
            ),
          )
          .toList(growable: false),
      sentencesByParagraph: sentencesByParagraph,
      gaps: gapRows
          .map(
            (row) => Gap(
              gapNo: row.gapNo,
              afterParagraphOrdinal: row.afterParagraphOrdinal,
              afterSentenceOrdinal: row.afterSentenceOrdinal,
            ),
          )
          .toList(growable: false),
      options: optionRows
          .map(
            (row) => PartBOption(
              optionKey: row.optionKey,
              ordinal: row.ordinal,
              textEn: row.textEn,
              textZh: row.textZh,
            ),
          )
          .toList(growable: false),
    );
  }

  @override
  Future<List<MethodModule>> listMethodModules() async {
    final rows = await (_db.select(
      _db.methodModule,
    )..orderBy([(table) => OrderingTerm.asc(table.displayOrder)])).get();
    return rows
        .map(
          (row) => MethodModule(
            key: row.key,
            title: row.title,
            subtitle: row.subtitle,
            tagline: row.tagline,
            author: row.author,
            sourceNote: row.sourceNote,
            sourceList: row.sourceList,
            scopeNote: row.scopeNote,
            displayOrder: row.displayOrder,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<MethodModuleDetail> loadMethodModule(String moduleKey) async {
    final moduleRow = await _findMethodModule(moduleKey);
    final documentRows = await (_db.select(
      _db.methodDocument,
    )..where((table) => table.moduleId.equals(moduleRow.id))).get();
    final byKind = <String, List<MethodDocument>>{};
    for (final row in documentRows) {
      final document = MethodDocument(
        kind: methodDocumentKindFromWire(row.kind),
        key: row.key,
        title: row.title,
        summary: row.summary,
        ordinal: row.ordinal,
        markdown: row.markdown,
      );
      byKind.putIfAbsent(row.kind, () => []).add(document);
    }
    for (final documents in byKind.values) {
      documents.sort((a, b) => a.ordinal.compareTo(b.ordinal));
    }
    MethodDocument single(String kind) {
      final documents = byKind[kind] ?? const <MethodDocument>[];
      if (documents.length != 1) {
        throw StateError(
          '$moduleKey: expected one $kind document, got ${documents.length}',
        );
      }
      return documents.single;
    }

    return MethodModuleDetail(
      module: _methodModuleFromRow(moduleRow),
      core: single('core'),
      chapters: List.unmodifiable(
        byKind['chapter'] ?? const <MethodDocument>[],
      ),
      cheatsheet: single('cheatsheet'),
      glossary: single('glossary'),
      patterns: single('patterns'),
      wizard: await _loadWizard(moduleRow.id, moduleKey),
    );
  }

  @override
  Future<DecisionWizard> loadDecisionWizard(String moduleKey) async {
    final moduleRow = await _findMethodModule(moduleKey);
    return _loadWizard(moduleRow.id, moduleKey);
  }

  Future<content_db.ContentMethodModuleRow> _findMethodModule(
    String moduleKey,
  ) async {
    final row = await (_db.select(
      _db.methodModule,
    )..where((table) => table.key.equals(moduleKey))).getSingleOrNull();
    if (row == null) {
      throw StateError('method module not found: $moduleKey');
    }
    return row;
  }

  MethodModule _methodModuleFromRow(content_db.ContentMethodModuleRow row) =>
      MethodModule(
        key: row.key,
        title: row.title,
        subtitle: row.subtitle,
        tagline: row.tagline,
        author: row.author,
        sourceNote: row.sourceNote,
        sourceList: row.sourceList,
        scopeNote: row.scopeNote,
        displayOrder: row.displayOrder,
      );

  Future<DecisionWizard> _loadWizard(int moduleId, String moduleKey) async {
    final wizardRow = await (_db.select(
      _db.decisionWizard,
    )..where((table) => table.moduleId.equals(moduleId))).getSingleOrNull();
    if (wizardRow == null) {
      throw StateError('$moduleKey: decision wizard not found');
    }
    final optionRows =
        await (_db.select(_db.wizardOption)
              ..where((table) => table.wizardId.equals(wizardRow.id))
              ..orderBy([(table) => OrderingTerm.asc(table.ordinal)]))
            .get();
    return DecisionWizard(
      prompt: wizardRow.prompt,
      options: optionRows
          .map(
            (row) => WizardOption(
              ordinal: row.ordinal,
              label: row.label,
              resultTitle: row.resultTitle,
              resultBody: row.resultBody,
            ),
          )
          .toList(growable: false),
    );
  }

  Future<void> close() => _db.close();

  @override
  Future<String> readContentVersion() async {
    final row = await (_db.select(
      _db.meta,
    )..where((table) => table.key.equals('content_version'))).getSingleOrNull();
    return row?.value ?? '';
  }
}

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'progress_database.dart';

// ignore_for_file: type=lint
class $BookmarkTableTable extends BookmarkTable
    with TableInfo<$BookmarkTableTable, BookmarkRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BookmarkTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _passageKeyMeta = const VerificationMeta(
    'passageKey',
  );
  @override
  late final GeneratedColumn<String> passageKey = GeneratedColumn<String>(
    'passage_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _paragraphKeyMeta = const VerificationMeta(
    'paragraphKey',
  );
  @override
  late final GeneratedColumn<String> paragraphKey = GeneratedColumn<String>(
    'paragraph_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    passageKey,
    paragraphKey,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bookmark';
  @override
  VerificationContext validateIntegrity(
    Insertable<BookmarkRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('passage_key')) {
      context.handle(
        _passageKeyMeta,
        passageKey.isAcceptableOrUnknown(data['passage_key']!, _passageKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_passageKeyMeta);
    }
    if (data.containsKey('paragraph_key')) {
      context.handle(
        _paragraphKeyMeta,
        paragraphKey.isAcceptableOrUnknown(
          data['paragraph_key']!,
          _paragraphKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_paragraphKeyMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {paragraphKey},
  ];
  @override
  BookmarkRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BookmarkRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      passageKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}passage_key'],
      )!,
      paragraphKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}paragraph_key'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $BookmarkTableTable createAlias(String alias) {
    return $BookmarkTableTable(attachedDatabase, alias);
  }
}

class BookmarkRow extends DataClass implements Insertable<BookmarkRow> {
  final int id;
  final String passageKey;
  final String paragraphKey;
  final int createdAt;
  const BookmarkRow({
    required this.id,
    required this.passageKey,
    required this.paragraphKey,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['passage_key'] = Variable<String>(passageKey);
    map['paragraph_key'] = Variable<String>(paragraphKey);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  BookmarkTableCompanion toCompanion(bool nullToAbsent) {
    return BookmarkTableCompanion(
      id: Value(id),
      passageKey: Value(passageKey),
      paragraphKey: Value(paragraphKey),
      createdAt: Value(createdAt),
    );
  }

  factory BookmarkRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BookmarkRow(
      id: serializer.fromJson<int>(json['id']),
      passageKey: serializer.fromJson<String>(json['passageKey']),
      paragraphKey: serializer.fromJson<String>(json['paragraphKey']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'passageKey': serializer.toJson<String>(passageKey),
      'paragraphKey': serializer.toJson<String>(paragraphKey),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  BookmarkRow copyWith({
    int? id,
    String? passageKey,
    String? paragraphKey,
    int? createdAt,
  }) => BookmarkRow(
    id: id ?? this.id,
    passageKey: passageKey ?? this.passageKey,
    paragraphKey: paragraphKey ?? this.paragraphKey,
    createdAt: createdAt ?? this.createdAt,
  );
  BookmarkRow copyWithCompanion(BookmarkTableCompanion data) {
    return BookmarkRow(
      id: data.id.present ? data.id.value : this.id,
      passageKey: data.passageKey.present
          ? data.passageKey.value
          : this.passageKey,
      paragraphKey: data.paragraphKey.present
          ? data.paragraphKey.value
          : this.paragraphKey,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BookmarkRow(')
          ..write('id: $id, ')
          ..write('passageKey: $passageKey, ')
          ..write('paragraphKey: $paragraphKey, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, passageKey, paragraphKey, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BookmarkRow &&
          other.id == this.id &&
          other.passageKey == this.passageKey &&
          other.paragraphKey == this.paragraphKey &&
          other.createdAt == this.createdAt);
}

class BookmarkTableCompanion extends UpdateCompanion<BookmarkRow> {
  final Value<int> id;
  final Value<String> passageKey;
  final Value<String> paragraphKey;
  final Value<int> createdAt;
  const BookmarkTableCompanion({
    this.id = const Value.absent(),
    this.passageKey = const Value.absent(),
    this.paragraphKey = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  BookmarkTableCompanion.insert({
    this.id = const Value.absent(),
    required String passageKey,
    required String paragraphKey,
    required int createdAt,
  }) : passageKey = Value(passageKey),
       paragraphKey = Value(paragraphKey),
       createdAt = Value(createdAt);
  static Insertable<BookmarkRow> custom({
    Expression<int>? id,
    Expression<String>? passageKey,
    Expression<String>? paragraphKey,
    Expression<int>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (passageKey != null) 'passage_key': passageKey,
      if (paragraphKey != null) 'paragraph_key': paragraphKey,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  BookmarkTableCompanion copyWith({
    Value<int>? id,
    Value<String>? passageKey,
    Value<String>? paragraphKey,
    Value<int>? createdAt,
  }) {
    return BookmarkTableCompanion(
      id: id ?? this.id,
      passageKey: passageKey ?? this.passageKey,
      paragraphKey: paragraphKey ?? this.paragraphKey,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (passageKey.present) {
      map['passage_key'] = Variable<String>(passageKey.value);
    }
    if (paragraphKey.present) {
      map['paragraph_key'] = Variable<String>(paragraphKey.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BookmarkTableCompanion(')
          ..write('id: $id, ')
          ..write('passageKey: $passageKey, ')
          ..write('paragraphKey: $paragraphKey, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $ReadingProgressTableTable extends ReadingProgressTable
    with TableInfo<$ReadingProgressTableTable, ReadingProgressRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReadingProgressTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _passageKeyMeta = const VerificationMeta(
    'passageKey',
  );
  @override
  late final GeneratedColumn<String> passageKey = GeneratedColumn<String>(
    'passage_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastParagraphKeyMeta = const VerificationMeta(
    'lastParagraphKey',
  );
  @override
  late final GeneratedColumn<String> lastParagraphKey = GeneratedColumn<String>(
    'last_paragraph_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastSentenceKeyMeta = const VerificationMeta(
    'lastSentenceKey',
  );
  @override
  late final GeneratedColumn<String> lastSentenceKey = GeneratedColumn<String>(
    'last_sentence_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isReadMeta = const VerificationMeta('isRead');
  @override
  late final GeneratedColumn<bool> isRead = GeneratedColumn<bool>(
    'is_read',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_read" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    passageKey,
    lastParagraphKey,
    lastSentenceKey,
    isRead,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reading_progress';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReadingProgressRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('passage_key')) {
      context.handle(
        _passageKeyMeta,
        passageKey.isAcceptableOrUnknown(data['passage_key']!, _passageKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_passageKeyMeta);
    }
    if (data.containsKey('last_paragraph_key')) {
      context.handle(
        _lastParagraphKeyMeta,
        lastParagraphKey.isAcceptableOrUnknown(
          data['last_paragraph_key']!,
          _lastParagraphKeyMeta,
        ),
      );
    }
    if (data.containsKey('last_sentence_key')) {
      context.handle(
        _lastSentenceKeyMeta,
        lastSentenceKey.isAcceptableOrUnknown(
          data['last_sentence_key']!,
          _lastSentenceKeyMeta,
        ),
      );
    }
    if (data.containsKey('is_read')) {
      context.handle(
        _isReadMeta,
        isRead.isAcceptableOrUnknown(data['is_read']!, _isReadMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {passageKey};
  @override
  ReadingProgressRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReadingProgressRow(
      passageKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}passage_key'],
      )!,
      lastParagraphKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_paragraph_key'],
      ),
      lastSentenceKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_sentence_key'],
      ),
      isRead: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_read'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ReadingProgressTableTable createAlias(String alias) {
    return $ReadingProgressTableTable(attachedDatabase, alias);
  }
}

class ReadingProgressRow extends DataClass
    implements Insertable<ReadingProgressRow> {
  final String passageKey;
  final String? lastParagraphKey;
  final String? lastSentenceKey;
  final bool isRead;
  final int updatedAt;
  const ReadingProgressRow({
    required this.passageKey,
    this.lastParagraphKey,
    this.lastSentenceKey,
    required this.isRead,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['passage_key'] = Variable<String>(passageKey);
    if (!nullToAbsent || lastParagraphKey != null) {
      map['last_paragraph_key'] = Variable<String>(lastParagraphKey);
    }
    if (!nullToAbsent || lastSentenceKey != null) {
      map['last_sentence_key'] = Variable<String>(lastSentenceKey);
    }
    map['is_read'] = Variable<bool>(isRead);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  ReadingProgressTableCompanion toCompanion(bool nullToAbsent) {
    return ReadingProgressTableCompanion(
      passageKey: Value(passageKey),
      lastParagraphKey: lastParagraphKey == null && nullToAbsent
          ? const Value.absent()
          : Value(lastParagraphKey),
      lastSentenceKey: lastSentenceKey == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSentenceKey),
      isRead: Value(isRead),
      updatedAt: Value(updatedAt),
    );
  }

  factory ReadingProgressRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReadingProgressRow(
      passageKey: serializer.fromJson<String>(json['passageKey']),
      lastParagraphKey: serializer.fromJson<String?>(json['lastParagraphKey']),
      lastSentenceKey: serializer.fromJson<String?>(json['lastSentenceKey']),
      isRead: serializer.fromJson<bool>(json['isRead']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'passageKey': serializer.toJson<String>(passageKey),
      'lastParagraphKey': serializer.toJson<String?>(lastParagraphKey),
      'lastSentenceKey': serializer.toJson<String?>(lastSentenceKey),
      'isRead': serializer.toJson<bool>(isRead),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  ReadingProgressRow copyWith({
    String? passageKey,
    Value<String?> lastParagraphKey = const Value.absent(),
    Value<String?> lastSentenceKey = const Value.absent(),
    bool? isRead,
    int? updatedAt,
  }) => ReadingProgressRow(
    passageKey: passageKey ?? this.passageKey,
    lastParagraphKey: lastParagraphKey.present
        ? lastParagraphKey.value
        : this.lastParagraphKey,
    lastSentenceKey: lastSentenceKey.present
        ? lastSentenceKey.value
        : this.lastSentenceKey,
    isRead: isRead ?? this.isRead,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ReadingProgressRow copyWithCompanion(ReadingProgressTableCompanion data) {
    return ReadingProgressRow(
      passageKey: data.passageKey.present
          ? data.passageKey.value
          : this.passageKey,
      lastParagraphKey: data.lastParagraphKey.present
          ? data.lastParagraphKey.value
          : this.lastParagraphKey,
      lastSentenceKey: data.lastSentenceKey.present
          ? data.lastSentenceKey.value
          : this.lastSentenceKey,
      isRead: data.isRead.present ? data.isRead.value : this.isRead,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReadingProgressRow(')
          ..write('passageKey: $passageKey, ')
          ..write('lastParagraphKey: $lastParagraphKey, ')
          ..write('lastSentenceKey: $lastSentenceKey, ')
          ..write('isRead: $isRead, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    passageKey,
    lastParagraphKey,
    lastSentenceKey,
    isRead,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReadingProgressRow &&
          other.passageKey == this.passageKey &&
          other.lastParagraphKey == this.lastParagraphKey &&
          other.lastSentenceKey == this.lastSentenceKey &&
          other.isRead == this.isRead &&
          other.updatedAt == this.updatedAt);
}

class ReadingProgressTableCompanion
    extends UpdateCompanion<ReadingProgressRow> {
  final Value<String> passageKey;
  final Value<String?> lastParagraphKey;
  final Value<String?> lastSentenceKey;
  final Value<bool> isRead;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const ReadingProgressTableCompanion({
    this.passageKey = const Value.absent(),
    this.lastParagraphKey = const Value.absent(),
    this.lastSentenceKey = const Value.absent(),
    this.isRead = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReadingProgressTableCompanion.insert({
    required String passageKey,
    this.lastParagraphKey = const Value.absent(),
    this.lastSentenceKey = const Value.absent(),
    this.isRead = const Value.absent(),
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : passageKey = Value(passageKey),
       updatedAt = Value(updatedAt);
  static Insertable<ReadingProgressRow> custom({
    Expression<String>? passageKey,
    Expression<String>? lastParagraphKey,
    Expression<String>? lastSentenceKey,
    Expression<bool>? isRead,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (passageKey != null) 'passage_key': passageKey,
      if (lastParagraphKey != null) 'last_paragraph_key': lastParagraphKey,
      if (lastSentenceKey != null) 'last_sentence_key': lastSentenceKey,
      if (isRead != null) 'is_read': isRead,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReadingProgressTableCompanion copyWith({
    Value<String>? passageKey,
    Value<String?>? lastParagraphKey,
    Value<String?>? lastSentenceKey,
    Value<bool>? isRead,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return ReadingProgressTableCompanion(
      passageKey: passageKey ?? this.passageKey,
      lastParagraphKey: lastParagraphKey ?? this.lastParagraphKey,
      lastSentenceKey: lastSentenceKey ?? this.lastSentenceKey,
      isRead: isRead ?? this.isRead,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (passageKey.present) {
      map['passage_key'] = Variable<String>(passageKey.value);
    }
    if (lastParagraphKey.present) {
      map['last_paragraph_key'] = Variable<String>(lastParagraphKey.value);
    }
    if (lastSentenceKey.present) {
      map['last_sentence_key'] = Variable<String>(lastSentenceKey.value);
    }
    if (isRead.present) {
      map['is_read'] = Variable<bool>(isRead.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReadingProgressTableCompanion(')
          ..write('passageKey: $passageKey, ')
          ..write('lastParagraphKey: $lastParagraphKey, ')
          ..write('lastSentenceKey: $lastSentenceKey, ')
          ..write('isRead: $isRead, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SettingsTableTable extends SettingsTable
    with TableInfo<$SettingsTableTable, SettingsRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingsRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SettingsRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingsRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $SettingsTableTable createAlias(String alias) {
    return $SettingsTableTable(attachedDatabase, alias);
  }
}

class SettingsRow extends DataClass implements Insertable<SettingsRow> {
  final String key;
  final String value;
  const SettingsRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SettingsTableCompanion toCompanion(bool nullToAbsent) {
    return SettingsTableCompanion(key: Value(key), value: Value(value));
  }

  factory SettingsRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingsRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  SettingsRow copyWith({String? key, String? value}) =>
      SettingsRow(key: key ?? this.key, value: value ?? this.value);
  SettingsRow copyWithCompanion(SettingsTableCompanion data) {
    return SettingsRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingsRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingsRow &&
          other.key == this.key &&
          other.value == this.value);
}

class SettingsTableCompanion extends UpdateCompanion<SettingsRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SettingsTableCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsTableCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<SettingsRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettingsTableCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return SettingsTableCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsTableCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AiConfigTableTable extends AiConfigTable
    with TableInfo<$AiConfigTableTable, AiConfigRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AiConfigTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _baseUrlMeta = const VerificationMeta(
    'baseUrl',
  );
  @override
  late final GeneratedColumn<String> baseUrl = GeneratedColumn<String>(
    'base_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _modelMeta = const VerificationMeta('model');
  @override
  late final GeneratedColumn<String> model = GeneratedColumn<String>(
    'model',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _thinkingEffortMeta = const VerificationMeta(
    'thinkingEffort',
  );
  @override
  late final GeneratedColumn<String> thinkingEffort = GeneratedColumn<String>(
    'thinking_effort',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('default'),
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    baseUrl,
    model,
    thinkingEffort,
    isActive,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ai_config';
  @override
  VerificationContext validateIntegrity(
    Insertable<AiConfigRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('base_url')) {
      context.handle(
        _baseUrlMeta,
        baseUrl.isAcceptableOrUnknown(data['base_url']!, _baseUrlMeta),
      );
    } else if (isInserting) {
      context.missing(_baseUrlMeta);
    }
    if (data.containsKey('model')) {
      context.handle(
        _modelMeta,
        model.isAcceptableOrUnknown(data['model']!, _modelMeta),
      );
    } else if (isInserting) {
      context.missing(_modelMeta);
    }
    if (data.containsKey('thinking_effort')) {
      context.handle(
        _thinkingEffortMeta,
        thinkingEffort.isAcceptableOrUnknown(
          data['thinking_effort']!,
          _thinkingEffortMeta,
        ),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AiConfigRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AiConfigRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      baseUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base_url'],
      )!,
      model: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}model'],
      )!,
      thinkingEffort: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}thinking_effort'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $AiConfigTableTable createAlias(String alias) {
    return $AiConfigTableTable(attachedDatabase, alias);
  }
}

class AiConfigRow extends DataClass implements Insertable<AiConfigRow> {
  final String id;
  final String name;
  final String baseUrl;
  final String model;
  final String thinkingEffort;
  final bool isActive;
  final int createdAt;
  final int updatedAt;
  const AiConfigRow({
    required this.id,
    required this.name,
    required this.baseUrl,
    required this.model,
    required this.thinkingEffort,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['base_url'] = Variable<String>(baseUrl);
    map['model'] = Variable<String>(model);
    map['thinking_effort'] = Variable<String>(thinkingEffort);
    map['is_active'] = Variable<bool>(isActive);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  AiConfigTableCompanion toCompanion(bool nullToAbsent) {
    return AiConfigTableCompanion(
      id: Value(id),
      name: Value(name),
      baseUrl: Value(baseUrl),
      model: Value(model),
      thinkingEffort: Value(thinkingEffort),
      isActive: Value(isActive),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory AiConfigRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AiConfigRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      baseUrl: serializer.fromJson<String>(json['baseUrl']),
      model: serializer.fromJson<String>(json['model']),
      thinkingEffort: serializer.fromJson<String>(json['thinkingEffort']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'baseUrl': serializer.toJson<String>(baseUrl),
      'model': serializer.toJson<String>(model),
      'thinkingEffort': serializer.toJson<String>(thinkingEffort),
      'isActive': serializer.toJson<bool>(isActive),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  AiConfigRow copyWith({
    String? id,
    String? name,
    String? baseUrl,
    String? model,
    String? thinkingEffort,
    bool? isActive,
    int? createdAt,
    int? updatedAt,
  }) => AiConfigRow(
    id: id ?? this.id,
    name: name ?? this.name,
    baseUrl: baseUrl ?? this.baseUrl,
    model: model ?? this.model,
    thinkingEffort: thinkingEffort ?? this.thinkingEffort,
    isActive: isActive ?? this.isActive,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  AiConfigRow copyWithCompanion(AiConfigTableCompanion data) {
    return AiConfigRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      baseUrl: data.baseUrl.present ? data.baseUrl.value : this.baseUrl,
      model: data.model.present ? data.model.value : this.model,
      thinkingEffort: data.thinkingEffort.present
          ? data.thinkingEffort.value
          : this.thinkingEffort,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AiConfigRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('baseUrl: $baseUrl, ')
          ..write('model: $model, ')
          ..write('thinkingEffort: $thinkingEffort, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    baseUrl,
    model,
    thinkingEffort,
    isActive,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AiConfigRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.baseUrl == this.baseUrl &&
          other.model == this.model &&
          other.thinkingEffort == this.thinkingEffort &&
          other.isActive == this.isActive &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class AiConfigTableCompanion extends UpdateCompanion<AiConfigRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> baseUrl;
  final Value<String> model;
  final Value<String> thinkingEffort;
  final Value<bool> isActive;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const AiConfigTableCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.baseUrl = const Value.absent(),
    this.model = const Value.absent(),
    this.thinkingEffort = const Value.absent(),
    this.isActive = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AiConfigTableCompanion.insert({
    required String id,
    required String name,
    required String baseUrl,
    required String model,
    this.thinkingEffort = const Value.absent(),
    this.isActive = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       baseUrl = Value(baseUrl),
       model = Value(model),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<AiConfigRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? baseUrl,
    Expression<String>? model,
    Expression<String>? thinkingEffort,
    Expression<bool>? isActive,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (baseUrl != null) 'base_url': baseUrl,
      if (model != null) 'model': model,
      if (thinkingEffort != null) 'thinking_effort': thinkingEffort,
      if (isActive != null) 'is_active': isActive,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AiConfigTableCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? baseUrl,
    Value<String>? model,
    Value<String>? thinkingEffort,
    Value<bool>? isActive,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return AiConfigTableCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      baseUrl: baseUrl ?? this.baseUrl,
      model: model ?? this.model,
      thinkingEffort: thinkingEffort ?? this.thinkingEffort,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (baseUrl.present) {
      map['base_url'] = Variable<String>(baseUrl.value);
    }
    if (model.present) {
      map['model'] = Variable<String>(model.value);
    }
    if (thinkingEffort.present) {
      map['thinking_effort'] = Variable<String>(thinkingEffort.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AiConfigTableCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('baseUrl: $baseUrl, ')
          ..write('model: $model, ')
          ..write('thinkingEffort: $thinkingEffort, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ExplanationCacheTableTable extends ExplanationCacheTable
    with TableInfo<$ExplanationCacheTableTable, ExplanationCacheRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ExplanationCacheTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _passageKeyMeta = const VerificationMeta(
    'passageKey',
  );
  @override
  late final GeneratedColumn<String> passageKey = GeneratedColumn<String>(
    'passage_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sentenceKeyMeta = const VerificationMeta(
    'sentenceKey',
  );
  @override
  late final GeneratedColumn<String> sentenceKey = GeneratedColumn<String>(
    'sentence_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _paragraphKeyMeta = const VerificationMeta(
    'paragraphKey',
  );
  @override
  late final GeneratedColumn<String> paragraphKey = GeneratedColumn<String>(
    'paragraph_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _selectedTextMeta = const VerificationMeta(
    'selectedText',
  );
  @override
  late final GeneratedColumn<String> selectedText = GeneratedColumn<String>(
    'selected_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _normalizedTextMeta = const VerificationMeta(
    'normalizedText',
  );
  @override
  late final GeneratedColumn<String> normalizedText = GeneratedColumn<String>(
    'normalized_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lemmaMeta = const VerificationMeta('lemma');
  @override
  late final GeneratedColumn<String> lemma = GeneratedColumn<String>(
    'lemma',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contextMeaningMeta = const VerificationMeta(
    'contextMeaning',
  );
  @override
  late final GeneratedColumn<String> contextMeaning = GeneratedColumn<String>(
    'context_meaning',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _morphologyMeta = const VerificationMeta(
    'morphology',
  );
  @override
  late final GeneratedColumn<String> morphology = GeneratedColumn<String>(
    'morphology',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _usageMeta = const VerificationMeta('usage');
  @override
  late final GeneratedColumn<String> usage = GeneratedColumn<String>(
    'usage',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reasoningMeta = const VerificationMeta(
    'reasoning',
  );
  @override
  late final GeneratedColumn<String> reasoning = GeneratedColumn<String>(
    'reasoning',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reasoningMsMeta = const VerificationMeta(
    'reasoningMs',
  );
  @override
  late final GeneratedColumn<int> reasoningMs = GeneratedColumn<int>(
    'reasoning_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _modelNameMeta = const VerificationMeta(
    'modelName',
  );
  @override
  late final GeneratedColumn<String> modelName = GeneratedColumn<String>(
    'model_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _thinkingEffortMeta = const VerificationMeta(
    'thinkingEffort',
  );
  @override
  late final GeneratedColumn<String> thinkingEffort = GeneratedColumn<String>(
    'thinking_effort',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contentVersionMeta = const VerificationMeta(
    'contentVersion',
  );
  @override
  late final GeneratedColumn<String> contentVersion = GeneratedColumn<String>(
    'content_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    passageKey,
    sentenceKey,
    paragraphKey,
    selectedText,
    normalizedText,
    lemma,
    contextMeaning,
    morphology,
    usage,
    reasoning,
    reasoningMs,
    modelName,
    thinkingEffort,
    contentVersion,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'explanation_cache';
  @override
  VerificationContext validateIntegrity(
    Insertable<ExplanationCacheRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('passage_key')) {
      context.handle(
        _passageKeyMeta,
        passageKey.isAcceptableOrUnknown(data['passage_key']!, _passageKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_passageKeyMeta);
    }
    if (data.containsKey('sentence_key')) {
      context.handle(
        _sentenceKeyMeta,
        sentenceKey.isAcceptableOrUnknown(
          data['sentence_key']!,
          _sentenceKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sentenceKeyMeta);
    }
    if (data.containsKey('paragraph_key')) {
      context.handle(
        _paragraphKeyMeta,
        paragraphKey.isAcceptableOrUnknown(
          data['paragraph_key']!,
          _paragraphKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_paragraphKeyMeta);
    }
    if (data.containsKey('selected_text')) {
      context.handle(
        _selectedTextMeta,
        selectedText.isAcceptableOrUnknown(
          data['selected_text']!,
          _selectedTextMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_selectedTextMeta);
    }
    if (data.containsKey('normalized_text')) {
      context.handle(
        _normalizedTextMeta,
        normalizedText.isAcceptableOrUnknown(
          data['normalized_text']!,
          _normalizedTextMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_normalizedTextMeta);
    }
    if (data.containsKey('lemma')) {
      context.handle(
        _lemmaMeta,
        lemma.isAcceptableOrUnknown(data['lemma']!, _lemmaMeta),
      );
    } else if (isInserting) {
      context.missing(_lemmaMeta);
    }
    if (data.containsKey('context_meaning')) {
      context.handle(
        _contextMeaningMeta,
        contextMeaning.isAcceptableOrUnknown(
          data['context_meaning']!,
          _contextMeaningMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_contextMeaningMeta);
    }
    if (data.containsKey('morphology')) {
      context.handle(
        _morphologyMeta,
        morphology.isAcceptableOrUnknown(data['morphology']!, _morphologyMeta),
      );
    }
    if (data.containsKey('usage')) {
      context.handle(
        _usageMeta,
        usage.isAcceptableOrUnknown(data['usage']!, _usageMeta),
      );
    }
    if (data.containsKey('reasoning')) {
      context.handle(
        _reasoningMeta,
        reasoning.isAcceptableOrUnknown(data['reasoning']!, _reasoningMeta),
      );
    }
    if (data.containsKey('reasoning_ms')) {
      context.handle(
        _reasoningMsMeta,
        reasoningMs.isAcceptableOrUnknown(
          data['reasoning_ms']!,
          _reasoningMsMeta,
        ),
      );
    }
    if (data.containsKey('model_name')) {
      context.handle(
        _modelNameMeta,
        modelName.isAcceptableOrUnknown(data['model_name']!, _modelNameMeta),
      );
    } else if (isInserting) {
      context.missing(_modelNameMeta);
    }
    if (data.containsKey('thinking_effort')) {
      context.handle(
        _thinkingEffortMeta,
        thinkingEffort.isAcceptableOrUnknown(
          data['thinking_effort']!,
          _thinkingEffortMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_thinkingEffortMeta);
    }
    if (data.containsKey('content_version')) {
      context.handle(
        _contentVersionMeta,
        contentVersion.isAcceptableOrUnknown(
          data['content_version']!,
          _contentVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_contentVersionMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {passageKey, sentenceKey, normalizedText},
  ];
  @override
  ExplanationCacheRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ExplanationCacheRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      passageKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}passage_key'],
      )!,
      sentenceKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sentence_key'],
      )!,
      paragraphKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}paragraph_key'],
      )!,
      selectedText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}selected_text'],
      )!,
      normalizedText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}normalized_text'],
      )!,
      lemma: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lemma'],
      )!,
      contextMeaning: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}context_meaning'],
      )!,
      morphology: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}morphology'],
      ),
      usage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}usage'],
      ),
      reasoning: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reasoning'],
      ),
      reasoningMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reasoning_ms'],
      ),
      modelName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}model_name'],
      )!,
      thinkingEffort: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}thinking_effort'],
      )!,
      contentVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_version'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ExplanationCacheTableTable createAlias(String alias) {
    return $ExplanationCacheTableTable(attachedDatabase, alias);
  }
}

class ExplanationCacheRow extends DataClass
    implements Insertable<ExplanationCacheRow> {
  final String id;
  final String passageKey;
  final String sentenceKey;
  final String paragraphKey;
  final String selectedText;
  final String normalizedText;
  final String lemma;
  final String contextMeaning;
  final String? morphology;
  final String? usage;
  final String? reasoning;
  final int? reasoningMs;
  final String modelName;
  final String thinkingEffort;
  final String contentVersion;
  final int createdAt;
  final int updatedAt;
  const ExplanationCacheRow({
    required this.id,
    required this.passageKey,
    required this.sentenceKey,
    required this.paragraphKey,
    required this.selectedText,
    required this.normalizedText,
    required this.lemma,
    required this.contextMeaning,
    this.morphology,
    this.usage,
    this.reasoning,
    this.reasoningMs,
    required this.modelName,
    required this.thinkingEffort,
    required this.contentVersion,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['passage_key'] = Variable<String>(passageKey);
    map['sentence_key'] = Variable<String>(sentenceKey);
    map['paragraph_key'] = Variable<String>(paragraphKey);
    map['selected_text'] = Variable<String>(selectedText);
    map['normalized_text'] = Variable<String>(normalizedText);
    map['lemma'] = Variable<String>(lemma);
    map['context_meaning'] = Variable<String>(contextMeaning);
    if (!nullToAbsent || morphology != null) {
      map['morphology'] = Variable<String>(morphology);
    }
    if (!nullToAbsent || usage != null) {
      map['usage'] = Variable<String>(usage);
    }
    if (!nullToAbsent || reasoning != null) {
      map['reasoning'] = Variable<String>(reasoning);
    }
    if (!nullToAbsent || reasoningMs != null) {
      map['reasoning_ms'] = Variable<int>(reasoningMs);
    }
    map['model_name'] = Variable<String>(modelName);
    map['thinking_effort'] = Variable<String>(thinkingEffort);
    map['content_version'] = Variable<String>(contentVersion);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  ExplanationCacheTableCompanion toCompanion(bool nullToAbsent) {
    return ExplanationCacheTableCompanion(
      id: Value(id),
      passageKey: Value(passageKey),
      sentenceKey: Value(sentenceKey),
      paragraphKey: Value(paragraphKey),
      selectedText: Value(selectedText),
      normalizedText: Value(normalizedText),
      lemma: Value(lemma),
      contextMeaning: Value(contextMeaning),
      morphology: morphology == null && nullToAbsent
          ? const Value.absent()
          : Value(morphology),
      usage: usage == null && nullToAbsent
          ? const Value.absent()
          : Value(usage),
      reasoning: reasoning == null && nullToAbsent
          ? const Value.absent()
          : Value(reasoning),
      reasoningMs: reasoningMs == null && nullToAbsent
          ? const Value.absent()
          : Value(reasoningMs),
      modelName: Value(modelName),
      thinkingEffort: Value(thinkingEffort),
      contentVersion: Value(contentVersion),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory ExplanationCacheRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ExplanationCacheRow(
      id: serializer.fromJson<String>(json['id']),
      passageKey: serializer.fromJson<String>(json['passageKey']),
      sentenceKey: serializer.fromJson<String>(json['sentenceKey']),
      paragraphKey: serializer.fromJson<String>(json['paragraphKey']),
      selectedText: serializer.fromJson<String>(json['selectedText']),
      normalizedText: serializer.fromJson<String>(json['normalizedText']),
      lemma: serializer.fromJson<String>(json['lemma']),
      contextMeaning: serializer.fromJson<String>(json['contextMeaning']),
      morphology: serializer.fromJson<String?>(json['morphology']),
      usage: serializer.fromJson<String?>(json['usage']),
      reasoning: serializer.fromJson<String?>(json['reasoning']),
      reasoningMs: serializer.fromJson<int?>(json['reasoningMs']),
      modelName: serializer.fromJson<String>(json['modelName']),
      thinkingEffort: serializer.fromJson<String>(json['thinkingEffort']),
      contentVersion: serializer.fromJson<String>(json['contentVersion']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'passageKey': serializer.toJson<String>(passageKey),
      'sentenceKey': serializer.toJson<String>(sentenceKey),
      'paragraphKey': serializer.toJson<String>(paragraphKey),
      'selectedText': serializer.toJson<String>(selectedText),
      'normalizedText': serializer.toJson<String>(normalizedText),
      'lemma': serializer.toJson<String>(lemma),
      'contextMeaning': serializer.toJson<String>(contextMeaning),
      'morphology': serializer.toJson<String?>(morphology),
      'usage': serializer.toJson<String?>(usage),
      'reasoning': serializer.toJson<String?>(reasoning),
      'reasoningMs': serializer.toJson<int?>(reasoningMs),
      'modelName': serializer.toJson<String>(modelName),
      'thinkingEffort': serializer.toJson<String>(thinkingEffort),
      'contentVersion': serializer.toJson<String>(contentVersion),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  ExplanationCacheRow copyWith({
    String? id,
    String? passageKey,
    String? sentenceKey,
    String? paragraphKey,
    String? selectedText,
    String? normalizedText,
    String? lemma,
    String? contextMeaning,
    Value<String?> morphology = const Value.absent(),
    Value<String?> usage = const Value.absent(),
    Value<String?> reasoning = const Value.absent(),
    Value<int?> reasoningMs = const Value.absent(),
    String? modelName,
    String? thinkingEffort,
    String? contentVersion,
    int? createdAt,
    int? updatedAt,
  }) => ExplanationCacheRow(
    id: id ?? this.id,
    passageKey: passageKey ?? this.passageKey,
    sentenceKey: sentenceKey ?? this.sentenceKey,
    paragraphKey: paragraphKey ?? this.paragraphKey,
    selectedText: selectedText ?? this.selectedText,
    normalizedText: normalizedText ?? this.normalizedText,
    lemma: lemma ?? this.lemma,
    contextMeaning: contextMeaning ?? this.contextMeaning,
    morphology: morphology.present ? morphology.value : this.morphology,
    usage: usage.present ? usage.value : this.usage,
    reasoning: reasoning.present ? reasoning.value : this.reasoning,
    reasoningMs: reasoningMs.present ? reasoningMs.value : this.reasoningMs,
    modelName: modelName ?? this.modelName,
    thinkingEffort: thinkingEffort ?? this.thinkingEffort,
    contentVersion: contentVersion ?? this.contentVersion,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ExplanationCacheRow copyWithCompanion(ExplanationCacheTableCompanion data) {
    return ExplanationCacheRow(
      id: data.id.present ? data.id.value : this.id,
      passageKey: data.passageKey.present
          ? data.passageKey.value
          : this.passageKey,
      sentenceKey: data.sentenceKey.present
          ? data.sentenceKey.value
          : this.sentenceKey,
      paragraphKey: data.paragraphKey.present
          ? data.paragraphKey.value
          : this.paragraphKey,
      selectedText: data.selectedText.present
          ? data.selectedText.value
          : this.selectedText,
      normalizedText: data.normalizedText.present
          ? data.normalizedText.value
          : this.normalizedText,
      lemma: data.lemma.present ? data.lemma.value : this.lemma,
      contextMeaning: data.contextMeaning.present
          ? data.contextMeaning.value
          : this.contextMeaning,
      morphology: data.morphology.present
          ? data.morphology.value
          : this.morphology,
      usage: data.usage.present ? data.usage.value : this.usage,
      reasoning: data.reasoning.present ? data.reasoning.value : this.reasoning,
      reasoningMs: data.reasoningMs.present
          ? data.reasoningMs.value
          : this.reasoningMs,
      modelName: data.modelName.present ? data.modelName.value : this.modelName,
      thinkingEffort: data.thinkingEffort.present
          ? data.thinkingEffort.value
          : this.thinkingEffort,
      contentVersion: data.contentVersion.present
          ? data.contentVersion.value
          : this.contentVersion,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ExplanationCacheRow(')
          ..write('id: $id, ')
          ..write('passageKey: $passageKey, ')
          ..write('sentenceKey: $sentenceKey, ')
          ..write('paragraphKey: $paragraphKey, ')
          ..write('selectedText: $selectedText, ')
          ..write('normalizedText: $normalizedText, ')
          ..write('lemma: $lemma, ')
          ..write('contextMeaning: $contextMeaning, ')
          ..write('morphology: $morphology, ')
          ..write('usage: $usage, ')
          ..write('reasoning: $reasoning, ')
          ..write('reasoningMs: $reasoningMs, ')
          ..write('modelName: $modelName, ')
          ..write('thinkingEffort: $thinkingEffort, ')
          ..write('contentVersion: $contentVersion, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    passageKey,
    sentenceKey,
    paragraphKey,
    selectedText,
    normalizedText,
    lemma,
    contextMeaning,
    morphology,
    usage,
    reasoning,
    reasoningMs,
    modelName,
    thinkingEffort,
    contentVersion,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ExplanationCacheRow &&
          other.id == this.id &&
          other.passageKey == this.passageKey &&
          other.sentenceKey == this.sentenceKey &&
          other.paragraphKey == this.paragraphKey &&
          other.selectedText == this.selectedText &&
          other.normalizedText == this.normalizedText &&
          other.lemma == this.lemma &&
          other.contextMeaning == this.contextMeaning &&
          other.morphology == this.morphology &&
          other.usage == this.usage &&
          other.reasoning == this.reasoning &&
          other.reasoningMs == this.reasoningMs &&
          other.modelName == this.modelName &&
          other.thinkingEffort == this.thinkingEffort &&
          other.contentVersion == this.contentVersion &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ExplanationCacheTableCompanion
    extends UpdateCompanion<ExplanationCacheRow> {
  final Value<String> id;
  final Value<String> passageKey;
  final Value<String> sentenceKey;
  final Value<String> paragraphKey;
  final Value<String> selectedText;
  final Value<String> normalizedText;
  final Value<String> lemma;
  final Value<String> contextMeaning;
  final Value<String?> morphology;
  final Value<String?> usage;
  final Value<String?> reasoning;
  final Value<int?> reasoningMs;
  final Value<String> modelName;
  final Value<String> thinkingEffort;
  final Value<String> contentVersion;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const ExplanationCacheTableCompanion({
    this.id = const Value.absent(),
    this.passageKey = const Value.absent(),
    this.sentenceKey = const Value.absent(),
    this.paragraphKey = const Value.absent(),
    this.selectedText = const Value.absent(),
    this.normalizedText = const Value.absent(),
    this.lemma = const Value.absent(),
    this.contextMeaning = const Value.absent(),
    this.morphology = const Value.absent(),
    this.usage = const Value.absent(),
    this.reasoning = const Value.absent(),
    this.reasoningMs = const Value.absent(),
    this.modelName = const Value.absent(),
    this.thinkingEffort = const Value.absent(),
    this.contentVersion = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ExplanationCacheTableCompanion.insert({
    required String id,
    required String passageKey,
    required String sentenceKey,
    required String paragraphKey,
    required String selectedText,
    required String normalizedText,
    required String lemma,
    required String contextMeaning,
    this.morphology = const Value.absent(),
    this.usage = const Value.absent(),
    this.reasoning = const Value.absent(),
    this.reasoningMs = const Value.absent(),
    required String modelName,
    required String thinkingEffort,
    required String contentVersion,
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       passageKey = Value(passageKey),
       sentenceKey = Value(sentenceKey),
       paragraphKey = Value(paragraphKey),
       selectedText = Value(selectedText),
       normalizedText = Value(normalizedText),
       lemma = Value(lemma),
       contextMeaning = Value(contextMeaning),
       modelName = Value(modelName),
       thinkingEffort = Value(thinkingEffort),
       contentVersion = Value(contentVersion),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<ExplanationCacheRow> custom({
    Expression<String>? id,
    Expression<String>? passageKey,
    Expression<String>? sentenceKey,
    Expression<String>? paragraphKey,
    Expression<String>? selectedText,
    Expression<String>? normalizedText,
    Expression<String>? lemma,
    Expression<String>? contextMeaning,
    Expression<String>? morphology,
    Expression<String>? usage,
    Expression<String>? reasoning,
    Expression<int>? reasoningMs,
    Expression<String>? modelName,
    Expression<String>? thinkingEffort,
    Expression<String>? contentVersion,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (passageKey != null) 'passage_key': passageKey,
      if (sentenceKey != null) 'sentence_key': sentenceKey,
      if (paragraphKey != null) 'paragraph_key': paragraphKey,
      if (selectedText != null) 'selected_text': selectedText,
      if (normalizedText != null) 'normalized_text': normalizedText,
      if (lemma != null) 'lemma': lemma,
      if (contextMeaning != null) 'context_meaning': contextMeaning,
      if (morphology != null) 'morphology': morphology,
      if (usage != null) 'usage': usage,
      if (reasoning != null) 'reasoning': reasoning,
      if (reasoningMs != null) 'reasoning_ms': reasoningMs,
      if (modelName != null) 'model_name': modelName,
      if (thinkingEffort != null) 'thinking_effort': thinkingEffort,
      if (contentVersion != null) 'content_version': contentVersion,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ExplanationCacheTableCompanion copyWith({
    Value<String>? id,
    Value<String>? passageKey,
    Value<String>? sentenceKey,
    Value<String>? paragraphKey,
    Value<String>? selectedText,
    Value<String>? normalizedText,
    Value<String>? lemma,
    Value<String>? contextMeaning,
    Value<String?>? morphology,
    Value<String?>? usage,
    Value<String?>? reasoning,
    Value<int?>? reasoningMs,
    Value<String>? modelName,
    Value<String>? thinkingEffort,
    Value<String>? contentVersion,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return ExplanationCacheTableCompanion(
      id: id ?? this.id,
      passageKey: passageKey ?? this.passageKey,
      sentenceKey: sentenceKey ?? this.sentenceKey,
      paragraphKey: paragraphKey ?? this.paragraphKey,
      selectedText: selectedText ?? this.selectedText,
      normalizedText: normalizedText ?? this.normalizedText,
      lemma: lemma ?? this.lemma,
      contextMeaning: contextMeaning ?? this.contextMeaning,
      morphology: morphology ?? this.morphology,
      usage: usage ?? this.usage,
      reasoning: reasoning ?? this.reasoning,
      reasoningMs: reasoningMs ?? this.reasoningMs,
      modelName: modelName ?? this.modelName,
      thinkingEffort: thinkingEffort ?? this.thinkingEffort,
      contentVersion: contentVersion ?? this.contentVersion,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (passageKey.present) {
      map['passage_key'] = Variable<String>(passageKey.value);
    }
    if (sentenceKey.present) {
      map['sentence_key'] = Variable<String>(sentenceKey.value);
    }
    if (paragraphKey.present) {
      map['paragraph_key'] = Variable<String>(paragraphKey.value);
    }
    if (selectedText.present) {
      map['selected_text'] = Variable<String>(selectedText.value);
    }
    if (normalizedText.present) {
      map['normalized_text'] = Variable<String>(normalizedText.value);
    }
    if (lemma.present) {
      map['lemma'] = Variable<String>(lemma.value);
    }
    if (contextMeaning.present) {
      map['context_meaning'] = Variable<String>(contextMeaning.value);
    }
    if (morphology.present) {
      map['morphology'] = Variable<String>(morphology.value);
    }
    if (usage.present) {
      map['usage'] = Variable<String>(usage.value);
    }
    if (reasoning.present) {
      map['reasoning'] = Variable<String>(reasoning.value);
    }
    if (reasoningMs.present) {
      map['reasoning_ms'] = Variable<int>(reasoningMs.value);
    }
    if (modelName.present) {
      map['model_name'] = Variable<String>(modelName.value);
    }
    if (thinkingEffort.present) {
      map['thinking_effort'] = Variable<String>(thinkingEffort.value);
    }
    if (contentVersion.present) {
      map['content_version'] = Variable<String>(contentVersion.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExplanationCacheTableCompanion(')
          ..write('id: $id, ')
          ..write('passageKey: $passageKey, ')
          ..write('sentenceKey: $sentenceKey, ')
          ..write('paragraphKey: $paragraphKey, ')
          ..write('selectedText: $selectedText, ')
          ..write('normalizedText: $normalizedText, ')
          ..write('lemma: $lemma, ')
          ..write('contextMeaning: $contextMeaning, ')
          ..write('morphology: $morphology, ')
          ..write('usage: $usage, ')
          ..write('reasoning: $reasoning, ')
          ..write('reasoningMs: $reasoningMs, ')
          ..write('modelName: $modelName, ')
          ..write('thinkingEffort: $thinkingEffort, ')
          ..write('contentVersion: $contentVersion, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $VocabularyEntryTableTable extends VocabularyEntryTable
    with TableInfo<$VocabularyEntryTableTable, VocabularyEntryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VocabularyEntryTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _passageKeyMeta = const VerificationMeta(
    'passageKey',
  );
  @override
  late final GeneratedColumn<String> passageKey = GeneratedColumn<String>(
    'passage_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sentenceKeyMeta = const VerificationMeta(
    'sentenceKey',
  );
  @override
  late final GeneratedColumn<String> sentenceKey = GeneratedColumn<String>(
    'sentence_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _paragraphKeyMeta = const VerificationMeta(
    'paragraphKey',
  );
  @override
  late final GeneratedColumn<String> paragraphKey = GeneratedColumn<String>(
    'paragraph_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _selectedTextMeta = const VerificationMeta(
    'selectedText',
  );
  @override
  late final GeneratedColumn<String> selectedText = GeneratedColumn<String>(
    'selected_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _normalizedTextMeta = const VerificationMeta(
    'normalizedText',
  );
  @override
  late final GeneratedColumn<String> normalizedText = GeneratedColumn<String>(
    'normalized_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startOffsetMeta = const VerificationMeta(
    'startOffset',
  );
  @override
  late final GeneratedColumn<int> startOffset = GeneratedColumn<int>(
    'start_offset',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endOffsetMeta = const VerificationMeta(
    'endOffset',
  );
  @override
  late final GeneratedColumn<int> endOffset = GeneratedColumn<int>(
    'end_offset',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contentVersionMeta = const VerificationMeta(
    'contentVersion',
  );
  @override
  late final GeneratedColumn<String> contentVersion = GeneratedColumn<String>(
    'content_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    passageKey,
    sentenceKey,
    paragraphKey,
    selectedText,
    normalizedText,
    startOffset,
    endOffset,
    status,
    contentVersion,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'vocabulary_entry';
  @override
  VerificationContext validateIntegrity(
    Insertable<VocabularyEntryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('passage_key')) {
      context.handle(
        _passageKeyMeta,
        passageKey.isAcceptableOrUnknown(data['passage_key']!, _passageKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_passageKeyMeta);
    }
    if (data.containsKey('sentence_key')) {
      context.handle(
        _sentenceKeyMeta,
        sentenceKey.isAcceptableOrUnknown(
          data['sentence_key']!,
          _sentenceKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sentenceKeyMeta);
    }
    if (data.containsKey('paragraph_key')) {
      context.handle(
        _paragraphKeyMeta,
        paragraphKey.isAcceptableOrUnknown(
          data['paragraph_key']!,
          _paragraphKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_paragraphKeyMeta);
    }
    if (data.containsKey('selected_text')) {
      context.handle(
        _selectedTextMeta,
        selectedText.isAcceptableOrUnknown(
          data['selected_text']!,
          _selectedTextMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_selectedTextMeta);
    }
    if (data.containsKey('normalized_text')) {
      context.handle(
        _normalizedTextMeta,
        normalizedText.isAcceptableOrUnknown(
          data['normalized_text']!,
          _normalizedTextMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_normalizedTextMeta);
    }
    if (data.containsKey('start_offset')) {
      context.handle(
        _startOffsetMeta,
        startOffset.isAcceptableOrUnknown(
          data['start_offset']!,
          _startOffsetMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_startOffsetMeta);
    }
    if (data.containsKey('end_offset')) {
      context.handle(
        _endOffsetMeta,
        endOffset.isAcceptableOrUnknown(data['end_offset']!, _endOffsetMeta),
      );
    } else if (isInserting) {
      context.missing(_endOffsetMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('content_version')) {
      context.handle(
        _contentVersionMeta,
        contentVersion.isAcceptableOrUnknown(
          data['content_version']!,
          _contentVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_contentVersionMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {passageKey, sentenceKey, normalizedText},
  ];
  @override
  VocabularyEntryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VocabularyEntryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      passageKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}passage_key'],
      )!,
      sentenceKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sentence_key'],
      )!,
      paragraphKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}paragraph_key'],
      )!,
      selectedText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}selected_text'],
      )!,
      normalizedText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}normalized_text'],
      )!,
      startOffset: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_offset'],
      )!,
      endOffset: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_offset'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      contentVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_version'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $VocabularyEntryTableTable createAlias(String alias) {
    return $VocabularyEntryTableTable(attachedDatabase, alias);
  }
}

class VocabularyEntryRow extends DataClass
    implements Insertable<VocabularyEntryRow> {
  final String id;
  final String passageKey;
  final String sentenceKey;
  final String paragraphKey;
  final String selectedText;
  final String normalizedText;
  final int startOffset;
  final int endOffset;
  final String status;
  final String contentVersion;
  final int createdAt;
  final int updatedAt;
  const VocabularyEntryRow({
    required this.id,
    required this.passageKey,
    required this.sentenceKey,
    required this.paragraphKey,
    required this.selectedText,
    required this.normalizedText,
    required this.startOffset,
    required this.endOffset,
    required this.status,
    required this.contentVersion,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['passage_key'] = Variable<String>(passageKey);
    map['sentence_key'] = Variable<String>(sentenceKey);
    map['paragraph_key'] = Variable<String>(paragraphKey);
    map['selected_text'] = Variable<String>(selectedText);
    map['normalized_text'] = Variable<String>(normalizedText);
    map['start_offset'] = Variable<int>(startOffset);
    map['end_offset'] = Variable<int>(endOffset);
    map['status'] = Variable<String>(status);
    map['content_version'] = Variable<String>(contentVersion);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  VocabularyEntryTableCompanion toCompanion(bool nullToAbsent) {
    return VocabularyEntryTableCompanion(
      id: Value(id),
      passageKey: Value(passageKey),
      sentenceKey: Value(sentenceKey),
      paragraphKey: Value(paragraphKey),
      selectedText: Value(selectedText),
      normalizedText: Value(normalizedText),
      startOffset: Value(startOffset),
      endOffset: Value(endOffset),
      status: Value(status),
      contentVersion: Value(contentVersion),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory VocabularyEntryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VocabularyEntryRow(
      id: serializer.fromJson<String>(json['id']),
      passageKey: serializer.fromJson<String>(json['passageKey']),
      sentenceKey: serializer.fromJson<String>(json['sentenceKey']),
      paragraphKey: serializer.fromJson<String>(json['paragraphKey']),
      selectedText: serializer.fromJson<String>(json['selectedText']),
      normalizedText: serializer.fromJson<String>(json['normalizedText']),
      startOffset: serializer.fromJson<int>(json['startOffset']),
      endOffset: serializer.fromJson<int>(json['endOffset']),
      status: serializer.fromJson<String>(json['status']),
      contentVersion: serializer.fromJson<String>(json['contentVersion']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'passageKey': serializer.toJson<String>(passageKey),
      'sentenceKey': serializer.toJson<String>(sentenceKey),
      'paragraphKey': serializer.toJson<String>(paragraphKey),
      'selectedText': serializer.toJson<String>(selectedText),
      'normalizedText': serializer.toJson<String>(normalizedText),
      'startOffset': serializer.toJson<int>(startOffset),
      'endOffset': serializer.toJson<int>(endOffset),
      'status': serializer.toJson<String>(status),
      'contentVersion': serializer.toJson<String>(contentVersion),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  VocabularyEntryRow copyWith({
    String? id,
    String? passageKey,
    String? sentenceKey,
    String? paragraphKey,
    String? selectedText,
    String? normalizedText,
    int? startOffset,
    int? endOffset,
    String? status,
    String? contentVersion,
    int? createdAt,
    int? updatedAt,
  }) => VocabularyEntryRow(
    id: id ?? this.id,
    passageKey: passageKey ?? this.passageKey,
    sentenceKey: sentenceKey ?? this.sentenceKey,
    paragraphKey: paragraphKey ?? this.paragraphKey,
    selectedText: selectedText ?? this.selectedText,
    normalizedText: normalizedText ?? this.normalizedText,
    startOffset: startOffset ?? this.startOffset,
    endOffset: endOffset ?? this.endOffset,
    status: status ?? this.status,
    contentVersion: contentVersion ?? this.contentVersion,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  VocabularyEntryRow copyWithCompanion(VocabularyEntryTableCompanion data) {
    return VocabularyEntryRow(
      id: data.id.present ? data.id.value : this.id,
      passageKey: data.passageKey.present
          ? data.passageKey.value
          : this.passageKey,
      sentenceKey: data.sentenceKey.present
          ? data.sentenceKey.value
          : this.sentenceKey,
      paragraphKey: data.paragraphKey.present
          ? data.paragraphKey.value
          : this.paragraphKey,
      selectedText: data.selectedText.present
          ? data.selectedText.value
          : this.selectedText,
      normalizedText: data.normalizedText.present
          ? data.normalizedText.value
          : this.normalizedText,
      startOffset: data.startOffset.present
          ? data.startOffset.value
          : this.startOffset,
      endOffset: data.endOffset.present ? data.endOffset.value : this.endOffset,
      status: data.status.present ? data.status.value : this.status,
      contentVersion: data.contentVersion.present
          ? data.contentVersion.value
          : this.contentVersion,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VocabularyEntryRow(')
          ..write('id: $id, ')
          ..write('passageKey: $passageKey, ')
          ..write('sentenceKey: $sentenceKey, ')
          ..write('paragraphKey: $paragraphKey, ')
          ..write('selectedText: $selectedText, ')
          ..write('normalizedText: $normalizedText, ')
          ..write('startOffset: $startOffset, ')
          ..write('endOffset: $endOffset, ')
          ..write('status: $status, ')
          ..write('contentVersion: $contentVersion, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    passageKey,
    sentenceKey,
    paragraphKey,
    selectedText,
    normalizedText,
    startOffset,
    endOffset,
    status,
    contentVersion,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VocabularyEntryRow &&
          other.id == this.id &&
          other.passageKey == this.passageKey &&
          other.sentenceKey == this.sentenceKey &&
          other.paragraphKey == this.paragraphKey &&
          other.selectedText == this.selectedText &&
          other.normalizedText == this.normalizedText &&
          other.startOffset == this.startOffset &&
          other.endOffset == this.endOffset &&
          other.status == this.status &&
          other.contentVersion == this.contentVersion &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class VocabularyEntryTableCompanion
    extends UpdateCompanion<VocabularyEntryRow> {
  final Value<String> id;
  final Value<String> passageKey;
  final Value<String> sentenceKey;
  final Value<String> paragraphKey;
  final Value<String> selectedText;
  final Value<String> normalizedText;
  final Value<int> startOffset;
  final Value<int> endOffset;
  final Value<String> status;
  final Value<String> contentVersion;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const VocabularyEntryTableCompanion({
    this.id = const Value.absent(),
    this.passageKey = const Value.absent(),
    this.sentenceKey = const Value.absent(),
    this.paragraphKey = const Value.absent(),
    this.selectedText = const Value.absent(),
    this.normalizedText = const Value.absent(),
    this.startOffset = const Value.absent(),
    this.endOffset = const Value.absent(),
    this.status = const Value.absent(),
    this.contentVersion = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VocabularyEntryTableCompanion.insert({
    required String id,
    required String passageKey,
    required String sentenceKey,
    required String paragraphKey,
    required String selectedText,
    required String normalizedText,
    required int startOffset,
    required int endOffset,
    required String status,
    required String contentVersion,
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       passageKey = Value(passageKey),
       sentenceKey = Value(sentenceKey),
       paragraphKey = Value(paragraphKey),
       selectedText = Value(selectedText),
       normalizedText = Value(normalizedText),
       startOffset = Value(startOffset),
       endOffset = Value(endOffset),
       status = Value(status),
       contentVersion = Value(contentVersion),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<VocabularyEntryRow> custom({
    Expression<String>? id,
    Expression<String>? passageKey,
    Expression<String>? sentenceKey,
    Expression<String>? paragraphKey,
    Expression<String>? selectedText,
    Expression<String>? normalizedText,
    Expression<int>? startOffset,
    Expression<int>? endOffset,
    Expression<String>? status,
    Expression<String>? contentVersion,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (passageKey != null) 'passage_key': passageKey,
      if (sentenceKey != null) 'sentence_key': sentenceKey,
      if (paragraphKey != null) 'paragraph_key': paragraphKey,
      if (selectedText != null) 'selected_text': selectedText,
      if (normalizedText != null) 'normalized_text': normalizedText,
      if (startOffset != null) 'start_offset': startOffset,
      if (endOffset != null) 'end_offset': endOffset,
      if (status != null) 'status': status,
      if (contentVersion != null) 'content_version': contentVersion,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VocabularyEntryTableCompanion copyWith({
    Value<String>? id,
    Value<String>? passageKey,
    Value<String>? sentenceKey,
    Value<String>? paragraphKey,
    Value<String>? selectedText,
    Value<String>? normalizedText,
    Value<int>? startOffset,
    Value<int>? endOffset,
    Value<String>? status,
    Value<String>? contentVersion,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return VocabularyEntryTableCompanion(
      id: id ?? this.id,
      passageKey: passageKey ?? this.passageKey,
      sentenceKey: sentenceKey ?? this.sentenceKey,
      paragraphKey: paragraphKey ?? this.paragraphKey,
      selectedText: selectedText ?? this.selectedText,
      normalizedText: normalizedText ?? this.normalizedText,
      startOffset: startOffset ?? this.startOffset,
      endOffset: endOffset ?? this.endOffset,
      status: status ?? this.status,
      contentVersion: contentVersion ?? this.contentVersion,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (passageKey.present) {
      map['passage_key'] = Variable<String>(passageKey.value);
    }
    if (sentenceKey.present) {
      map['sentence_key'] = Variable<String>(sentenceKey.value);
    }
    if (paragraphKey.present) {
      map['paragraph_key'] = Variable<String>(paragraphKey.value);
    }
    if (selectedText.present) {
      map['selected_text'] = Variable<String>(selectedText.value);
    }
    if (normalizedText.present) {
      map['normalized_text'] = Variable<String>(normalizedText.value);
    }
    if (startOffset.present) {
      map['start_offset'] = Variable<int>(startOffset.value);
    }
    if (endOffset.present) {
      map['end_offset'] = Variable<int>(endOffset.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (contentVersion.present) {
      map['content_version'] = Variable<String>(contentVersion.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VocabularyEntryTableCompanion(')
          ..write('id: $id, ')
          ..write('passageKey: $passageKey, ')
          ..write('sentenceKey: $sentenceKey, ')
          ..write('paragraphKey: $paragraphKey, ')
          ..write('selectedText: $selectedText, ')
          ..write('normalizedText: $normalizedText, ')
          ..write('startOffset: $startOffset, ')
          ..write('endOffset: $endOffset, ')
          ..write('status: $status, ')
          ..write('contentVersion: $contentVersion, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $QuestionChatMessageTableTable extends QuestionChatMessageTable
    with TableInfo<$QuestionChatMessageTableTable, QuestionChatMessageRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $QuestionChatMessageTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _passageKeyMeta = const VerificationMeta(
    'passageKey',
  );
  @override
  late final GeneratedColumn<String> passageKey = GeneratedColumn<String>(
    'passage_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _questionNumberMeta = const VerificationMeta(
    'questionNumber',
  );
  @override
  late final GeneratedColumn<int> questionNumber = GeneratedColumn<int>(
    'question_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
    'role',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contentMeta = const VerificationMeta(
    'content',
  );
  @override
  late final GeneratedColumn<String> content = GeneratedColumn<String>(
    'content',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _modelNameMeta = const VerificationMeta(
    'modelName',
  );
  @override
  late final GeneratedColumn<String> modelName = GeneratedColumn<String>(
    'model_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    passageKey,
    questionNumber,
    role,
    content,
    modelName,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'question_chat_message';
  @override
  VerificationContext validateIntegrity(
    Insertable<QuestionChatMessageRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('passage_key')) {
      context.handle(
        _passageKeyMeta,
        passageKey.isAcceptableOrUnknown(data['passage_key']!, _passageKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_passageKeyMeta);
    }
    if (data.containsKey('question_number')) {
      context.handle(
        _questionNumberMeta,
        questionNumber.isAcceptableOrUnknown(
          data['question_number']!,
          _questionNumberMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_questionNumberMeta);
    }
    if (data.containsKey('role')) {
      context.handle(
        _roleMeta,
        role.isAcceptableOrUnknown(data['role']!, _roleMeta),
      );
    } else if (isInserting) {
      context.missing(_roleMeta);
    }
    if (data.containsKey('content')) {
      context.handle(
        _contentMeta,
        content.isAcceptableOrUnknown(data['content']!, _contentMeta),
      );
    } else if (isInserting) {
      context.missing(_contentMeta);
    }
    if (data.containsKey('model_name')) {
      context.handle(
        _modelNameMeta,
        modelName.isAcceptableOrUnknown(data['model_name']!, _modelNameMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  QuestionChatMessageRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return QuestionChatMessageRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      passageKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}passage_key'],
      )!,
      questionNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}question_number'],
      )!,
      role: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role'],
      )!,
      content: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content'],
      )!,
      modelName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}model_name'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $QuestionChatMessageTableTable createAlias(String alias) {
    return $QuestionChatMessageTableTable(attachedDatabase, alias);
  }
}

class QuestionChatMessageRow extends DataClass
    implements Insertable<QuestionChatMessageRow> {
  final String id;
  final String passageKey;
  final int questionNumber;
  final String role;
  final String content;
  final String? modelName;
  final int createdAt;
  const QuestionChatMessageRow({
    required this.id,
    required this.passageKey,
    required this.questionNumber,
    required this.role,
    required this.content,
    this.modelName,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['passage_key'] = Variable<String>(passageKey);
    map['question_number'] = Variable<int>(questionNumber);
    map['role'] = Variable<String>(role);
    map['content'] = Variable<String>(content);
    if (!nullToAbsent || modelName != null) {
      map['model_name'] = Variable<String>(modelName);
    }
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  QuestionChatMessageTableCompanion toCompanion(bool nullToAbsent) {
    return QuestionChatMessageTableCompanion(
      id: Value(id),
      passageKey: Value(passageKey),
      questionNumber: Value(questionNumber),
      role: Value(role),
      content: Value(content),
      modelName: modelName == null && nullToAbsent
          ? const Value.absent()
          : Value(modelName),
      createdAt: Value(createdAt),
    );
  }

  factory QuestionChatMessageRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return QuestionChatMessageRow(
      id: serializer.fromJson<String>(json['id']),
      passageKey: serializer.fromJson<String>(json['passageKey']),
      questionNumber: serializer.fromJson<int>(json['questionNumber']),
      role: serializer.fromJson<String>(json['role']),
      content: serializer.fromJson<String>(json['content']),
      modelName: serializer.fromJson<String?>(json['modelName']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'passageKey': serializer.toJson<String>(passageKey),
      'questionNumber': serializer.toJson<int>(questionNumber),
      'role': serializer.toJson<String>(role),
      'content': serializer.toJson<String>(content),
      'modelName': serializer.toJson<String?>(modelName),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  QuestionChatMessageRow copyWith({
    String? id,
    String? passageKey,
    int? questionNumber,
    String? role,
    String? content,
    Value<String?> modelName = const Value.absent(),
    int? createdAt,
  }) => QuestionChatMessageRow(
    id: id ?? this.id,
    passageKey: passageKey ?? this.passageKey,
    questionNumber: questionNumber ?? this.questionNumber,
    role: role ?? this.role,
    content: content ?? this.content,
    modelName: modelName.present ? modelName.value : this.modelName,
    createdAt: createdAt ?? this.createdAt,
  );
  QuestionChatMessageRow copyWithCompanion(
    QuestionChatMessageTableCompanion data,
  ) {
    return QuestionChatMessageRow(
      id: data.id.present ? data.id.value : this.id,
      passageKey: data.passageKey.present
          ? data.passageKey.value
          : this.passageKey,
      questionNumber: data.questionNumber.present
          ? data.questionNumber.value
          : this.questionNumber,
      role: data.role.present ? data.role.value : this.role,
      content: data.content.present ? data.content.value : this.content,
      modelName: data.modelName.present ? data.modelName.value : this.modelName,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('QuestionChatMessageRow(')
          ..write('id: $id, ')
          ..write('passageKey: $passageKey, ')
          ..write('questionNumber: $questionNumber, ')
          ..write('role: $role, ')
          ..write('content: $content, ')
          ..write('modelName: $modelName, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    passageKey,
    questionNumber,
    role,
    content,
    modelName,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is QuestionChatMessageRow &&
          other.id == this.id &&
          other.passageKey == this.passageKey &&
          other.questionNumber == this.questionNumber &&
          other.role == this.role &&
          other.content == this.content &&
          other.modelName == this.modelName &&
          other.createdAt == this.createdAt);
}

class QuestionChatMessageTableCompanion
    extends UpdateCompanion<QuestionChatMessageRow> {
  final Value<String> id;
  final Value<String> passageKey;
  final Value<int> questionNumber;
  final Value<String> role;
  final Value<String> content;
  final Value<String?> modelName;
  final Value<int> createdAt;
  final Value<int> rowid;
  const QuestionChatMessageTableCompanion({
    this.id = const Value.absent(),
    this.passageKey = const Value.absent(),
    this.questionNumber = const Value.absent(),
    this.role = const Value.absent(),
    this.content = const Value.absent(),
    this.modelName = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  QuestionChatMessageTableCompanion.insert({
    required String id,
    required String passageKey,
    required int questionNumber,
    required String role,
    required String content,
    this.modelName = const Value.absent(),
    required int createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       passageKey = Value(passageKey),
       questionNumber = Value(questionNumber),
       role = Value(role),
       content = Value(content),
       createdAt = Value(createdAt);
  static Insertable<QuestionChatMessageRow> custom({
    Expression<String>? id,
    Expression<String>? passageKey,
    Expression<int>? questionNumber,
    Expression<String>? role,
    Expression<String>? content,
    Expression<String>? modelName,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (passageKey != null) 'passage_key': passageKey,
      if (questionNumber != null) 'question_number': questionNumber,
      if (role != null) 'role': role,
      if (content != null) 'content': content,
      if (modelName != null) 'model_name': modelName,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  QuestionChatMessageTableCompanion copyWith({
    Value<String>? id,
    Value<String>? passageKey,
    Value<int>? questionNumber,
    Value<String>? role,
    Value<String>? content,
    Value<String?>? modelName,
    Value<int>? createdAt,
    Value<int>? rowid,
  }) {
    return QuestionChatMessageTableCompanion(
      id: id ?? this.id,
      passageKey: passageKey ?? this.passageKey,
      questionNumber: questionNumber ?? this.questionNumber,
      role: role ?? this.role,
      content: content ?? this.content,
      modelName: modelName ?? this.modelName,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (passageKey.present) {
      map['passage_key'] = Variable<String>(passageKey.value);
    }
    if (questionNumber.present) {
      map['question_number'] = Variable<int>(questionNumber.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (content.present) {
      map['content'] = Variable<String>(content.value);
    }
    if (modelName.present) {
      map['model_name'] = Variable<String>(modelName.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('QuestionChatMessageTableCompanion(')
          ..write('id: $id, ')
          ..write('passageKey: $passageKey, ')
          ..write('questionNumber: $questionNumber, ')
          ..write('role: $role, ')
          ..write('content: $content, ')
          ..write('modelName: $modelName, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$ProgressDatabase extends GeneratedDatabase {
  _$ProgressDatabase(QueryExecutor e) : super(e);
  $ProgressDatabaseManager get managers => $ProgressDatabaseManager(this);
  late final $BookmarkTableTable bookmarkTable = $BookmarkTableTable(this);
  late final $ReadingProgressTableTable readingProgressTable =
      $ReadingProgressTableTable(this);
  late final $SettingsTableTable settingsTable = $SettingsTableTable(this);
  late final $AiConfigTableTable aiConfigTable = $AiConfigTableTable(this);
  late final $ExplanationCacheTableTable explanationCacheTable =
      $ExplanationCacheTableTable(this);
  late final $VocabularyEntryTableTable vocabularyEntryTable =
      $VocabularyEntryTableTable(this);
  late final $QuestionChatMessageTableTable questionChatMessageTable =
      $QuestionChatMessageTableTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    bookmarkTable,
    readingProgressTable,
    settingsTable,
    aiConfigTable,
    explanationCacheTable,
    vocabularyEntryTable,
    questionChatMessageTable,
  ];
}

typedef $$BookmarkTableTableCreateCompanionBuilder =
    BookmarkTableCompanion Function({
      Value<int> id,
      required String passageKey,
      required String paragraphKey,
      required int createdAt,
    });
typedef $$BookmarkTableTableUpdateCompanionBuilder =
    BookmarkTableCompanion Function({
      Value<int> id,
      Value<String> passageKey,
      Value<String> paragraphKey,
      Value<int> createdAt,
    });

class $$BookmarkTableTableFilterComposer
    extends Composer<_$ProgressDatabase, $BookmarkTableTable> {
  $$BookmarkTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get passageKey => $composableBuilder(
    column: $table.passageKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paragraphKey => $composableBuilder(
    column: $table.paragraphKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BookmarkTableTableOrderingComposer
    extends Composer<_$ProgressDatabase, $BookmarkTableTable> {
  $$BookmarkTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get passageKey => $composableBuilder(
    column: $table.passageKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paragraphKey => $composableBuilder(
    column: $table.paragraphKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BookmarkTableTableAnnotationComposer
    extends Composer<_$ProgressDatabase, $BookmarkTableTable> {
  $$BookmarkTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get passageKey => $composableBuilder(
    column: $table.passageKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get paragraphKey => $composableBuilder(
    column: $table.paragraphKey,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$BookmarkTableTableTableManager
    extends
        RootTableManager<
          _$ProgressDatabase,
          $BookmarkTableTable,
          BookmarkRow,
          $$BookmarkTableTableFilterComposer,
          $$BookmarkTableTableOrderingComposer,
          $$BookmarkTableTableAnnotationComposer,
          $$BookmarkTableTableCreateCompanionBuilder,
          $$BookmarkTableTableUpdateCompanionBuilder,
          (
            BookmarkRow,
            BaseReferences<
              _$ProgressDatabase,
              $BookmarkTableTable,
              BookmarkRow
            >,
          ),
          BookmarkRow,
          PrefetchHooks Function()
        > {
  $$BookmarkTableTableTableManager(
    _$ProgressDatabase db,
    $BookmarkTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BookmarkTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BookmarkTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BookmarkTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> passageKey = const Value.absent(),
                Value<String> paragraphKey = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
              }) => BookmarkTableCompanion(
                id: id,
                passageKey: passageKey,
                paragraphKey: paragraphKey,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String passageKey,
                required String paragraphKey,
                required int createdAt,
              }) => BookmarkTableCompanion.insert(
                id: id,
                passageKey: passageKey,
                paragraphKey: paragraphKey,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BookmarkTableTable, BookmarkRow>(table),
                  BaseReferences<
                    _$ProgressDatabase,
                    $BookmarkTableTable,
                    BookmarkRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BookmarkTableTableProcessedTableManager =
    ProcessedTableManager<
      _$ProgressDatabase,
      $BookmarkTableTable,
      BookmarkRow,
      $$BookmarkTableTableFilterComposer,
      $$BookmarkTableTableOrderingComposer,
      $$BookmarkTableTableAnnotationComposer,
      $$BookmarkTableTableCreateCompanionBuilder,
      $$BookmarkTableTableUpdateCompanionBuilder,
      (
        BookmarkRow,
        BaseReferences<_$ProgressDatabase, $BookmarkTableTable, BookmarkRow>,
      ),
      BookmarkRow,
      PrefetchHooks Function()
    >;
typedef $$ReadingProgressTableTableCreateCompanionBuilder =
    ReadingProgressTableCompanion Function({
      required String passageKey,
      Value<String?> lastParagraphKey,
      Value<String?> lastSentenceKey,
      Value<bool> isRead,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$ReadingProgressTableTableUpdateCompanionBuilder =
    ReadingProgressTableCompanion Function({
      Value<String> passageKey,
      Value<String?> lastParagraphKey,
      Value<String?> lastSentenceKey,
      Value<bool> isRead,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$ReadingProgressTableTableFilterComposer
    extends Composer<_$ProgressDatabase, $ReadingProgressTableTable> {
  $$ReadingProgressTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get passageKey => $composableBuilder(
    column: $table.passageKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastParagraphKey => $composableBuilder(
    column: $table.lastParagraphKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastSentenceKey => $composableBuilder(
    column: $table.lastSentenceKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isRead => $composableBuilder(
    column: $table.isRead,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReadingProgressTableTableOrderingComposer
    extends Composer<_$ProgressDatabase, $ReadingProgressTableTable> {
  $$ReadingProgressTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get passageKey => $composableBuilder(
    column: $table.passageKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastParagraphKey => $composableBuilder(
    column: $table.lastParagraphKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastSentenceKey => $composableBuilder(
    column: $table.lastSentenceKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isRead => $composableBuilder(
    column: $table.isRead,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReadingProgressTableTableAnnotationComposer
    extends Composer<_$ProgressDatabase, $ReadingProgressTableTable> {
  $$ReadingProgressTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get passageKey => $composableBuilder(
    column: $table.passageKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastParagraphKey => $composableBuilder(
    column: $table.lastParagraphKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastSentenceKey => $composableBuilder(
    column: $table.lastSentenceKey,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isRead =>
      $composableBuilder(column: $table.isRead, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ReadingProgressTableTableTableManager
    extends
        RootTableManager<
          _$ProgressDatabase,
          $ReadingProgressTableTable,
          ReadingProgressRow,
          $$ReadingProgressTableTableFilterComposer,
          $$ReadingProgressTableTableOrderingComposer,
          $$ReadingProgressTableTableAnnotationComposer,
          $$ReadingProgressTableTableCreateCompanionBuilder,
          $$ReadingProgressTableTableUpdateCompanionBuilder,
          (
            ReadingProgressRow,
            BaseReferences<
              _$ProgressDatabase,
              $ReadingProgressTableTable,
              ReadingProgressRow
            >,
          ),
          ReadingProgressRow,
          PrefetchHooks Function()
        > {
  $$ReadingProgressTableTableTableManager(
    _$ProgressDatabase db,
    $ReadingProgressTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReadingProgressTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReadingProgressTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ReadingProgressTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> passageKey = const Value.absent(),
                Value<String?> lastParagraphKey = const Value.absent(),
                Value<String?> lastSentenceKey = const Value.absent(),
                Value<bool> isRead = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReadingProgressTableCompanion(
                passageKey: passageKey,
                lastParagraphKey: lastParagraphKey,
                lastSentenceKey: lastSentenceKey,
                isRead: isRead,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String passageKey,
                Value<String?> lastParagraphKey = const Value.absent(),
                Value<String?> lastSentenceKey = const Value.absent(),
                Value<bool> isRead = const Value.absent(),
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ReadingProgressTableCompanion.insert(
                passageKey: passageKey,
                lastParagraphKey: lastParagraphKey,
                lastSentenceKey: lastSentenceKey,
                isRead: isRead,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ReadingProgressTableTable, ReadingProgressRow>(
                    table,
                  ),
                  BaseReferences<
                    _$ProgressDatabase,
                    $ReadingProgressTableTable,
                    ReadingProgressRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReadingProgressTableTableProcessedTableManager =
    ProcessedTableManager<
      _$ProgressDatabase,
      $ReadingProgressTableTable,
      ReadingProgressRow,
      $$ReadingProgressTableTableFilterComposer,
      $$ReadingProgressTableTableOrderingComposer,
      $$ReadingProgressTableTableAnnotationComposer,
      $$ReadingProgressTableTableCreateCompanionBuilder,
      $$ReadingProgressTableTableUpdateCompanionBuilder,
      (
        ReadingProgressRow,
        BaseReferences<
          _$ProgressDatabase,
          $ReadingProgressTableTable,
          ReadingProgressRow
        >,
      ),
      ReadingProgressRow,
      PrefetchHooks Function()
    >;
typedef $$SettingsTableTableCreateCompanionBuilder =
    SettingsTableCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$SettingsTableTableUpdateCompanionBuilder =
    SettingsTableCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$SettingsTableTableFilterComposer
    extends Composer<_$ProgressDatabase, $SettingsTableTable> {
  $$SettingsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SettingsTableTableOrderingComposer
    extends Composer<_$ProgressDatabase, $SettingsTableTable> {
  $$SettingsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SettingsTableTableAnnotationComposer
    extends Composer<_$ProgressDatabase, $SettingsTableTable> {
  $$SettingsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SettingsTableTableTableManager
    extends
        RootTableManager<
          _$ProgressDatabase,
          $SettingsTableTable,
          SettingsRow,
          $$SettingsTableTableFilterComposer,
          $$SettingsTableTableOrderingComposer,
          $$SettingsTableTableAnnotationComposer,
          $$SettingsTableTableCreateCompanionBuilder,
          $$SettingsTableTableUpdateCompanionBuilder,
          (
            SettingsRow,
            BaseReferences<
              _$ProgressDatabase,
              $SettingsTableTable,
              SettingsRow
            >,
          ),
          SettingsRow,
          PrefetchHooks Function()
        > {
  $$SettingsTableTableTableManager(
    _$ProgressDatabase db,
    $SettingsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettingsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettingsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SettingsTableCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => SettingsTableCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SettingsTableTable, SettingsRow>(table),
                  BaseReferences<
                    _$ProgressDatabase,
                    $SettingsTableTable,
                    SettingsRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SettingsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$ProgressDatabase,
      $SettingsTableTable,
      SettingsRow,
      $$SettingsTableTableFilterComposer,
      $$SettingsTableTableOrderingComposer,
      $$SettingsTableTableAnnotationComposer,
      $$SettingsTableTableCreateCompanionBuilder,
      $$SettingsTableTableUpdateCompanionBuilder,
      (
        SettingsRow,
        BaseReferences<_$ProgressDatabase, $SettingsTableTable, SettingsRow>,
      ),
      SettingsRow,
      PrefetchHooks Function()
    >;
typedef $$AiConfigTableTableCreateCompanionBuilder =
    AiConfigTableCompanion Function({
      required String id,
      required String name,
      required String baseUrl,
      required String model,
      Value<String> thinkingEffort,
      Value<bool> isActive,
      required int createdAt,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$AiConfigTableTableUpdateCompanionBuilder =
    AiConfigTableCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> baseUrl,
      Value<String> model,
      Value<String> thinkingEffort,
      Value<bool> isActive,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$AiConfigTableTableFilterComposer
    extends Composer<_$ProgressDatabase, $AiConfigTableTable> {
  $$AiConfigTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get baseUrl => $composableBuilder(
    column: $table.baseUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get model => $composableBuilder(
    column: $table.model,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get thinkingEffort => $composableBuilder(
    column: $table.thinkingEffort,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AiConfigTableTableOrderingComposer
    extends Composer<_$ProgressDatabase, $AiConfigTableTable> {
  $$AiConfigTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get baseUrl => $composableBuilder(
    column: $table.baseUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get model => $composableBuilder(
    column: $table.model,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get thinkingEffort => $composableBuilder(
    column: $table.thinkingEffort,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AiConfigTableTableAnnotationComposer
    extends Composer<_$ProgressDatabase, $AiConfigTableTable> {
  $$AiConfigTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get baseUrl =>
      $composableBuilder(column: $table.baseUrl, builder: (column) => column);

  GeneratedColumn<String> get model =>
      $composableBuilder(column: $table.model, builder: (column) => column);

  GeneratedColumn<String> get thinkingEffort => $composableBuilder(
    column: $table.thinkingEffort,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$AiConfigTableTableTableManager
    extends
        RootTableManager<
          _$ProgressDatabase,
          $AiConfigTableTable,
          AiConfigRow,
          $$AiConfigTableTableFilterComposer,
          $$AiConfigTableTableOrderingComposer,
          $$AiConfigTableTableAnnotationComposer,
          $$AiConfigTableTableCreateCompanionBuilder,
          $$AiConfigTableTableUpdateCompanionBuilder,
          (
            AiConfigRow,
            BaseReferences<
              _$ProgressDatabase,
              $AiConfigTableTable,
              AiConfigRow
            >,
          ),
          AiConfigRow,
          PrefetchHooks Function()
        > {
  $$AiConfigTableTableTableManager(
    _$ProgressDatabase db,
    $AiConfigTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AiConfigTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AiConfigTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AiConfigTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> baseUrl = const Value.absent(),
                Value<String> model = const Value.absent(),
                Value<String> thinkingEffort = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AiConfigTableCompanion(
                id: id,
                name: name,
                baseUrl: baseUrl,
                model: model,
                thinkingEffort: thinkingEffort,
                isActive: isActive,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String baseUrl,
                required String model,
                Value<String> thinkingEffort = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => AiConfigTableCompanion.insert(
                id: id,
                name: name,
                baseUrl: baseUrl,
                model: model,
                thinkingEffort: thinkingEffort,
                isActive: isActive,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AiConfigTableTable, AiConfigRow>(table),
                  BaseReferences<
                    _$ProgressDatabase,
                    $AiConfigTableTable,
                    AiConfigRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AiConfigTableTableProcessedTableManager =
    ProcessedTableManager<
      _$ProgressDatabase,
      $AiConfigTableTable,
      AiConfigRow,
      $$AiConfigTableTableFilterComposer,
      $$AiConfigTableTableOrderingComposer,
      $$AiConfigTableTableAnnotationComposer,
      $$AiConfigTableTableCreateCompanionBuilder,
      $$AiConfigTableTableUpdateCompanionBuilder,
      (
        AiConfigRow,
        BaseReferences<_$ProgressDatabase, $AiConfigTableTable, AiConfigRow>,
      ),
      AiConfigRow,
      PrefetchHooks Function()
    >;
typedef $$ExplanationCacheTableTableCreateCompanionBuilder =
    ExplanationCacheTableCompanion Function({
      required String id,
      required String passageKey,
      required String sentenceKey,
      required String paragraphKey,
      required String selectedText,
      required String normalizedText,
      required String lemma,
      required String contextMeaning,
      Value<String?> morphology,
      Value<String?> usage,
      Value<String?> reasoning,
      Value<int?> reasoningMs,
      required String modelName,
      required String thinkingEffort,
      required String contentVersion,
      required int createdAt,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$ExplanationCacheTableTableUpdateCompanionBuilder =
    ExplanationCacheTableCompanion Function({
      Value<String> id,
      Value<String> passageKey,
      Value<String> sentenceKey,
      Value<String> paragraphKey,
      Value<String> selectedText,
      Value<String> normalizedText,
      Value<String> lemma,
      Value<String> contextMeaning,
      Value<String?> morphology,
      Value<String?> usage,
      Value<String?> reasoning,
      Value<int?> reasoningMs,
      Value<String> modelName,
      Value<String> thinkingEffort,
      Value<String> contentVersion,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$ExplanationCacheTableTableFilterComposer
    extends Composer<_$ProgressDatabase, $ExplanationCacheTableTable> {
  $$ExplanationCacheTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get passageKey => $composableBuilder(
    column: $table.passageKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sentenceKey => $composableBuilder(
    column: $table.sentenceKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paragraphKey => $composableBuilder(
    column: $table.paragraphKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get selectedText => $composableBuilder(
    column: $table.selectedText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get normalizedText => $composableBuilder(
    column: $table.normalizedText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lemma => $composableBuilder(
    column: $table.lemma,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contextMeaning => $composableBuilder(
    column: $table.contextMeaning,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get morphology => $composableBuilder(
    column: $table.morphology,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get usage => $composableBuilder(
    column: $table.usage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reasoning => $composableBuilder(
    column: $table.reasoning,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reasoningMs => $composableBuilder(
    column: $table.reasoningMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get modelName => $composableBuilder(
    column: $table.modelName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get thinkingEffort => $composableBuilder(
    column: $table.thinkingEffort,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contentVersion => $composableBuilder(
    column: $table.contentVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ExplanationCacheTableTableOrderingComposer
    extends Composer<_$ProgressDatabase, $ExplanationCacheTableTable> {
  $$ExplanationCacheTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get passageKey => $composableBuilder(
    column: $table.passageKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sentenceKey => $composableBuilder(
    column: $table.sentenceKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paragraphKey => $composableBuilder(
    column: $table.paragraphKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get selectedText => $composableBuilder(
    column: $table.selectedText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get normalizedText => $composableBuilder(
    column: $table.normalizedText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lemma => $composableBuilder(
    column: $table.lemma,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contextMeaning => $composableBuilder(
    column: $table.contextMeaning,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get morphology => $composableBuilder(
    column: $table.morphology,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get usage => $composableBuilder(
    column: $table.usage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reasoning => $composableBuilder(
    column: $table.reasoning,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reasoningMs => $composableBuilder(
    column: $table.reasoningMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get modelName => $composableBuilder(
    column: $table.modelName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get thinkingEffort => $composableBuilder(
    column: $table.thinkingEffort,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contentVersion => $composableBuilder(
    column: $table.contentVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ExplanationCacheTableTableAnnotationComposer
    extends Composer<_$ProgressDatabase, $ExplanationCacheTableTable> {
  $$ExplanationCacheTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get passageKey => $composableBuilder(
    column: $table.passageKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sentenceKey => $composableBuilder(
    column: $table.sentenceKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get paragraphKey => $composableBuilder(
    column: $table.paragraphKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get selectedText => $composableBuilder(
    column: $table.selectedText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get normalizedText => $composableBuilder(
    column: $table.normalizedText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lemma =>
      $composableBuilder(column: $table.lemma, builder: (column) => column);

  GeneratedColumn<String> get contextMeaning => $composableBuilder(
    column: $table.contextMeaning,
    builder: (column) => column,
  );

  GeneratedColumn<String> get morphology => $composableBuilder(
    column: $table.morphology,
    builder: (column) => column,
  );

  GeneratedColumn<String> get usage =>
      $composableBuilder(column: $table.usage, builder: (column) => column);

  GeneratedColumn<String> get reasoning =>
      $composableBuilder(column: $table.reasoning, builder: (column) => column);

  GeneratedColumn<int> get reasoningMs => $composableBuilder(
    column: $table.reasoningMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get modelName =>
      $composableBuilder(column: $table.modelName, builder: (column) => column);

  GeneratedColumn<String> get thinkingEffort => $composableBuilder(
    column: $table.thinkingEffort,
    builder: (column) => column,
  );

  GeneratedColumn<String> get contentVersion => $composableBuilder(
    column: $table.contentVersion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ExplanationCacheTableTableTableManager
    extends
        RootTableManager<
          _$ProgressDatabase,
          $ExplanationCacheTableTable,
          ExplanationCacheRow,
          $$ExplanationCacheTableTableFilterComposer,
          $$ExplanationCacheTableTableOrderingComposer,
          $$ExplanationCacheTableTableAnnotationComposer,
          $$ExplanationCacheTableTableCreateCompanionBuilder,
          $$ExplanationCacheTableTableUpdateCompanionBuilder,
          (
            ExplanationCacheRow,
            BaseReferences<
              _$ProgressDatabase,
              $ExplanationCacheTableTable,
              ExplanationCacheRow
            >,
          ),
          ExplanationCacheRow,
          PrefetchHooks Function()
        > {
  $$ExplanationCacheTableTableTableManager(
    _$ProgressDatabase db,
    $ExplanationCacheTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ExplanationCacheTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$ExplanationCacheTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ExplanationCacheTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> passageKey = const Value.absent(),
                Value<String> sentenceKey = const Value.absent(),
                Value<String> paragraphKey = const Value.absent(),
                Value<String> selectedText = const Value.absent(),
                Value<String> normalizedText = const Value.absent(),
                Value<String> lemma = const Value.absent(),
                Value<String> contextMeaning = const Value.absent(),
                Value<String?> morphology = const Value.absent(),
                Value<String?> usage = const Value.absent(),
                Value<String?> reasoning = const Value.absent(),
                Value<int?> reasoningMs = const Value.absent(),
                Value<String> modelName = const Value.absent(),
                Value<String> thinkingEffort = const Value.absent(),
                Value<String> contentVersion = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ExplanationCacheTableCompanion(
                id: id,
                passageKey: passageKey,
                sentenceKey: sentenceKey,
                paragraphKey: paragraphKey,
                selectedText: selectedText,
                normalizedText: normalizedText,
                lemma: lemma,
                contextMeaning: contextMeaning,
                morphology: morphology,
                usage: usage,
                reasoning: reasoning,
                reasoningMs: reasoningMs,
                modelName: modelName,
                thinkingEffort: thinkingEffort,
                contentVersion: contentVersion,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String passageKey,
                required String sentenceKey,
                required String paragraphKey,
                required String selectedText,
                required String normalizedText,
                required String lemma,
                required String contextMeaning,
                Value<String?> morphology = const Value.absent(),
                Value<String?> usage = const Value.absent(),
                Value<String?> reasoning = const Value.absent(),
                Value<int?> reasoningMs = const Value.absent(),
                required String modelName,
                required String thinkingEffort,
                required String contentVersion,
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ExplanationCacheTableCompanion.insert(
                id: id,
                passageKey: passageKey,
                sentenceKey: sentenceKey,
                paragraphKey: paragraphKey,
                selectedText: selectedText,
                normalizedText: normalizedText,
                lemma: lemma,
                contextMeaning: contextMeaning,
                morphology: morphology,
                usage: usage,
                reasoning: reasoning,
                reasoningMs: reasoningMs,
                modelName: modelName,
                thinkingEffort: thinkingEffort,
                contentVersion: contentVersion,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ExplanationCacheTableTable, ExplanationCacheRow>(
                    table,
                  ),
                  BaseReferences<
                    _$ProgressDatabase,
                    $ExplanationCacheTableTable,
                    ExplanationCacheRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ExplanationCacheTableTableProcessedTableManager =
    ProcessedTableManager<
      _$ProgressDatabase,
      $ExplanationCacheTableTable,
      ExplanationCacheRow,
      $$ExplanationCacheTableTableFilterComposer,
      $$ExplanationCacheTableTableOrderingComposer,
      $$ExplanationCacheTableTableAnnotationComposer,
      $$ExplanationCacheTableTableCreateCompanionBuilder,
      $$ExplanationCacheTableTableUpdateCompanionBuilder,
      (
        ExplanationCacheRow,
        BaseReferences<
          _$ProgressDatabase,
          $ExplanationCacheTableTable,
          ExplanationCacheRow
        >,
      ),
      ExplanationCacheRow,
      PrefetchHooks Function()
    >;
typedef $$VocabularyEntryTableTableCreateCompanionBuilder =
    VocabularyEntryTableCompanion Function({
      required String id,
      required String passageKey,
      required String sentenceKey,
      required String paragraphKey,
      required String selectedText,
      required String normalizedText,
      required int startOffset,
      required int endOffset,
      required String status,
      required String contentVersion,
      required int createdAt,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$VocabularyEntryTableTableUpdateCompanionBuilder =
    VocabularyEntryTableCompanion Function({
      Value<String> id,
      Value<String> passageKey,
      Value<String> sentenceKey,
      Value<String> paragraphKey,
      Value<String> selectedText,
      Value<String> normalizedText,
      Value<int> startOffset,
      Value<int> endOffset,
      Value<String> status,
      Value<String> contentVersion,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$VocabularyEntryTableTableFilterComposer
    extends Composer<_$ProgressDatabase, $VocabularyEntryTableTable> {
  $$VocabularyEntryTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get passageKey => $composableBuilder(
    column: $table.passageKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sentenceKey => $composableBuilder(
    column: $table.sentenceKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paragraphKey => $composableBuilder(
    column: $table.paragraphKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get selectedText => $composableBuilder(
    column: $table.selectedText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get normalizedText => $composableBuilder(
    column: $table.normalizedText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startOffset => $composableBuilder(
    column: $table.startOffset,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endOffset => $composableBuilder(
    column: $table.endOffset,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contentVersion => $composableBuilder(
    column: $table.contentVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$VocabularyEntryTableTableOrderingComposer
    extends Composer<_$ProgressDatabase, $VocabularyEntryTableTable> {
  $$VocabularyEntryTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get passageKey => $composableBuilder(
    column: $table.passageKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sentenceKey => $composableBuilder(
    column: $table.sentenceKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paragraphKey => $composableBuilder(
    column: $table.paragraphKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get selectedText => $composableBuilder(
    column: $table.selectedText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get normalizedText => $composableBuilder(
    column: $table.normalizedText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startOffset => $composableBuilder(
    column: $table.startOffset,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endOffset => $composableBuilder(
    column: $table.endOffset,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contentVersion => $composableBuilder(
    column: $table.contentVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$VocabularyEntryTableTableAnnotationComposer
    extends Composer<_$ProgressDatabase, $VocabularyEntryTableTable> {
  $$VocabularyEntryTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get passageKey => $composableBuilder(
    column: $table.passageKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sentenceKey => $composableBuilder(
    column: $table.sentenceKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get paragraphKey => $composableBuilder(
    column: $table.paragraphKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get selectedText => $composableBuilder(
    column: $table.selectedText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get normalizedText => $composableBuilder(
    column: $table.normalizedText,
    builder: (column) => column,
  );

  GeneratedColumn<int> get startOffset => $composableBuilder(
    column: $table.startOffset,
    builder: (column) => column,
  );

  GeneratedColumn<int> get endOffset =>
      $composableBuilder(column: $table.endOffset, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get contentVersion => $composableBuilder(
    column: $table.contentVersion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$VocabularyEntryTableTableTableManager
    extends
        RootTableManager<
          _$ProgressDatabase,
          $VocabularyEntryTableTable,
          VocabularyEntryRow,
          $$VocabularyEntryTableTableFilterComposer,
          $$VocabularyEntryTableTableOrderingComposer,
          $$VocabularyEntryTableTableAnnotationComposer,
          $$VocabularyEntryTableTableCreateCompanionBuilder,
          $$VocabularyEntryTableTableUpdateCompanionBuilder,
          (
            VocabularyEntryRow,
            BaseReferences<
              _$ProgressDatabase,
              $VocabularyEntryTableTable,
              VocabularyEntryRow
            >,
          ),
          VocabularyEntryRow,
          PrefetchHooks Function()
        > {
  $$VocabularyEntryTableTableTableManager(
    _$ProgressDatabase db,
    $VocabularyEntryTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VocabularyEntryTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$VocabularyEntryTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$VocabularyEntryTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> passageKey = const Value.absent(),
                Value<String> sentenceKey = const Value.absent(),
                Value<String> paragraphKey = const Value.absent(),
                Value<String> selectedText = const Value.absent(),
                Value<String> normalizedText = const Value.absent(),
                Value<int> startOffset = const Value.absent(),
                Value<int> endOffset = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> contentVersion = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VocabularyEntryTableCompanion(
                id: id,
                passageKey: passageKey,
                sentenceKey: sentenceKey,
                paragraphKey: paragraphKey,
                selectedText: selectedText,
                normalizedText: normalizedText,
                startOffset: startOffset,
                endOffset: endOffset,
                status: status,
                contentVersion: contentVersion,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String passageKey,
                required String sentenceKey,
                required String paragraphKey,
                required String selectedText,
                required String normalizedText,
                required int startOffset,
                required int endOffset,
                required String status,
                required String contentVersion,
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => VocabularyEntryTableCompanion.insert(
                id: id,
                passageKey: passageKey,
                sentenceKey: sentenceKey,
                paragraphKey: paragraphKey,
                selectedText: selectedText,
                normalizedText: normalizedText,
                startOffset: startOffset,
                endOffset: endOffset,
                status: status,
                contentVersion: contentVersion,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$VocabularyEntryTableTable, VocabularyEntryRow>(
                    table,
                  ),
                  BaseReferences<
                    _$ProgressDatabase,
                    $VocabularyEntryTableTable,
                    VocabularyEntryRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$VocabularyEntryTableTableProcessedTableManager =
    ProcessedTableManager<
      _$ProgressDatabase,
      $VocabularyEntryTableTable,
      VocabularyEntryRow,
      $$VocabularyEntryTableTableFilterComposer,
      $$VocabularyEntryTableTableOrderingComposer,
      $$VocabularyEntryTableTableAnnotationComposer,
      $$VocabularyEntryTableTableCreateCompanionBuilder,
      $$VocabularyEntryTableTableUpdateCompanionBuilder,
      (
        VocabularyEntryRow,
        BaseReferences<
          _$ProgressDatabase,
          $VocabularyEntryTableTable,
          VocabularyEntryRow
        >,
      ),
      VocabularyEntryRow,
      PrefetchHooks Function()
    >;
typedef $$QuestionChatMessageTableTableCreateCompanionBuilder =
    QuestionChatMessageTableCompanion Function({
      required String id,
      required String passageKey,
      required int questionNumber,
      required String role,
      required String content,
      Value<String?> modelName,
      required int createdAt,
      Value<int> rowid,
    });
typedef $$QuestionChatMessageTableTableUpdateCompanionBuilder =
    QuestionChatMessageTableCompanion Function({
      Value<String> id,
      Value<String> passageKey,
      Value<int> questionNumber,
      Value<String> role,
      Value<String> content,
      Value<String?> modelName,
      Value<int> createdAt,
      Value<int> rowid,
    });

class $$QuestionChatMessageTableTableFilterComposer
    extends Composer<_$ProgressDatabase, $QuestionChatMessageTableTable> {
  $$QuestionChatMessageTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get passageKey => $composableBuilder(
    column: $table.passageKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get questionNumber => $composableBuilder(
    column: $table.questionNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get modelName => $composableBuilder(
    column: $table.modelName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$QuestionChatMessageTableTableOrderingComposer
    extends Composer<_$ProgressDatabase, $QuestionChatMessageTableTable> {
  $$QuestionChatMessageTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get passageKey => $composableBuilder(
    column: $table.passageKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get questionNumber => $composableBuilder(
    column: $table.questionNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get modelName => $composableBuilder(
    column: $table.modelName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$QuestionChatMessageTableTableAnnotationComposer
    extends Composer<_$ProgressDatabase, $QuestionChatMessageTableTable> {
  $$QuestionChatMessageTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get passageKey => $composableBuilder(
    column: $table.passageKey,
    builder: (column) => column,
  );

  GeneratedColumn<int> get questionNumber => $composableBuilder(
    column: $table.questionNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get content =>
      $composableBuilder(column: $table.content, builder: (column) => column);

  GeneratedColumn<String> get modelName =>
      $composableBuilder(column: $table.modelName, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$QuestionChatMessageTableTableTableManager
    extends
        RootTableManager<
          _$ProgressDatabase,
          $QuestionChatMessageTableTable,
          QuestionChatMessageRow,
          $$QuestionChatMessageTableTableFilterComposer,
          $$QuestionChatMessageTableTableOrderingComposer,
          $$QuestionChatMessageTableTableAnnotationComposer,
          $$QuestionChatMessageTableTableCreateCompanionBuilder,
          $$QuestionChatMessageTableTableUpdateCompanionBuilder,
          (
            QuestionChatMessageRow,
            BaseReferences<
              _$ProgressDatabase,
              $QuestionChatMessageTableTable,
              QuestionChatMessageRow
            >,
          ),
          QuestionChatMessageRow,
          PrefetchHooks Function()
        > {
  $$QuestionChatMessageTableTableTableManager(
    _$ProgressDatabase db,
    $QuestionChatMessageTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$QuestionChatMessageTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$QuestionChatMessageTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$QuestionChatMessageTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> passageKey = const Value.absent(),
                Value<int> questionNumber = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<String> content = const Value.absent(),
                Value<String?> modelName = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => QuestionChatMessageTableCompanion(
                id: id,
                passageKey: passageKey,
                questionNumber: questionNumber,
                role: role,
                content: content,
                modelName: modelName,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String passageKey,
                required int questionNumber,
                required String role,
                required String content,
                Value<String?> modelName = const Value.absent(),
                required int createdAt,
                Value<int> rowid = const Value.absent(),
              }) => QuestionChatMessageTableCompanion.insert(
                id: id,
                passageKey: passageKey,
                questionNumber: questionNumber,
                role: role,
                content: content,
                modelName: modelName,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $QuestionChatMessageTableTable,
                    QuestionChatMessageRow
                  >(table),
                  BaseReferences<
                    _$ProgressDatabase,
                    $QuestionChatMessageTableTable,
                    QuestionChatMessageRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$QuestionChatMessageTableTableProcessedTableManager =
    ProcessedTableManager<
      _$ProgressDatabase,
      $QuestionChatMessageTableTable,
      QuestionChatMessageRow,
      $$QuestionChatMessageTableTableFilterComposer,
      $$QuestionChatMessageTableTableOrderingComposer,
      $$QuestionChatMessageTableTableAnnotationComposer,
      $$QuestionChatMessageTableTableCreateCompanionBuilder,
      $$QuestionChatMessageTableTableUpdateCompanionBuilder,
      (
        QuestionChatMessageRow,
        BaseReferences<
          _$ProgressDatabase,
          $QuestionChatMessageTableTable,
          QuestionChatMessageRow
        >,
      ),
      QuestionChatMessageRow,
      PrefetchHooks Function()
    >;

class $ProgressDatabaseManager {
  final _$ProgressDatabase _db;
  $ProgressDatabaseManager(this._db);
  $$BookmarkTableTableTableManager get bookmarkTable =>
      $$BookmarkTableTableTableManager(_db, _db.bookmarkTable);
  $$ReadingProgressTableTableTableManager get readingProgressTable =>
      $$ReadingProgressTableTableTableManager(_db, _db.readingProgressTable);
  $$SettingsTableTableTableManager get settingsTable =>
      $$SettingsTableTableTableManager(_db, _db.settingsTable);
  $$AiConfigTableTableTableManager get aiConfigTable =>
      $$AiConfigTableTableTableManager(_db, _db.aiConfigTable);
  $$ExplanationCacheTableTableTableManager get explanationCacheTable =>
      $$ExplanationCacheTableTableTableManager(_db, _db.explanationCacheTable);
  $$VocabularyEntryTableTableTableManager get vocabularyEntryTable =>
      $$VocabularyEntryTableTableTableManager(_db, _db.vocabularyEntryTable);
  $$QuestionChatMessageTableTableTableManager get questionChatMessageTable =>
      $$QuestionChatMessageTableTableTableManager(
        _db,
        _db.questionChatMessageTable,
      );
}

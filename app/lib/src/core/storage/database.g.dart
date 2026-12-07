// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $SessionsTable extends Sessions with TableInfo<$SessionsTable, Session> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessionsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endedAtMeta = const VerificationMeta(
    'endedAt',
  );
  @override
  late final GeneratedColumn<DateTime> endedAt = GeneratedColumn<DateTime>(
    'ended_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _gigTitleMeta = const VerificationMeta(
    'gigTitle',
  );
  @override
  late final GeneratedColumn<String> gigTitle = GeneratedColumn<String>(
    'gig_title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _calendarEventIdMeta = const VerificationMeta(
    'calendarEventId',
  );
  @override
  late final GeneratedColumn<String> calendarEventId = GeneratedColumn<String>(
    'calendar_event_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _scaleVersionMeta = const VerificationMeta(
    'scaleVersion',
  );
  @override
  late final GeneratedColumn<int> scaleVersion = GeneratedColumn<int>(
    'scale_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    startedAt,
    endedAt,
    gigTitle,
    calendarEventId,
    scaleVersion,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<Session> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('ended_at')) {
      context.handle(
        _endedAtMeta,
        endedAt.isAcceptableOrUnknown(data['ended_at']!, _endedAtMeta),
      );
    }
    if (data.containsKey('gig_title')) {
      context.handle(
        _gigTitleMeta,
        gigTitle.isAcceptableOrUnknown(data['gig_title']!, _gigTitleMeta),
      );
    }
    if (data.containsKey('calendar_event_id')) {
      context.handle(
        _calendarEventIdMeta,
        calendarEventId.isAcceptableOrUnknown(
          data['calendar_event_id']!,
          _calendarEventIdMeta,
        ),
      );
    }
    if (data.containsKey('scale_version')) {
      context.handle(
        _scaleVersionMeta,
        scaleVersion.isAcceptableOrUnknown(
          data['scale_version']!,
          _scaleVersionMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Session map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Session(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      )!,
      endedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}ended_at'],
      ),
      gigTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}gig_title'],
      ),
      calendarEventId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}calendar_event_id'],
      ),
      scaleVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}scale_version'],
      )!,
    );
  }

  @override
  $SessionsTable createAlias(String alias) {
    return $SessionsTable(attachedDatabase, alias);
  }
}

class Session extends DataClass implements Insertable<Session> {
  /// Row id.
  final int id;

  /// Wall-clock start.
  final DateTime startedAt;

  /// Wall-clock end; null while recording.
  final DateTime? endedAt;

  /// Gig tag: calendar event title or a hand-entered label.
  final String? gigTitle;

  /// Linked calendar event id, if any.
  final String? calendarEventId;

  /// Level scale version; 1 for rows migrated from schema 1.
  final int scaleVersion;
  const Session({
    required this.id,
    required this.startedAt,
    this.endedAt,
    this.gigTitle,
    this.calendarEventId,
    required this.scaleVersion,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['started_at'] = Variable<DateTime>(startedAt);
    if (!nullToAbsent || endedAt != null) {
      map['ended_at'] = Variable<DateTime>(endedAt);
    }
    if (!nullToAbsent || gigTitle != null) {
      map['gig_title'] = Variable<String>(gigTitle);
    }
    if (!nullToAbsent || calendarEventId != null) {
      map['calendar_event_id'] = Variable<String>(calendarEventId);
    }
    map['scale_version'] = Variable<int>(scaleVersion);
    return map;
  }

  SessionsCompanion toCompanion(bool nullToAbsent) {
    return SessionsCompanion(
      id: Value(id),
      startedAt: Value(startedAt),
      endedAt: endedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(endedAt),
      gigTitle: gigTitle == null && nullToAbsent
          ? const Value.absent()
          : Value(gigTitle),
      calendarEventId: calendarEventId == null && nullToAbsent
          ? const Value.absent()
          : Value(calendarEventId),
      scaleVersion: Value(scaleVersion),
    );
  }

  factory Session.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Session(
      id: serializer.fromJson<int>(json['id']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      endedAt: serializer.fromJson<DateTime?>(json['endedAt']),
      gigTitle: serializer.fromJson<String?>(json['gigTitle']),
      calendarEventId: serializer.fromJson<String?>(json['calendarEventId']),
      scaleVersion: serializer.fromJson<int>(json['scaleVersion']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'endedAt': serializer.toJson<DateTime?>(endedAt),
      'gigTitle': serializer.toJson<String?>(gigTitle),
      'calendarEventId': serializer.toJson<String?>(calendarEventId),
      'scaleVersion': serializer.toJson<int>(scaleVersion),
    };
  }

  Session copyWith({
    int? id,
    DateTime? startedAt,
    Value<DateTime?> endedAt = const Value.absent(),
    Value<String?> gigTitle = const Value.absent(),
    Value<String?> calendarEventId = const Value.absent(),
    int? scaleVersion,
  }) => Session(
    id: id ?? this.id,
    startedAt: startedAt ?? this.startedAt,
    endedAt: endedAt.present ? endedAt.value : this.endedAt,
    gigTitle: gigTitle.present ? gigTitle.value : this.gigTitle,
    calendarEventId: calendarEventId.present
        ? calendarEventId.value
        : this.calendarEventId,
    scaleVersion: scaleVersion ?? this.scaleVersion,
  );
  Session copyWithCompanion(SessionsCompanion data) {
    return Session(
      id: data.id.present ? data.id.value : this.id,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      endedAt: data.endedAt.present ? data.endedAt.value : this.endedAt,
      gigTitle: data.gigTitle.present ? data.gigTitle.value : this.gigTitle,
      calendarEventId: data.calendarEventId.present
          ? data.calendarEventId.value
          : this.calendarEventId,
      scaleVersion: data.scaleVersion.present
          ? data.scaleVersion.value
          : this.scaleVersion,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Session(')
          ..write('id: $id, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('gigTitle: $gigTitle, ')
          ..write('calendarEventId: $calendarEventId, ')
          ..write('scaleVersion: $scaleVersion')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    startedAt,
    endedAt,
    gigTitle,
    calendarEventId,
    scaleVersion,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Session &&
          other.id == this.id &&
          other.startedAt == this.startedAt &&
          other.endedAt == this.endedAt &&
          other.gigTitle == this.gigTitle &&
          other.calendarEventId == this.calendarEventId &&
          other.scaleVersion == this.scaleVersion);
}

class SessionsCompanion extends UpdateCompanion<Session> {
  final Value<int> id;
  final Value<DateTime> startedAt;
  final Value<DateTime?> endedAt;
  final Value<String?> gigTitle;
  final Value<String?> calendarEventId;
  final Value<int> scaleVersion;
  const SessionsCompanion({
    this.id = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.endedAt = const Value.absent(),
    this.gigTitle = const Value.absent(),
    this.calendarEventId = const Value.absent(),
    this.scaleVersion = const Value.absent(),
  });
  SessionsCompanion.insert({
    this.id = const Value.absent(),
    required DateTime startedAt,
    this.endedAt = const Value.absent(),
    this.gigTitle = const Value.absent(),
    this.calendarEventId = const Value.absent(),
    this.scaleVersion = const Value.absent(),
  }) : startedAt = Value(startedAt);
  static Insertable<Session> custom({
    Expression<int>? id,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? endedAt,
    Expression<String>? gigTitle,
    Expression<String>? calendarEventId,
    Expression<int>? scaleVersion,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (startedAt != null) 'started_at': startedAt,
      if (endedAt != null) 'ended_at': endedAt,
      if (gigTitle != null) 'gig_title': gigTitle,
      if (calendarEventId != null) 'calendar_event_id': calendarEventId,
      if (scaleVersion != null) 'scale_version': scaleVersion,
    });
  }

  SessionsCompanion copyWith({
    Value<int>? id,
    Value<DateTime>? startedAt,
    Value<DateTime?>? endedAt,
    Value<String?>? gigTitle,
    Value<String?>? calendarEventId,
    Value<int>? scaleVersion,
  }) {
    return SessionsCompanion(
      id: id ?? this.id,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      gigTitle: gigTitle ?? this.gigTitle,
      calendarEventId: calendarEventId ?? this.calendarEventId,
      scaleVersion: scaleVersion ?? this.scaleVersion,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (endedAt.present) {
      map['ended_at'] = Variable<DateTime>(endedAt.value);
    }
    if (gigTitle.present) {
      map['gig_title'] = Variable<String>(gigTitle.value);
    }
    if (calendarEventId.present) {
      map['calendar_event_id'] = Variable<String>(calendarEventId.value);
    }
    if (scaleVersion.present) {
      map['scale_version'] = Variable<int>(scaleVersion.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionsCompanion(')
          ..write('id: $id, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('gigTitle: $gigTitle, ')
          ..write('calendarEventId: $calendarEventId, ')
          ..write('scaleVersion: $scaleVersion')
          ..write(')'))
        .toString();
  }
}

class $LevelSamplesTable extends LevelSamples
    with TableInfo<$LevelSamplesTable, LevelSample> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LevelSamplesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<int> sessionId = GeneratedColumn<int>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sessions (id)',
    ),
  );
  static const VerificationMeta _offsetSecondsMeta = const VerificationMeta(
    'offsetSeconds',
  );
  @override
  late final GeneratedColumn<int> offsetSeconds = GeneratedColumn<int>(
    'offset_seconds',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _instantAMeta = const VerificationMeta(
    'instantA',
  );
  @override
  late final GeneratedColumn<double> instantA = GeneratedColumn<double>(
    'instant_a',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _leqMeta = const VerificationMeta('leq');
  @override
  late final GeneratedColumn<double> leq = GeneratedColumn<double>(
    'leq',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _peakCMeta = const VerificationMeta('peakC');
  @override
  late final GeneratedColumn<double> peakC = GeneratedColumn<double>(
    'peak_c',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceMeta = const VerificationMeta('device');
  @override
  late final GeneratedColumn<String> device = GeneratedColumn<String>(
    'device',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ancModeMeta = const VerificationMeta(
    'ancMode',
  );
  @override
  late final GeneratedColumn<String> ancMode = GeneratedColumn<String>(
    'anc_mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _calibratedMeta = const VerificationMeta(
    'calibrated',
  );
  @override
  late final GeneratedColumn<bool> calibrated = GeneratedColumn<bool>(
    'calibrated',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("calibrated" IN (0, 1))',
    ),
  );
  static const VerificationMeta _offsetDbMeta = const VerificationMeta(
    'offsetDb',
  );
  @override
  late final GeneratedColumn<double> offsetDb = GeneratedColumn<double>(
    'offset_db',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sessionId,
    offsetSeconds,
    instantA,
    leq,
    peakC,
    device,
    ancMode,
    calibrated,
    offsetDb,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'level_samples';
  @override
  VerificationContext validateIntegrity(
    Insertable<LevelSample> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('offset_seconds')) {
      context.handle(
        _offsetSecondsMeta,
        offsetSeconds.isAcceptableOrUnknown(
          data['offset_seconds']!,
          _offsetSecondsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_offsetSecondsMeta);
    }
    if (data.containsKey('instant_a')) {
      context.handle(
        _instantAMeta,
        instantA.isAcceptableOrUnknown(data['instant_a']!, _instantAMeta),
      );
    } else if (isInserting) {
      context.missing(_instantAMeta);
    }
    if (data.containsKey('leq')) {
      context.handle(
        _leqMeta,
        leq.isAcceptableOrUnknown(data['leq']!, _leqMeta),
      );
    } else if (isInserting) {
      context.missing(_leqMeta);
    }
    if (data.containsKey('peak_c')) {
      context.handle(
        _peakCMeta,
        peakC.isAcceptableOrUnknown(data['peak_c']!, _peakCMeta),
      );
    } else if (isInserting) {
      context.missing(_peakCMeta);
    }
    if (data.containsKey('device')) {
      context.handle(
        _deviceMeta,
        device.isAcceptableOrUnknown(data['device']!, _deviceMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceMeta);
    }
    if (data.containsKey('anc_mode')) {
      context.handle(
        _ancModeMeta,
        ancMode.isAcceptableOrUnknown(data['anc_mode']!, _ancModeMeta),
      );
    } else if (isInserting) {
      context.missing(_ancModeMeta);
    }
    if (data.containsKey('calibrated')) {
      context.handle(
        _calibratedMeta,
        calibrated.isAcceptableOrUnknown(data['calibrated']!, _calibratedMeta),
      );
    } else if (isInserting) {
      context.missing(_calibratedMeta);
    }
    if (data.containsKey('offset_db')) {
      context.handle(
        _offsetDbMeta,
        offsetDb.isAcceptableOrUnknown(data['offset_db']!, _offsetDbMeta),
      );
    } else if (isInserting) {
      context.missing(_offsetDbMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LevelSample map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LevelSample(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}session_id'],
      )!,
      offsetSeconds: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}offset_seconds'],
      )!,
      instantA: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}instant_a'],
      )!,
      leq: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}leq'],
      )!,
      peakC: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}peak_c'],
      )!,
      device: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device'],
      )!,
      ancMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}anc_mode'],
      )!,
      calibrated: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}calibrated'],
      )!,
      offsetDb: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}offset_db'],
      )!,
    );
  }

  @override
  $LevelSamplesTable createAlias(String alias) {
    return $LevelSamplesTable(attachedDatabase, alias);
  }
}

class LevelSample extends DataClass implements Insertable<LevelSample> {
  /// Row id.
  final int id;

  /// Owning session.
  final int sessionId;

  /// Seconds since the session start.
  final int offsetSeconds;

  /// Instant A-weighted level that second.
  final double instantA;

  /// Rolling Leq that second.
  final double leq;

  /// Held C-weighted peak that second.
  final double peakC;

  /// Input port observed that second, e.g. `BluetoothHFP`.
  final String device;

  /// [AncMode] name active that second.
  final String ancMode;

  /// Whether an envelope offset applied that second.
  final bool calibrated;

  /// Offset applied that second, 0 when uncalibrated.
  final double offsetDb;
  const LevelSample({
    required this.id,
    required this.sessionId,
    required this.offsetSeconds,
    required this.instantA,
    required this.leq,
    required this.peakC,
    required this.device,
    required this.ancMode,
    required this.calibrated,
    required this.offsetDb,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['session_id'] = Variable<int>(sessionId);
    map['offset_seconds'] = Variable<int>(offsetSeconds);
    map['instant_a'] = Variable<double>(instantA);
    map['leq'] = Variable<double>(leq);
    map['peak_c'] = Variable<double>(peakC);
    map['device'] = Variable<String>(device);
    map['anc_mode'] = Variable<String>(ancMode);
    map['calibrated'] = Variable<bool>(calibrated);
    map['offset_db'] = Variable<double>(offsetDb);
    return map;
  }

  LevelSamplesCompanion toCompanion(bool nullToAbsent) {
    return LevelSamplesCompanion(
      id: Value(id),
      sessionId: Value(sessionId),
      offsetSeconds: Value(offsetSeconds),
      instantA: Value(instantA),
      leq: Value(leq),
      peakC: Value(peakC),
      device: Value(device),
      ancMode: Value(ancMode),
      calibrated: Value(calibrated),
      offsetDb: Value(offsetDb),
    );
  }

  factory LevelSample.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LevelSample(
      id: serializer.fromJson<int>(json['id']),
      sessionId: serializer.fromJson<int>(json['sessionId']),
      offsetSeconds: serializer.fromJson<int>(json['offsetSeconds']),
      instantA: serializer.fromJson<double>(json['instantA']),
      leq: serializer.fromJson<double>(json['leq']),
      peakC: serializer.fromJson<double>(json['peakC']),
      device: serializer.fromJson<String>(json['device']),
      ancMode: serializer.fromJson<String>(json['ancMode']),
      calibrated: serializer.fromJson<bool>(json['calibrated']),
      offsetDb: serializer.fromJson<double>(json['offsetDb']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'sessionId': serializer.toJson<int>(sessionId),
      'offsetSeconds': serializer.toJson<int>(offsetSeconds),
      'instantA': serializer.toJson<double>(instantA),
      'leq': serializer.toJson<double>(leq),
      'peakC': serializer.toJson<double>(peakC),
      'device': serializer.toJson<String>(device),
      'ancMode': serializer.toJson<String>(ancMode),
      'calibrated': serializer.toJson<bool>(calibrated),
      'offsetDb': serializer.toJson<double>(offsetDb),
    };
  }

  LevelSample copyWith({
    int? id,
    int? sessionId,
    int? offsetSeconds,
    double? instantA,
    double? leq,
    double? peakC,
    String? device,
    String? ancMode,
    bool? calibrated,
    double? offsetDb,
  }) => LevelSample(
    id: id ?? this.id,
    sessionId: sessionId ?? this.sessionId,
    offsetSeconds: offsetSeconds ?? this.offsetSeconds,
    instantA: instantA ?? this.instantA,
    leq: leq ?? this.leq,
    peakC: peakC ?? this.peakC,
    device: device ?? this.device,
    ancMode: ancMode ?? this.ancMode,
    calibrated: calibrated ?? this.calibrated,
    offsetDb: offsetDb ?? this.offsetDb,
  );
  LevelSample copyWithCompanion(LevelSamplesCompanion data) {
    return LevelSample(
      id: data.id.present ? data.id.value : this.id,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      offsetSeconds: data.offsetSeconds.present
          ? data.offsetSeconds.value
          : this.offsetSeconds,
      instantA: data.instantA.present ? data.instantA.value : this.instantA,
      leq: data.leq.present ? data.leq.value : this.leq,
      peakC: data.peakC.present ? data.peakC.value : this.peakC,
      device: data.device.present ? data.device.value : this.device,
      ancMode: data.ancMode.present ? data.ancMode.value : this.ancMode,
      calibrated: data.calibrated.present
          ? data.calibrated.value
          : this.calibrated,
      offsetDb: data.offsetDb.present ? data.offsetDb.value : this.offsetDb,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LevelSample(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('offsetSeconds: $offsetSeconds, ')
          ..write('instantA: $instantA, ')
          ..write('leq: $leq, ')
          ..write('peakC: $peakC, ')
          ..write('device: $device, ')
          ..write('ancMode: $ancMode, ')
          ..write('calibrated: $calibrated, ')
          ..write('offsetDb: $offsetDb')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sessionId,
    offsetSeconds,
    instantA,
    leq,
    peakC,
    device,
    ancMode,
    calibrated,
    offsetDb,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LevelSample &&
          other.id == this.id &&
          other.sessionId == this.sessionId &&
          other.offsetSeconds == this.offsetSeconds &&
          other.instantA == this.instantA &&
          other.leq == this.leq &&
          other.peakC == this.peakC &&
          other.device == this.device &&
          other.ancMode == this.ancMode &&
          other.calibrated == this.calibrated &&
          other.offsetDb == this.offsetDb);
}

class LevelSamplesCompanion extends UpdateCompanion<LevelSample> {
  final Value<int> id;
  final Value<int> sessionId;
  final Value<int> offsetSeconds;
  final Value<double> instantA;
  final Value<double> leq;
  final Value<double> peakC;
  final Value<String> device;
  final Value<String> ancMode;
  final Value<bool> calibrated;
  final Value<double> offsetDb;
  const LevelSamplesCompanion({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.offsetSeconds = const Value.absent(),
    this.instantA = const Value.absent(),
    this.leq = const Value.absent(),
    this.peakC = const Value.absent(),
    this.device = const Value.absent(),
    this.ancMode = const Value.absent(),
    this.calibrated = const Value.absent(),
    this.offsetDb = const Value.absent(),
  });
  LevelSamplesCompanion.insert({
    this.id = const Value.absent(),
    required int sessionId,
    required int offsetSeconds,
    required double instantA,
    required double leq,
    required double peakC,
    required String device,
    required String ancMode,
    required bool calibrated,
    required double offsetDb,
  }) : sessionId = Value(sessionId),
       offsetSeconds = Value(offsetSeconds),
       instantA = Value(instantA),
       leq = Value(leq),
       peakC = Value(peakC),
       device = Value(device),
       ancMode = Value(ancMode),
       calibrated = Value(calibrated),
       offsetDb = Value(offsetDb);
  static Insertable<LevelSample> custom({
    Expression<int>? id,
    Expression<int>? sessionId,
    Expression<int>? offsetSeconds,
    Expression<double>? instantA,
    Expression<double>? leq,
    Expression<double>? peakC,
    Expression<String>? device,
    Expression<String>? ancMode,
    Expression<bool>? calibrated,
    Expression<double>? offsetDb,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionId != null) 'session_id': sessionId,
      if (offsetSeconds != null) 'offset_seconds': offsetSeconds,
      if (instantA != null) 'instant_a': instantA,
      if (leq != null) 'leq': leq,
      if (peakC != null) 'peak_c': peakC,
      if (device != null) 'device': device,
      if (ancMode != null) 'anc_mode': ancMode,
      if (calibrated != null) 'calibrated': calibrated,
      if (offsetDb != null) 'offset_db': offsetDb,
    });
  }

  LevelSamplesCompanion copyWith({
    Value<int>? id,
    Value<int>? sessionId,
    Value<int>? offsetSeconds,
    Value<double>? instantA,
    Value<double>? leq,
    Value<double>? peakC,
    Value<String>? device,
    Value<String>? ancMode,
    Value<bool>? calibrated,
    Value<double>? offsetDb,
  }) {
    return LevelSamplesCompanion(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      offsetSeconds: offsetSeconds ?? this.offsetSeconds,
      instantA: instantA ?? this.instantA,
      leq: leq ?? this.leq,
      peakC: peakC ?? this.peakC,
      device: device ?? this.device,
      ancMode: ancMode ?? this.ancMode,
      calibrated: calibrated ?? this.calibrated,
      offsetDb: offsetDb ?? this.offsetDb,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<int>(sessionId.value);
    }
    if (offsetSeconds.present) {
      map['offset_seconds'] = Variable<int>(offsetSeconds.value);
    }
    if (instantA.present) {
      map['instant_a'] = Variable<double>(instantA.value);
    }
    if (leq.present) {
      map['leq'] = Variable<double>(leq.value);
    }
    if (peakC.present) {
      map['peak_c'] = Variable<double>(peakC.value);
    }
    if (device.present) {
      map['device'] = Variable<String>(device.value);
    }
    if (ancMode.present) {
      map['anc_mode'] = Variable<String>(ancMode.value);
    }
    if (calibrated.present) {
      map['calibrated'] = Variable<bool>(calibrated.value);
    }
    if (offsetDb.present) {
      map['offset_db'] = Variable<double>(offsetDb.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LevelSamplesCompanion(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('offsetSeconds: $offsetSeconds, ')
          ..write('instantA: $instantA, ')
          ..write('leq: $leq, ')
          ..write('peakC: $peakC, ')
          ..write('device: $device, ')
          ..write('ancMode: $ancMode, ')
          ..write('calibrated: $calibrated, ')
          ..write('offsetDb: $offsetDb')
          ..write(')'))
        .toString();
  }
}

class $SessionMarkersTable extends SessionMarkers
    with TableInfo<$SessionMarkersTable, SessionMarker> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessionMarkersTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<int> sessionId = GeneratedColumn<int>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sessions (id)',
    ),
  );
  static const VerificationMeta _offsetSecondsMeta = const VerificationMeta(
    'offsetSeconds',
  );
  @override
  late final GeneratedColumn<int> offsetSeconds = GeneratedColumn<int>(
    'offset_seconds',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _detailMeta = const VerificationMeta('detail');
  @override
  late final GeneratedColumn<String> detail = GeneratedColumn<String>(
    'detail',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sessionId,
    offsetSeconds,
    kind,
    detail,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'session_markers';
  @override
  VerificationContext validateIntegrity(
    Insertable<SessionMarker> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('offset_seconds')) {
      context.handle(
        _offsetSecondsMeta,
        offsetSeconds.isAcceptableOrUnknown(
          data['offset_seconds']!,
          _offsetSecondsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_offsetSecondsMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('detail')) {
      context.handle(
        _detailMeta,
        detail.isAcceptableOrUnknown(data['detail']!, _detailMeta),
      );
    } else if (isInserting) {
      context.missing(_detailMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SessionMarker map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SessionMarker(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}session_id'],
      )!,
      offsetSeconds: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}offset_seconds'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      detail: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}detail'],
      )!,
    );
  }

  @override
  $SessionMarkersTable createAlias(String alias) {
    return $SessionMarkersTable(attachedDatabase, alias);
  }
}

class SessionMarker extends DataClass implements Insertable<SessionMarker> {
  /// Row id.
  final int id;

  /// Owning session.
  final int sessionId;

  /// Seconds since the session start.
  final int offsetSeconds;

  /// `route` or `envelope`.
  final String kind;

  /// Human detail, e.g. `a → b` or the envelope label.
  final String detail;
  const SessionMarker({
    required this.id,
    required this.sessionId,
    required this.offsetSeconds,
    required this.kind,
    required this.detail,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['session_id'] = Variable<int>(sessionId);
    map['offset_seconds'] = Variable<int>(offsetSeconds);
    map['kind'] = Variable<String>(kind);
    map['detail'] = Variable<String>(detail);
    return map;
  }

  SessionMarkersCompanion toCompanion(bool nullToAbsent) {
    return SessionMarkersCompanion(
      id: Value(id),
      sessionId: Value(sessionId),
      offsetSeconds: Value(offsetSeconds),
      kind: Value(kind),
      detail: Value(detail),
    );
  }

  factory SessionMarker.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SessionMarker(
      id: serializer.fromJson<int>(json['id']),
      sessionId: serializer.fromJson<int>(json['sessionId']),
      offsetSeconds: serializer.fromJson<int>(json['offsetSeconds']),
      kind: serializer.fromJson<String>(json['kind']),
      detail: serializer.fromJson<String>(json['detail']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'sessionId': serializer.toJson<int>(sessionId),
      'offsetSeconds': serializer.toJson<int>(offsetSeconds),
      'kind': serializer.toJson<String>(kind),
      'detail': serializer.toJson<String>(detail),
    };
  }

  SessionMarker copyWith({
    int? id,
    int? sessionId,
    int? offsetSeconds,
    String? kind,
    String? detail,
  }) => SessionMarker(
    id: id ?? this.id,
    sessionId: sessionId ?? this.sessionId,
    offsetSeconds: offsetSeconds ?? this.offsetSeconds,
    kind: kind ?? this.kind,
    detail: detail ?? this.detail,
  );
  SessionMarker copyWithCompanion(SessionMarkersCompanion data) {
    return SessionMarker(
      id: data.id.present ? data.id.value : this.id,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      offsetSeconds: data.offsetSeconds.present
          ? data.offsetSeconds.value
          : this.offsetSeconds,
      kind: data.kind.present ? data.kind.value : this.kind,
      detail: data.detail.present ? data.detail.value : this.detail,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SessionMarker(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('offsetSeconds: $offsetSeconds, ')
          ..write('kind: $kind, ')
          ..write('detail: $detail')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, sessionId, offsetSeconds, kind, detail);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionMarker &&
          other.id == this.id &&
          other.sessionId == this.sessionId &&
          other.offsetSeconds == this.offsetSeconds &&
          other.kind == this.kind &&
          other.detail == this.detail);
}

class SessionMarkersCompanion extends UpdateCompanion<SessionMarker> {
  final Value<int> id;
  final Value<int> sessionId;
  final Value<int> offsetSeconds;
  final Value<String> kind;
  final Value<String> detail;
  const SessionMarkersCompanion({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.offsetSeconds = const Value.absent(),
    this.kind = const Value.absent(),
    this.detail = const Value.absent(),
  });
  SessionMarkersCompanion.insert({
    this.id = const Value.absent(),
    required int sessionId,
    required int offsetSeconds,
    required String kind,
    required String detail,
  }) : sessionId = Value(sessionId),
       offsetSeconds = Value(offsetSeconds),
       kind = Value(kind),
       detail = Value(detail);
  static Insertable<SessionMarker> custom({
    Expression<int>? id,
    Expression<int>? sessionId,
    Expression<int>? offsetSeconds,
    Expression<String>? kind,
    Expression<String>? detail,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionId != null) 'session_id': sessionId,
      if (offsetSeconds != null) 'offset_seconds': offsetSeconds,
      if (kind != null) 'kind': kind,
      if (detail != null) 'detail': detail,
    });
  }

  SessionMarkersCompanion copyWith({
    Value<int>? id,
    Value<int>? sessionId,
    Value<int>? offsetSeconds,
    Value<String>? kind,
    Value<String>? detail,
  }) {
    return SessionMarkersCompanion(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      offsetSeconds: offsetSeconds ?? this.offsetSeconds,
      kind: kind ?? this.kind,
      detail: detail ?? this.detail,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<int>(sessionId.value);
    }
    if (offsetSeconds.present) {
      map['offset_seconds'] = Variable<int>(offsetSeconds.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (detail.present) {
      map['detail'] = Variable<String>(detail.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionMarkersCompanion(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('offsetSeconds: $offsetSeconds, ')
          ..write('kind: $kind, ')
          ..write('detail: $detail')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $SessionsTable sessions = $SessionsTable(this);
  late final $LevelSamplesTable levelSamples = $LevelSamplesTable(this);
  late final $SessionMarkersTable sessionMarkers = $SessionMarkersTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    sessions,
    levelSamples,
    sessionMarkers,
  ];
}

typedef $$SessionsTableCreateCompanionBuilder =
    SessionsCompanion Function({
      Value<int> id,
      required DateTime startedAt,
      Value<DateTime?> endedAt,
      Value<String?> gigTitle,
      Value<String?> calendarEventId,
      Value<int> scaleVersion,
    });
typedef $$SessionsTableUpdateCompanionBuilder =
    SessionsCompanion Function({
      Value<int> id,
      Value<DateTime> startedAt,
      Value<DateTime?> endedAt,
      Value<String?> gigTitle,
      Value<String?> calendarEventId,
      Value<int> scaleVersion,
    });

final class $$SessionsTableReferences
    extends BaseReferences<_$AppDatabase, $SessionsTable, Session> {
  $$SessionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$LevelSamplesTable, List<LevelSample>>
  _levelSamplesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.levelSamples,
    aliasName: 'sessions__id__level_samples__session_id',
  );

  $$LevelSamplesTableProcessedTableManager get levelSamplesRefs {
    final manager = $$LevelSamplesTableTableManager(
      $_db,
      $_db.levelSamples,
    ).filter((f) => f.sessionId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_levelSamplesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SessionMarkersTable, List<SessionMarker>>
  _sessionMarkersRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.sessionMarkers,
    aliasName: 'sessions__id__session_markers__session_id',
  );

  $$SessionMarkersTableProcessedTableManager get sessionMarkersRefs {
    final manager = $$SessionMarkersTableTableManager(
      $_db,
      $_db.sessionMarkers,
    ).filter((f) => f.sessionId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_sessionMarkersRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SessionsTableFilterComposer
    extends Composer<_$AppDatabase, $SessionsTable> {
  $$SessionsTableFilterComposer({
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

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get endedAt => $composableBuilder(
    column: $table.endedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get gigTitle => $composableBuilder(
    column: $table.gigTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get calendarEventId => $composableBuilder(
    column: $table.calendarEventId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get scaleVersion => $composableBuilder(
    column: $table.scaleVersion,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> levelSamplesRefs(
    Expression<bool> Function($$LevelSamplesTableFilterComposer f) f,
  ) {
    final $$LevelSamplesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.levelSamples,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LevelSamplesTableFilterComposer(
            $db: $db,
            $table: $db.levelSamples,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> sessionMarkersRefs(
    Expression<bool> Function($$SessionMarkersTableFilterComposer f) f,
  ) {
    final $$SessionMarkersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessionMarkers,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionMarkersTableFilterComposer(
            $db: $db,
            $table: $db.sessionMarkers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SessionsTableOrderingComposer
    extends Composer<_$AppDatabase, $SessionsTable> {
  $$SessionsTableOrderingComposer({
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

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endedAt => $composableBuilder(
    column: $table.endedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get gigTitle => $composableBuilder(
    column: $table.gigTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get calendarEventId => $composableBuilder(
    column: $table.calendarEventId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get scaleVersion => $composableBuilder(
    column: $table.scaleVersion,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SessionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SessionsTable> {
  $$SessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get endedAt =>
      $composableBuilder(column: $table.endedAt, builder: (column) => column);

  GeneratedColumn<String> get gigTitle =>
      $composableBuilder(column: $table.gigTitle, builder: (column) => column);

  GeneratedColumn<String> get calendarEventId => $composableBuilder(
    column: $table.calendarEventId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get scaleVersion => $composableBuilder(
    column: $table.scaleVersion,
    builder: (column) => column,
  );

  Expression<T> levelSamplesRefs<T extends Object>(
    Expression<T> Function($$LevelSamplesTableAnnotationComposer a) f,
  ) {
    final $$LevelSamplesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.levelSamples,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LevelSamplesTableAnnotationComposer(
            $db: $db,
            $table: $db.levelSamples,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> sessionMarkersRefs<T extends Object>(
    Expression<T> Function($$SessionMarkersTableAnnotationComposer a) f,
  ) {
    final $$SessionMarkersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessionMarkers,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionMarkersTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionMarkers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SessionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SessionsTable,
          Session,
          $$SessionsTableFilterComposer,
          $$SessionsTableOrderingComposer,
          $$SessionsTableAnnotationComposer,
          $$SessionsTableCreateCompanionBuilder,
          $$SessionsTableUpdateCompanionBuilder,
          (Session, $$SessionsTableReferences),
          Session,
          PrefetchHooks Function({
            bool levelSamplesRefs,
            bool sessionMarkersRefs,
          })
        > {
  $$SessionsTableTableManager(_$AppDatabase db, $SessionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<DateTime?> endedAt = const Value.absent(),
                Value<String?> gigTitle = const Value.absent(),
                Value<String?> calendarEventId = const Value.absent(),
                Value<int> scaleVersion = const Value.absent(),
              }) => SessionsCompanion(
                id: id,
                startedAt: startedAt,
                endedAt: endedAt,
                gigTitle: gigTitle,
                calendarEventId: calendarEventId,
                scaleVersion: scaleVersion,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required DateTime startedAt,
                Value<DateTime?> endedAt = const Value.absent(),
                Value<String?> gigTitle = const Value.absent(),
                Value<String?> calendarEventId = const Value.absent(),
                Value<int> scaleVersion = const Value.absent(),
              }) => SessionsCompanion.insert(
                id: id,
                startedAt: startedAt,
                endedAt: endedAt,
                gigTitle: gigTitle,
                calendarEventId: calendarEventId,
                scaleVersion: scaleVersion,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SessionsTable, Session>(table),
                  $$SessionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({levelSamplesRefs = false, sessionMarkersRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (levelSamplesRefs) db.levelSamples,
                    if (sessionMarkersRefs) db.sessionMarkers,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (levelSamplesRefs)
                        await $_getPrefetchedDataByColumns<
                          Session,
                          $SessionsTable,
                          LevelSample,
                          $LevelSamplesTable
                        >(
                          currentTable: table,
                          referencedTable: $$SessionsTableReferences
                              ._levelSamplesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SessionsTableReferences(
                                db,
                                table,
                                p0,
                              ).levelSamplesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'session_id',
                          typedResults: items,
                        ),
                      if (sessionMarkersRefs)
                        await $_getPrefetchedDataByColumns<
                          Session,
                          $SessionsTable,
                          SessionMarker,
                          $SessionMarkersTable
                        >(
                          currentTable: table,
                          referencedTable: $$SessionsTableReferences
                              ._sessionMarkersRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SessionsTableReferences(
                                db,
                                table,
                                p0,
                              ).sessionMarkersRefs,
                          currentColumn: 'id',
                          referencedColumn: 'session_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$SessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SessionsTable,
      Session,
      $$SessionsTableFilterComposer,
      $$SessionsTableOrderingComposer,
      $$SessionsTableAnnotationComposer,
      $$SessionsTableCreateCompanionBuilder,
      $$SessionsTableUpdateCompanionBuilder,
      (Session, $$SessionsTableReferences),
      Session,
      PrefetchHooks Function({bool levelSamplesRefs, bool sessionMarkersRefs})
    >;
typedef $$LevelSamplesTableCreateCompanionBuilder =
    LevelSamplesCompanion Function({
      Value<int> id,
      required int sessionId,
      required int offsetSeconds,
      required double instantA,
      required double leq,
      required double peakC,
      required String device,
      required String ancMode,
      required bool calibrated,
      required double offsetDb,
    });
typedef $$LevelSamplesTableUpdateCompanionBuilder =
    LevelSamplesCompanion Function({
      Value<int> id,
      Value<int> sessionId,
      Value<int> offsetSeconds,
      Value<double> instantA,
      Value<double> leq,
      Value<double> peakC,
      Value<String> device,
      Value<String> ancMode,
      Value<bool> calibrated,
      Value<double> offsetDb,
    });

final class $$LevelSamplesTableReferences
    extends BaseReferences<_$AppDatabase, $LevelSamplesTable, LevelSample> {
  $$LevelSamplesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SessionsTable _sessionIdTable(_$AppDatabase db) =>
      db.sessions.createAlias('level_samples__session_id__sessions__id');

  $$SessionsTableProcessedTableManager get sessionId {
    final $_column = $_itemColumn<int>('session_id')!;

    final manager = $$SessionsTableTableManager(
      $_db,
      $_db.sessions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$LevelSamplesTableFilterComposer
    extends Composer<_$AppDatabase, $LevelSamplesTable> {
  $$LevelSamplesTableFilterComposer({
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

  ColumnFilters<int> get offsetSeconds => $composableBuilder(
    column: $table.offsetSeconds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get instantA => $composableBuilder(
    column: $table.instantA,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get leq => $composableBuilder(
    column: $table.leq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get peakC => $composableBuilder(
    column: $table.peakC,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get device => $composableBuilder(
    column: $table.device,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ancMode => $composableBuilder(
    column: $table.ancMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get calibrated => $composableBuilder(
    column: $table.calibrated,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get offsetDb => $composableBuilder(
    column: $table.offsetDb,
    builder: (column) => ColumnFilters(column),
  );

  $$SessionsTableFilterComposer get sessionId {
    final $$SessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableFilterComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LevelSamplesTableOrderingComposer
    extends Composer<_$AppDatabase, $LevelSamplesTable> {
  $$LevelSamplesTableOrderingComposer({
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

  ColumnOrderings<int> get offsetSeconds => $composableBuilder(
    column: $table.offsetSeconds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get instantA => $composableBuilder(
    column: $table.instantA,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get leq => $composableBuilder(
    column: $table.leq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get peakC => $composableBuilder(
    column: $table.peakC,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get device => $composableBuilder(
    column: $table.device,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ancMode => $composableBuilder(
    column: $table.ancMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get calibrated => $composableBuilder(
    column: $table.calibrated,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get offsetDb => $composableBuilder(
    column: $table.offsetDb,
    builder: (column) => ColumnOrderings(column),
  );

  $$SessionsTableOrderingComposer get sessionId {
    final $$SessionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableOrderingComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LevelSamplesTableAnnotationComposer
    extends Composer<_$AppDatabase, $LevelSamplesTable> {
  $$LevelSamplesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get offsetSeconds => $composableBuilder(
    column: $table.offsetSeconds,
    builder: (column) => column,
  );

  GeneratedColumn<double> get instantA =>
      $composableBuilder(column: $table.instantA, builder: (column) => column);

  GeneratedColumn<double> get leq =>
      $composableBuilder(column: $table.leq, builder: (column) => column);

  GeneratedColumn<double> get peakC =>
      $composableBuilder(column: $table.peakC, builder: (column) => column);

  GeneratedColumn<String> get device =>
      $composableBuilder(column: $table.device, builder: (column) => column);

  GeneratedColumn<String> get ancMode =>
      $composableBuilder(column: $table.ancMode, builder: (column) => column);

  GeneratedColumn<bool> get calibrated => $composableBuilder(
    column: $table.calibrated,
    builder: (column) => column,
  );

  GeneratedColumn<double> get offsetDb =>
      $composableBuilder(column: $table.offsetDb, builder: (column) => column);

  $$SessionsTableAnnotationComposer get sessionId {
    final $$SessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LevelSamplesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LevelSamplesTable,
          LevelSample,
          $$LevelSamplesTableFilterComposer,
          $$LevelSamplesTableOrderingComposer,
          $$LevelSamplesTableAnnotationComposer,
          $$LevelSamplesTableCreateCompanionBuilder,
          $$LevelSamplesTableUpdateCompanionBuilder,
          (LevelSample, $$LevelSamplesTableReferences),
          LevelSample,
          PrefetchHooks Function({bool sessionId})
        > {
  $$LevelSamplesTableTableManager(_$AppDatabase db, $LevelSamplesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LevelSamplesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LevelSamplesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LevelSamplesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> sessionId = const Value.absent(),
                Value<int> offsetSeconds = const Value.absent(),
                Value<double> instantA = const Value.absent(),
                Value<double> leq = const Value.absent(),
                Value<double> peakC = const Value.absent(),
                Value<String> device = const Value.absent(),
                Value<String> ancMode = const Value.absent(),
                Value<bool> calibrated = const Value.absent(),
                Value<double> offsetDb = const Value.absent(),
              }) => LevelSamplesCompanion(
                id: id,
                sessionId: sessionId,
                offsetSeconds: offsetSeconds,
                instantA: instantA,
                leq: leq,
                peakC: peakC,
                device: device,
                ancMode: ancMode,
                calibrated: calibrated,
                offsetDb: offsetDb,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int sessionId,
                required int offsetSeconds,
                required double instantA,
                required double leq,
                required double peakC,
                required String device,
                required String ancMode,
                required bool calibrated,
                required double offsetDb,
              }) => LevelSamplesCompanion.insert(
                id: id,
                sessionId: sessionId,
                offsetSeconds: offsetSeconds,
                instantA: instantA,
                leq: leq,
                peakC: peakC,
                device: device,
                ancMode: ancMode,
                calibrated: calibrated,
                offsetDb: offsetDb,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LevelSamplesTable, LevelSample>(table),
                  $$LevelSamplesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (sessionId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.sessionId,
                                referencedTable: $$LevelSamplesTableReferences
                                    ._sessionIdTable(db),
                                referencedColumn: $$LevelSamplesTableReferences
                                    ._sessionIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$LevelSamplesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LevelSamplesTable,
      LevelSample,
      $$LevelSamplesTableFilterComposer,
      $$LevelSamplesTableOrderingComposer,
      $$LevelSamplesTableAnnotationComposer,
      $$LevelSamplesTableCreateCompanionBuilder,
      $$LevelSamplesTableUpdateCompanionBuilder,
      (LevelSample, $$LevelSamplesTableReferences),
      LevelSample,
      PrefetchHooks Function({bool sessionId})
    >;
typedef $$SessionMarkersTableCreateCompanionBuilder =
    SessionMarkersCompanion Function({
      Value<int> id,
      required int sessionId,
      required int offsetSeconds,
      required String kind,
      required String detail,
    });
typedef $$SessionMarkersTableUpdateCompanionBuilder =
    SessionMarkersCompanion Function({
      Value<int> id,
      Value<int> sessionId,
      Value<int> offsetSeconds,
      Value<String> kind,
      Value<String> detail,
    });

final class $$SessionMarkersTableReferences
    extends BaseReferences<_$AppDatabase, $SessionMarkersTable, SessionMarker> {
  $$SessionMarkersTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SessionsTable _sessionIdTable(_$AppDatabase db) =>
      db.sessions.createAlias('session_markers__session_id__sessions__id');

  $$SessionsTableProcessedTableManager get sessionId {
    final $_column = $_itemColumn<int>('session_id')!;

    final manager = $$SessionsTableTableManager(
      $_db,
      $_db.sessions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SessionMarkersTableFilterComposer
    extends Composer<_$AppDatabase, $SessionMarkersTable> {
  $$SessionMarkersTableFilterComposer({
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

  ColumnFilters<int> get offsetSeconds => $composableBuilder(
    column: $table.offsetSeconds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get detail => $composableBuilder(
    column: $table.detail,
    builder: (column) => ColumnFilters(column),
  );

  $$SessionsTableFilterComposer get sessionId {
    final $$SessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableFilterComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionMarkersTableOrderingComposer
    extends Composer<_$AppDatabase, $SessionMarkersTable> {
  $$SessionMarkersTableOrderingComposer({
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

  ColumnOrderings<int> get offsetSeconds => $composableBuilder(
    column: $table.offsetSeconds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get detail => $composableBuilder(
    column: $table.detail,
    builder: (column) => ColumnOrderings(column),
  );

  $$SessionsTableOrderingComposer get sessionId {
    final $$SessionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableOrderingComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionMarkersTableAnnotationComposer
    extends Composer<_$AppDatabase, $SessionMarkersTable> {
  $$SessionMarkersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get offsetSeconds => $composableBuilder(
    column: $table.offsetSeconds,
    builder: (column) => column,
  );

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get detail =>
      $composableBuilder(column: $table.detail, builder: (column) => column);

  $$SessionsTableAnnotationComposer get sessionId {
    final $$SessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionMarkersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SessionMarkersTable,
          SessionMarker,
          $$SessionMarkersTableFilterComposer,
          $$SessionMarkersTableOrderingComposer,
          $$SessionMarkersTableAnnotationComposer,
          $$SessionMarkersTableCreateCompanionBuilder,
          $$SessionMarkersTableUpdateCompanionBuilder,
          (SessionMarker, $$SessionMarkersTableReferences),
          SessionMarker,
          PrefetchHooks Function({bool sessionId})
        > {
  $$SessionMarkersTableTableManager(
    _$AppDatabase db,
    $SessionMarkersTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SessionMarkersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SessionMarkersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SessionMarkersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> sessionId = const Value.absent(),
                Value<int> offsetSeconds = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> detail = const Value.absent(),
              }) => SessionMarkersCompanion(
                id: id,
                sessionId: sessionId,
                offsetSeconds: offsetSeconds,
                kind: kind,
                detail: detail,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int sessionId,
                required int offsetSeconds,
                required String kind,
                required String detail,
              }) => SessionMarkersCompanion.insert(
                id: id,
                sessionId: sessionId,
                offsetSeconds: offsetSeconds,
                kind: kind,
                detail: detail,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SessionMarkersTable, SessionMarker>(table),
                  $$SessionMarkersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (sessionId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.sessionId,
                                referencedTable: $$SessionMarkersTableReferences
                                    ._sessionIdTable(db),
                                referencedColumn:
                                    $$SessionMarkersTableReferences
                                        ._sessionIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SessionMarkersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SessionMarkersTable,
      SessionMarker,
      $$SessionMarkersTableFilterComposer,
      $$SessionMarkersTableOrderingComposer,
      $$SessionMarkersTableAnnotationComposer,
      $$SessionMarkersTableCreateCompanionBuilder,
      $$SessionMarkersTableUpdateCompanionBuilder,
      (SessionMarker, $$SessionMarkersTableReferences),
      SessionMarker,
      PrefetchHooks Function({bool sessionId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$SessionsTableTableManager get sessions =>
      $$SessionsTableTableManager(_db, _db.sessions);
  $$LevelSamplesTableTableManager get levelSamples =>
      $$LevelSamplesTableTableManager(_db, _db.levelSamples);
  $$SessionMarkersTableTableManager get sessionMarkers =>
      $$SessionMarkersTableTableManager(_db, _db.sessionMarkers);
}

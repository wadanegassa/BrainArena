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
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _gameIdMeta = const VerificationMeta('gameId');
  @override
  late final GeneratedColumn<String> gameId = GeneratedColumn<String>(
    'game_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _difficultyMeta = const VerificationMeta(
    'difficulty',
  );
  @override
  late final GeneratedColumn<int> difficulty = GeneratedColumn<int>(
    'difficulty',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _wonMeta = const VerificationMeta('won');
  @override
  late final GeneratedColumn<bool> won = GeneratedColumn<bool>(
    'won',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("won" IN (0, 1))',
    ),
  );
  static const VerificationMeta _scoreMeta = const VerificationMeta('score');
  @override
  late final GeneratedColumn<int> score = GeneratedColumn<int>(
    'score',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _performanceMeta = const VerificationMeta(
    'performance',
  );
  @override
  late final GeneratedColumn<double> performance = GeneratedColumn<double>(
    'performance',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _xpMeta = const VerificationMeta('xp');
  @override
  late final GeneratedColumn<int> xp = GeneratedColumn<int>(
    'xp',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _durationMsMeta = const VerificationMeta(
    'durationMs',
  );
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<String> day = GeneratedColumn<String>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dailyDayMeta = const VerificationMeta(
    'dailyDay',
  );
  @override
  late final GeneratedColumn<String> dailyDay = GeneratedColumn<String>(
    'daily_day',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _playedAtMeta = const VerificationMeta(
    'playedAt',
  );
  @override
  late final GeneratedColumn<DateTime> playedAt = GeneratedColumn<DateTime>(
    'played_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _metricsMeta = const VerificationMeta(
    'metrics',
  );
  @override
  late final GeneratedColumn<String> metrics = GeneratedColumn<String>(
    'metrics',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    gameId,
    difficulty,
    won,
    score,
    performance,
    xp,
    durationMs,
    day,
    dailyDay,
    playedAt,
    metrics,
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
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('game_id')) {
      context.handle(
        _gameIdMeta,
        gameId.isAcceptableOrUnknown(data['game_id']!, _gameIdMeta),
      );
    } else if (isInserting) {
      context.missing(_gameIdMeta);
    }
    if (data.containsKey('difficulty')) {
      context.handle(
        _difficultyMeta,
        difficulty.isAcceptableOrUnknown(data['difficulty']!, _difficultyMeta),
      );
    } else if (isInserting) {
      context.missing(_difficultyMeta);
    }
    if (data.containsKey('won')) {
      context.handle(
        _wonMeta,
        won.isAcceptableOrUnknown(data['won']!, _wonMeta),
      );
    } else if (isInserting) {
      context.missing(_wonMeta);
    }
    if (data.containsKey('score')) {
      context.handle(
        _scoreMeta,
        score.isAcceptableOrUnknown(data['score']!, _scoreMeta),
      );
    } else if (isInserting) {
      context.missing(_scoreMeta);
    }
    if (data.containsKey('performance')) {
      context.handle(
        _performanceMeta,
        performance.isAcceptableOrUnknown(
          data['performance']!,
          _performanceMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_performanceMeta);
    }
    if (data.containsKey('xp')) {
      context.handle(_xpMeta, xp.isAcceptableOrUnknown(data['xp']!, _xpMeta));
    } else if (isInserting) {
      context.missing(_xpMeta);
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    } else if (isInserting) {
      context.missing(_durationMsMeta);
    }
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    if (data.containsKey('daily_day')) {
      context.handle(
        _dailyDayMeta,
        dailyDay.isAcceptableOrUnknown(data['daily_day']!, _dailyDayMeta),
      );
    }
    if (data.containsKey('played_at')) {
      context.handle(
        _playedAtMeta,
        playedAt.isAcceptableOrUnknown(data['played_at']!, _playedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_playedAtMeta);
    }
    if (data.containsKey('metrics')) {
      context.handle(
        _metricsMeta,
        metrics.isAcceptableOrUnknown(data['metrics']!, _metricsMeta),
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
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      gameId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}game_id'],
      )!,
      difficulty: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}difficulty'],
      )!,
      won: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}won'],
      )!,
      score: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}score'],
      )!,
      performance: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}performance'],
      )!,
      xp: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}xp'],
      )!,
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      )!,
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}day'],
      )!,
      dailyDay: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}daily_day'],
      ),
      playedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}played_at'],
      )!,
      metrics: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}metrics'],
      )!,
    );
  }

  @override
  $SessionsTable createAlias(String alias) {
    return $SessionsTable(attachedDatabase, alias);
  }
}

class Session extends DataClass implements Insertable<Session> {
  final String id;
  final String gameId;
  final int difficulty;
  final bool won;
  final int score;
  final double performance;
  final int xp;
  final int durationMs;
  final String day;
  final String? dailyDay;
  final DateTime playedAt;

  /// JSON object of game-specific numbers, such as hints used.
  final String metrics;
  const Session({
    required this.id,
    required this.gameId,
    required this.difficulty,
    required this.won,
    required this.score,
    required this.performance,
    required this.xp,
    required this.durationMs,
    required this.day,
    this.dailyDay,
    required this.playedAt,
    required this.metrics,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['game_id'] = Variable<String>(gameId);
    map['difficulty'] = Variable<int>(difficulty);
    map['won'] = Variable<bool>(won);
    map['score'] = Variable<int>(score);
    map['performance'] = Variable<double>(performance);
    map['xp'] = Variable<int>(xp);
    map['duration_ms'] = Variable<int>(durationMs);
    map['day'] = Variable<String>(day);
    if (!nullToAbsent || dailyDay != null) {
      map['daily_day'] = Variable<String>(dailyDay);
    }
    map['played_at'] = Variable<DateTime>(playedAt);
    map['metrics'] = Variable<String>(metrics);
    return map;
  }

  SessionsCompanion toCompanion(bool nullToAbsent) {
    return SessionsCompanion(
      id: Value(id),
      gameId: Value(gameId),
      difficulty: Value(difficulty),
      won: Value(won),
      score: Value(score),
      performance: Value(performance),
      xp: Value(xp),
      durationMs: Value(durationMs),
      day: Value(day),
      dailyDay: dailyDay == null && nullToAbsent
          ? const Value.absent()
          : Value(dailyDay),
      playedAt: Value(playedAt),
      metrics: Value(metrics),
    );
  }

  factory Session.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Session(
      id: serializer.fromJson<String>(json['id']),
      gameId: serializer.fromJson<String>(json['gameId']),
      difficulty: serializer.fromJson<int>(json['difficulty']),
      won: serializer.fromJson<bool>(json['won']),
      score: serializer.fromJson<int>(json['score']),
      performance: serializer.fromJson<double>(json['performance']),
      xp: serializer.fromJson<int>(json['xp']),
      durationMs: serializer.fromJson<int>(json['durationMs']),
      day: serializer.fromJson<String>(json['day']),
      dailyDay: serializer.fromJson<String?>(json['dailyDay']),
      playedAt: serializer.fromJson<DateTime>(json['playedAt']),
      metrics: serializer.fromJson<String>(json['metrics']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'gameId': serializer.toJson<String>(gameId),
      'difficulty': serializer.toJson<int>(difficulty),
      'won': serializer.toJson<bool>(won),
      'score': serializer.toJson<int>(score),
      'performance': serializer.toJson<double>(performance),
      'xp': serializer.toJson<int>(xp),
      'durationMs': serializer.toJson<int>(durationMs),
      'day': serializer.toJson<String>(day),
      'dailyDay': serializer.toJson<String?>(dailyDay),
      'playedAt': serializer.toJson<DateTime>(playedAt),
      'metrics': serializer.toJson<String>(metrics),
    };
  }

  Session copyWith({
    String? id,
    String? gameId,
    int? difficulty,
    bool? won,
    int? score,
    double? performance,
    int? xp,
    int? durationMs,
    String? day,
    Value<String?> dailyDay = const Value.absent(),
    DateTime? playedAt,
    String? metrics,
  }) => Session(
    id: id ?? this.id,
    gameId: gameId ?? this.gameId,
    difficulty: difficulty ?? this.difficulty,
    won: won ?? this.won,
    score: score ?? this.score,
    performance: performance ?? this.performance,
    xp: xp ?? this.xp,
    durationMs: durationMs ?? this.durationMs,
    day: day ?? this.day,
    dailyDay: dailyDay.present ? dailyDay.value : this.dailyDay,
    playedAt: playedAt ?? this.playedAt,
    metrics: metrics ?? this.metrics,
  );
  Session copyWithCompanion(SessionsCompanion data) {
    return Session(
      id: data.id.present ? data.id.value : this.id,
      gameId: data.gameId.present ? data.gameId.value : this.gameId,
      difficulty: data.difficulty.present
          ? data.difficulty.value
          : this.difficulty,
      won: data.won.present ? data.won.value : this.won,
      score: data.score.present ? data.score.value : this.score,
      performance: data.performance.present
          ? data.performance.value
          : this.performance,
      xp: data.xp.present ? data.xp.value : this.xp,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
      day: data.day.present ? data.day.value : this.day,
      dailyDay: data.dailyDay.present ? data.dailyDay.value : this.dailyDay,
      playedAt: data.playedAt.present ? data.playedAt.value : this.playedAt,
      metrics: data.metrics.present ? data.metrics.value : this.metrics,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Session(')
          ..write('id: $id, ')
          ..write('gameId: $gameId, ')
          ..write('difficulty: $difficulty, ')
          ..write('won: $won, ')
          ..write('score: $score, ')
          ..write('performance: $performance, ')
          ..write('xp: $xp, ')
          ..write('durationMs: $durationMs, ')
          ..write('day: $day, ')
          ..write('dailyDay: $dailyDay, ')
          ..write('playedAt: $playedAt, ')
          ..write('metrics: $metrics')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    gameId,
    difficulty,
    won,
    score,
    performance,
    xp,
    durationMs,
    day,
    dailyDay,
    playedAt,
    metrics,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Session &&
          other.id == this.id &&
          other.gameId == this.gameId &&
          other.difficulty == this.difficulty &&
          other.won == this.won &&
          other.score == this.score &&
          other.performance == this.performance &&
          other.xp == this.xp &&
          other.durationMs == this.durationMs &&
          other.day == this.day &&
          other.dailyDay == this.dailyDay &&
          other.playedAt == this.playedAt &&
          other.metrics == this.metrics);
}

class SessionsCompanion extends UpdateCompanion<Session> {
  final Value<String> id;
  final Value<String> gameId;
  final Value<int> difficulty;
  final Value<bool> won;
  final Value<int> score;
  final Value<double> performance;
  final Value<int> xp;
  final Value<int> durationMs;
  final Value<String> day;
  final Value<String?> dailyDay;
  final Value<DateTime> playedAt;
  final Value<String> metrics;
  final Value<int> rowid;
  const SessionsCompanion({
    this.id = const Value.absent(),
    this.gameId = const Value.absent(),
    this.difficulty = const Value.absent(),
    this.won = const Value.absent(),
    this.score = const Value.absent(),
    this.performance = const Value.absent(),
    this.xp = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.day = const Value.absent(),
    this.dailyDay = const Value.absent(),
    this.playedAt = const Value.absent(),
    this.metrics = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SessionsCompanion.insert({
    required String id,
    required String gameId,
    required int difficulty,
    required bool won,
    required int score,
    required double performance,
    required int xp,
    required int durationMs,
    required String day,
    this.dailyDay = const Value.absent(),
    required DateTime playedAt,
    this.metrics = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       gameId = Value(gameId),
       difficulty = Value(difficulty),
       won = Value(won),
       score = Value(score),
       performance = Value(performance),
       xp = Value(xp),
       durationMs = Value(durationMs),
       day = Value(day),
       playedAt = Value(playedAt);
  static Insertable<Session> custom({
    Expression<String>? id,
    Expression<String>? gameId,
    Expression<int>? difficulty,
    Expression<bool>? won,
    Expression<int>? score,
    Expression<double>? performance,
    Expression<int>? xp,
    Expression<int>? durationMs,
    Expression<String>? day,
    Expression<String>? dailyDay,
    Expression<DateTime>? playedAt,
    Expression<String>? metrics,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (gameId != null) 'game_id': gameId,
      if (difficulty != null) 'difficulty': difficulty,
      if (won != null) 'won': won,
      if (score != null) 'score': score,
      if (performance != null) 'performance': performance,
      if (xp != null) 'xp': xp,
      if (durationMs != null) 'duration_ms': durationMs,
      if (day != null) 'day': day,
      if (dailyDay != null) 'daily_day': dailyDay,
      if (playedAt != null) 'played_at': playedAt,
      if (metrics != null) 'metrics': metrics,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SessionsCompanion copyWith({
    Value<String>? id,
    Value<String>? gameId,
    Value<int>? difficulty,
    Value<bool>? won,
    Value<int>? score,
    Value<double>? performance,
    Value<int>? xp,
    Value<int>? durationMs,
    Value<String>? day,
    Value<String?>? dailyDay,
    Value<DateTime>? playedAt,
    Value<String>? metrics,
    Value<int>? rowid,
  }) {
    return SessionsCompanion(
      id: id ?? this.id,
      gameId: gameId ?? this.gameId,
      difficulty: difficulty ?? this.difficulty,
      won: won ?? this.won,
      score: score ?? this.score,
      performance: performance ?? this.performance,
      xp: xp ?? this.xp,
      durationMs: durationMs ?? this.durationMs,
      day: day ?? this.day,
      dailyDay: dailyDay ?? this.dailyDay,
      playedAt: playedAt ?? this.playedAt,
      metrics: metrics ?? this.metrics,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (gameId.present) {
      map['game_id'] = Variable<String>(gameId.value);
    }
    if (difficulty.present) {
      map['difficulty'] = Variable<int>(difficulty.value);
    }
    if (won.present) {
      map['won'] = Variable<bool>(won.value);
    }
    if (score.present) {
      map['score'] = Variable<int>(score.value);
    }
    if (performance.present) {
      map['performance'] = Variable<double>(performance.value);
    }
    if (xp.present) {
      map['xp'] = Variable<int>(xp.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (day.present) {
      map['day'] = Variable<String>(day.value);
    }
    if (dailyDay.present) {
      map['daily_day'] = Variable<String>(dailyDay.value);
    }
    if (playedAt.present) {
      map['played_at'] = Variable<DateTime>(playedAt.value);
    }
    if (metrics.present) {
      map['metrics'] = Variable<String>(metrics.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionsCompanion(')
          ..write('id: $id, ')
          ..write('gameId: $gameId, ')
          ..write('difficulty: $difficulty, ')
          ..write('won: $won, ')
          ..write('score: $score, ')
          ..write('performance: $performance, ')
          ..write('xp: $xp, ')
          ..write('durationMs: $durationMs, ')
          ..write('day: $day, ')
          ..write('dailyDay: $dailyDay, ')
          ..write('playedAt: $playedAt, ')
          ..write('metrics: $metrics, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SavedGamesTable extends SavedGames
    with TableInfo<$SavedGamesTable, SavedGame> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SavedGamesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _gameIdMeta = const VerificationMeta('gameId');
  @override
  late final GeneratedColumn<String> gameId = GeneratedColumn<String>(
    'game_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dailyDayMeta = const VerificationMeta(
    'dailyDay',
  );
  @override
  late final GeneratedColumn<String> dailyDay = GeneratedColumn<String>(
    'daily_day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _difficultyMeta = const VerificationMeta(
    'difficulty',
  );
  @override
  late final GeneratedColumn<int> difficulty = GeneratedColumn<int>(
    'difficulty',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _seedMeta = const VerificationMeta('seed');
  @override
  late final GeneratedColumn<int> seed = GeneratedColumn<int>(
    'seed',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _elapsedMsMeta = const VerificationMeta(
    'elapsedMs',
  );
  @override
  late final GeneratedColumn<int> elapsedMs = GeneratedColumn<int>(
    'elapsed_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    gameId,
    dailyDay,
    difficulty,
    seed,
    elapsedMs,
    state,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'saved_games';
  @override
  VerificationContext validateIntegrity(
    Insertable<SavedGame> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('game_id')) {
      context.handle(
        _gameIdMeta,
        gameId.isAcceptableOrUnknown(data['game_id']!, _gameIdMeta),
      );
    } else if (isInserting) {
      context.missing(_gameIdMeta);
    }
    if (data.containsKey('daily_day')) {
      context.handle(
        _dailyDayMeta,
        dailyDay.isAcceptableOrUnknown(data['daily_day']!, _dailyDayMeta),
      );
    }
    if (data.containsKey('difficulty')) {
      context.handle(
        _difficultyMeta,
        difficulty.isAcceptableOrUnknown(data['difficulty']!, _difficultyMeta),
      );
    } else if (isInserting) {
      context.missing(_difficultyMeta);
    }
    if (data.containsKey('seed')) {
      context.handle(
        _seedMeta,
        seed.isAcceptableOrUnknown(data['seed']!, _seedMeta),
      );
    } else if (isInserting) {
      context.missing(_seedMeta);
    }
    if (data.containsKey('elapsed_ms')) {
      context.handle(
        _elapsedMsMeta,
        elapsedMs.isAcceptableOrUnknown(data['elapsed_ms']!, _elapsedMsMeta),
      );
    } else if (isInserting) {
      context.missing(_elapsedMsMeta);
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    } else if (isInserting) {
      context.missing(_stateMeta);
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
  Set<GeneratedColumn> get $primaryKey => {gameId, dailyDay};
  @override
  SavedGame map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SavedGame(
      gameId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}game_id'],
      )!,
      dailyDay: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}daily_day'],
      )!,
      difficulty: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}difficulty'],
      )!,
      seed: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seed'],
      )!,
      elapsedMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}elapsed_ms'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $SavedGamesTable createAlias(String alias) {
    return $SavedGamesTable(attachedDatabase, alias);
  }
}

class SavedGame extends DataClass implements Insertable<SavedGame> {
  final String gameId;

  /// Empty for free play.
  final String dailyDay;
  final int difficulty;
  final int seed;
  final int elapsedMs;
  final String state;
  final DateTime updatedAt;
  const SavedGame({
    required this.gameId,
    required this.dailyDay,
    required this.difficulty,
    required this.seed,
    required this.elapsedMs,
    required this.state,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['game_id'] = Variable<String>(gameId);
    map['daily_day'] = Variable<String>(dailyDay);
    map['difficulty'] = Variable<int>(difficulty);
    map['seed'] = Variable<int>(seed);
    map['elapsed_ms'] = Variable<int>(elapsedMs);
    map['state'] = Variable<String>(state);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  SavedGamesCompanion toCompanion(bool nullToAbsent) {
    return SavedGamesCompanion(
      gameId: Value(gameId),
      dailyDay: Value(dailyDay),
      difficulty: Value(difficulty),
      seed: Value(seed),
      elapsedMs: Value(elapsedMs),
      state: Value(state),
      updatedAt: Value(updatedAt),
    );
  }

  factory SavedGame.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SavedGame(
      gameId: serializer.fromJson<String>(json['gameId']),
      dailyDay: serializer.fromJson<String>(json['dailyDay']),
      difficulty: serializer.fromJson<int>(json['difficulty']),
      seed: serializer.fromJson<int>(json['seed']),
      elapsedMs: serializer.fromJson<int>(json['elapsedMs']),
      state: serializer.fromJson<String>(json['state']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'gameId': serializer.toJson<String>(gameId),
      'dailyDay': serializer.toJson<String>(dailyDay),
      'difficulty': serializer.toJson<int>(difficulty),
      'seed': serializer.toJson<int>(seed),
      'elapsedMs': serializer.toJson<int>(elapsedMs),
      'state': serializer.toJson<String>(state),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  SavedGame copyWith({
    String? gameId,
    String? dailyDay,
    int? difficulty,
    int? seed,
    int? elapsedMs,
    String? state,
    DateTime? updatedAt,
  }) => SavedGame(
    gameId: gameId ?? this.gameId,
    dailyDay: dailyDay ?? this.dailyDay,
    difficulty: difficulty ?? this.difficulty,
    seed: seed ?? this.seed,
    elapsedMs: elapsedMs ?? this.elapsedMs,
    state: state ?? this.state,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  SavedGame copyWithCompanion(SavedGamesCompanion data) {
    return SavedGame(
      gameId: data.gameId.present ? data.gameId.value : this.gameId,
      dailyDay: data.dailyDay.present ? data.dailyDay.value : this.dailyDay,
      difficulty: data.difficulty.present
          ? data.difficulty.value
          : this.difficulty,
      seed: data.seed.present ? data.seed.value : this.seed,
      elapsedMs: data.elapsedMs.present ? data.elapsedMs.value : this.elapsedMs,
      state: data.state.present ? data.state.value : this.state,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SavedGame(')
          ..write('gameId: $gameId, ')
          ..write('dailyDay: $dailyDay, ')
          ..write('difficulty: $difficulty, ')
          ..write('seed: $seed, ')
          ..write('elapsedMs: $elapsedMs, ')
          ..write('state: $state, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    gameId,
    dailyDay,
    difficulty,
    seed,
    elapsedMs,
    state,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SavedGame &&
          other.gameId == this.gameId &&
          other.dailyDay == this.dailyDay &&
          other.difficulty == this.difficulty &&
          other.seed == this.seed &&
          other.elapsedMs == this.elapsedMs &&
          other.state == this.state &&
          other.updatedAt == this.updatedAt);
}

class SavedGamesCompanion extends UpdateCompanion<SavedGame> {
  final Value<String> gameId;
  final Value<String> dailyDay;
  final Value<int> difficulty;
  final Value<int> seed;
  final Value<int> elapsedMs;
  final Value<String> state;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const SavedGamesCompanion({
    this.gameId = const Value.absent(),
    this.dailyDay = const Value.absent(),
    this.difficulty = const Value.absent(),
    this.seed = const Value.absent(),
    this.elapsedMs = const Value.absent(),
    this.state = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SavedGamesCompanion.insert({
    required String gameId,
    this.dailyDay = const Value.absent(),
    required int difficulty,
    required int seed,
    required int elapsedMs,
    required String state,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : gameId = Value(gameId),
       difficulty = Value(difficulty),
       seed = Value(seed),
       elapsedMs = Value(elapsedMs),
       state = Value(state),
       updatedAt = Value(updatedAt);
  static Insertable<SavedGame> custom({
    Expression<String>? gameId,
    Expression<String>? dailyDay,
    Expression<int>? difficulty,
    Expression<int>? seed,
    Expression<int>? elapsedMs,
    Expression<String>? state,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (gameId != null) 'game_id': gameId,
      if (dailyDay != null) 'daily_day': dailyDay,
      if (difficulty != null) 'difficulty': difficulty,
      if (seed != null) 'seed': seed,
      if (elapsedMs != null) 'elapsed_ms': elapsedMs,
      if (state != null) 'state': state,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SavedGamesCompanion copyWith({
    Value<String>? gameId,
    Value<String>? dailyDay,
    Value<int>? difficulty,
    Value<int>? seed,
    Value<int>? elapsedMs,
    Value<String>? state,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return SavedGamesCompanion(
      gameId: gameId ?? this.gameId,
      dailyDay: dailyDay ?? this.dailyDay,
      difficulty: difficulty ?? this.difficulty,
      seed: seed ?? this.seed,
      elapsedMs: elapsedMs ?? this.elapsedMs,
      state: state ?? this.state,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (gameId.present) {
      map['game_id'] = Variable<String>(gameId.value);
    }
    if (dailyDay.present) {
      map['daily_day'] = Variable<String>(dailyDay.value);
    }
    if (difficulty.present) {
      map['difficulty'] = Variable<int>(difficulty.value);
    }
    if (seed.present) {
      map['seed'] = Variable<int>(seed.value);
    }
    if (elapsedMs.present) {
      map['elapsed_ms'] = Variable<int>(elapsedMs.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SavedGamesCompanion(')
          ..write('gameId: $gameId, ')
          ..write('dailyDay: $dailyDay, ')
          ..write('difficulty: $difficulty, ')
          ..write('seed: $seed, ')
          ..write('elapsedMs: $elapsedMs, ')
          ..write('state: $state, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $UnlocksTable extends Unlocks with TableInfo<$UnlocksTable, Unlock> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UnlocksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _achievementIdMeta = const VerificationMeta(
    'achievementId',
  );
  @override
  late final GeneratedColumn<String> achievementId = GeneratedColumn<String>(
    'achievement_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _unlockedAtMeta = const VerificationMeta(
    'unlockedAt',
  );
  @override
  late final GeneratedColumn<DateTime> unlockedAt = GeneratedColumn<DateTime>(
    'unlocked_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [achievementId, unlockedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'unlocks';
  @override
  VerificationContext validateIntegrity(
    Insertable<Unlock> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('achievement_id')) {
      context.handle(
        _achievementIdMeta,
        achievementId.isAcceptableOrUnknown(
          data['achievement_id']!,
          _achievementIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_achievementIdMeta);
    }
    if (data.containsKey('unlocked_at')) {
      context.handle(
        _unlockedAtMeta,
        unlockedAt.isAcceptableOrUnknown(data['unlocked_at']!, _unlockedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_unlockedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {achievementId};
  @override
  Unlock map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Unlock(
      achievementId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}achievement_id'],
      )!,
      unlockedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}unlocked_at'],
      )!,
    );
  }

  @override
  $UnlocksTable createAlias(String alias) {
    return $UnlocksTable(attachedDatabase, alias);
  }
}

class Unlock extends DataClass implements Insertable<Unlock> {
  final String achievementId;
  final DateTime unlockedAt;
  const Unlock({required this.achievementId, required this.unlockedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['achievement_id'] = Variable<String>(achievementId);
    map['unlocked_at'] = Variable<DateTime>(unlockedAt);
    return map;
  }

  UnlocksCompanion toCompanion(bool nullToAbsent) {
    return UnlocksCompanion(
      achievementId: Value(achievementId),
      unlockedAt: Value(unlockedAt),
    );
  }

  factory Unlock.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Unlock(
      achievementId: serializer.fromJson<String>(json['achievementId']),
      unlockedAt: serializer.fromJson<DateTime>(json['unlockedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'achievementId': serializer.toJson<String>(achievementId),
      'unlockedAt': serializer.toJson<DateTime>(unlockedAt),
    };
  }

  Unlock copyWith({String? achievementId, DateTime? unlockedAt}) => Unlock(
    achievementId: achievementId ?? this.achievementId,
    unlockedAt: unlockedAt ?? this.unlockedAt,
  );
  Unlock copyWithCompanion(UnlocksCompanion data) {
    return Unlock(
      achievementId: data.achievementId.present
          ? data.achievementId.value
          : this.achievementId,
      unlockedAt: data.unlockedAt.present
          ? data.unlockedAt.value
          : this.unlockedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Unlock(')
          ..write('achievementId: $achievementId, ')
          ..write('unlockedAt: $unlockedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(achievementId, unlockedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Unlock &&
          other.achievementId == this.achievementId &&
          other.unlockedAt == this.unlockedAt);
}

class UnlocksCompanion extends UpdateCompanion<Unlock> {
  final Value<String> achievementId;
  final Value<DateTime> unlockedAt;
  final Value<int> rowid;
  const UnlocksCompanion({
    this.achievementId = const Value.absent(),
    this.unlockedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UnlocksCompanion.insert({
    required String achievementId,
    required DateTime unlockedAt,
    this.rowid = const Value.absent(),
  }) : achievementId = Value(achievementId),
       unlockedAt = Value(unlockedAt);
  static Insertable<Unlock> custom({
    Expression<String>? achievementId,
    Expression<DateTime>? unlockedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (achievementId != null) 'achievement_id': achievementId,
      if (unlockedAt != null) 'unlocked_at': unlockedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UnlocksCompanion copyWith({
    Value<String>? achievementId,
    Value<DateTime>? unlockedAt,
    Value<int>? rowid,
  }) {
    return UnlocksCompanion(
      achievementId: achievementId ?? this.achievementId,
      unlockedAt: unlockedAt ?? this.unlockedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (achievementId.present) {
      map['achievement_id'] = Variable<String>(achievementId.value);
    }
    if (unlockedAt.present) {
      map['unlocked_at'] = Variable<DateTime>(unlockedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UnlocksCompanion(')
          ..write('achievementId: $achievementId, ')
          ..write('unlockedAt: $unlockedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$ArenaDatabase extends GeneratedDatabase {
  _$ArenaDatabase(QueryExecutor e) : super(e);
  $ArenaDatabaseManager get managers => $ArenaDatabaseManager(this);
  late final $SessionsTable sessions = $SessionsTable(this);
  late final $SavedGamesTable savedGames = $SavedGamesTable(this);
  late final $UnlocksTable unlocks = $UnlocksTable(this);
  late final Index sessionsPlayedAt = Index(
    'sessions_played_at',
    'CREATE INDEX sessions_played_at ON sessions (played_at)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    sessions,
    savedGames,
    unlocks,
    sessionsPlayedAt,
  ];
}

typedef $$SessionsTableCreateCompanionBuilder =
    SessionsCompanion Function({
      required String id,
      required String gameId,
      required int difficulty,
      required bool won,
      required int score,
      required double performance,
      required int xp,
      required int durationMs,
      required String day,
      Value<String?> dailyDay,
      required DateTime playedAt,
      Value<String> metrics,
      Value<int> rowid,
    });
typedef $$SessionsTableUpdateCompanionBuilder =
    SessionsCompanion Function({
      Value<String> id,
      Value<String> gameId,
      Value<int> difficulty,
      Value<bool> won,
      Value<int> score,
      Value<double> performance,
      Value<int> xp,
      Value<int> durationMs,
      Value<String> day,
      Value<String?> dailyDay,
      Value<DateTime> playedAt,
      Value<String> metrics,
      Value<int> rowid,
    });

class $$SessionsTableFilterComposer
    extends Composer<_$ArenaDatabase, $SessionsTable> {
  $$SessionsTableFilterComposer({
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

  ColumnFilters<String> get gameId => $composableBuilder(
    column: $table.gameId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get difficulty => $composableBuilder(
    column: $table.difficulty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get won => $composableBuilder(
    column: $table.won,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get score => $composableBuilder(
    column: $table.score,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get performance => $composableBuilder(
    column: $table.performance,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get xp => $composableBuilder(
    column: $table.xp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dailyDay => $composableBuilder(
    column: $table.dailyDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get playedAt => $composableBuilder(
    column: $table.playedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get metrics => $composableBuilder(
    column: $table.metrics,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SessionsTableOrderingComposer
    extends Composer<_$ArenaDatabase, $SessionsTable> {
  $$SessionsTableOrderingComposer({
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

  ColumnOrderings<String> get gameId => $composableBuilder(
    column: $table.gameId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get difficulty => $composableBuilder(
    column: $table.difficulty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get won => $composableBuilder(
    column: $table.won,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get score => $composableBuilder(
    column: $table.score,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get performance => $composableBuilder(
    column: $table.performance,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get xp => $composableBuilder(
    column: $table.xp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dailyDay => $composableBuilder(
    column: $table.dailyDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get playedAt => $composableBuilder(
    column: $table.playedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get metrics => $composableBuilder(
    column: $table.metrics,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SessionsTableAnnotationComposer
    extends Composer<_$ArenaDatabase, $SessionsTable> {
  $$SessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get gameId =>
      $composableBuilder(column: $table.gameId, builder: (column) => column);

  GeneratedColumn<int> get difficulty => $composableBuilder(
    column: $table.difficulty,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get won =>
      $composableBuilder(column: $table.won, builder: (column) => column);

  GeneratedColumn<int> get score =>
      $composableBuilder(column: $table.score, builder: (column) => column);

  GeneratedColumn<double> get performance => $composableBuilder(
    column: $table.performance,
    builder: (column) => column,
  );

  GeneratedColumn<int> get xp =>
      $composableBuilder(column: $table.xp, builder: (column) => column);

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<String> get dailyDay =>
      $composableBuilder(column: $table.dailyDay, builder: (column) => column);

  GeneratedColumn<DateTime> get playedAt =>
      $composableBuilder(column: $table.playedAt, builder: (column) => column);

  GeneratedColumn<String> get metrics =>
      $composableBuilder(column: $table.metrics, builder: (column) => column);
}

class $$SessionsTableTableManager
    extends
        RootTableManager<
          _$ArenaDatabase,
          $SessionsTable,
          Session,
          $$SessionsTableFilterComposer,
          $$SessionsTableOrderingComposer,
          $$SessionsTableAnnotationComposer,
          $$SessionsTableCreateCompanionBuilder,
          $$SessionsTableUpdateCompanionBuilder,
          (Session, BaseReferences<_$ArenaDatabase, $SessionsTable, Session>),
          Session,
          PrefetchHooks Function()
        > {
  $$SessionsTableTableManager(_$ArenaDatabase db, $SessionsTable table)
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
                Value<String> id = const Value.absent(),
                Value<String> gameId = const Value.absent(),
                Value<int> difficulty = const Value.absent(),
                Value<bool> won = const Value.absent(),
                Value<int> score = const Value.absent(),
                Value<double> performance = const Value.absent(),
                Value<int> xp = const Value.absent(),
                Value<int> durationMs = const Value.absent(),
                Value<String> day = const Value.absent(),
                Value<String?> dailyDay = const Value.absent(),
                Value<DateTime> playedAt = const Value.absent(),
                Value<String> metrics = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessionsCompanion(
                id: id,
                gameId: gameId,
                difficulty: difficulty,
                won: won,
                score: score,
                performance: performance,
                xp: xp,
                durationMs: durationMs,
                day: day,
                dailyDay: dailyDay,
                playedAt: playedAt,
                metrics: metrics,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String gameId,
                required int difficulty,
                required bool won,
                required int score,
                required double performance,
                required int xp,
                required int durationMs,
                required String day,
                Value<String?> dailyDay = const Value.absent(),
                required DateTime playedAt,
                Value<String> metrics = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessionsCompanion.insert(
                id: id,
                gameId: gameId,
                difficulty: difficulty,
                won: won,
                score: score,
                performance: performance,
                xp: xp,
                durationMs: durationMs,
                day: day,
                dailyDay: dailyDay,
                playedAt: playedAt,
                metrics: metrics,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SessionsTable, Session>(table),
                  BaseReferences<_$ArenaDatabase, $SessionsTable, Session>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$ArenaDatabase,
      $SessionsTable,
      Session,
      $$SessionsTableFilterComposer,
      $$SessionsTableOrderingComposer,
      $$SessionsTableAnnotationComposer,
      $$SessionsTableCreateCompanionBuilder,
      $$SessionsTableUpdateCompanionBuilder,
      (Session, BaseReferences<_$ArenaDatabase, $SessionsTable, Session>),
      Session,
      PrefetchHooks Function()
    >;
typedef $$SavedGamesTableCreateCompanionBuilder =
    SavedGamesCompanion Function({
      required String gameId,
      Value<String> dailyDay,
      required int difficulty,
      required int seed,
      required int elapsedMs,
      required String state,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$SavedGamesTableUpdateCompanionBuilder =
    SavedGamesCompanion Function({
      Value<String> gameId,
      Value<String> dailyDay,
      Value<int> difficulty,
      Value<int> seed,
      Value<int> elapsedMs,
      Value<String> state,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$SavedGamesTableFilterComposer
    extends Composer<_$ArenaDatabase, $SavedGamesTable> {
  $$SavedGamesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get gameId => $composableBuilder(
    column: $table.gameId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dailyDay => $composableBuilder(
    column: $table.dailyDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get difficulty => $composableBuilder(
    column: $table.difficulty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get seed => $composableBuilder(
    column: $table.seed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get elapsedMs => $composableBuilder(
    column: $table.elapsedMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SavedGamesTableOrderingComposer
    extends Composer<_$ArenaDatabase, $SavedGamesTable> {
  $$SavedGamesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get gameId => $composableBuilder(
    column: $table.gameId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dailyDay => $composableBuilder(
    column: $table.dailyDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get difficulty => $composableBuilder(
    column: $table.difficulty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get seed => $composableBuilder(
    column: $table.seed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get elapsedMs => $composableBuilder(
    column: $table.elapsedMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SavedGamesTableAnnotationComposer
    extends Composer<_$ArenaDatabase, $SavedGamesTable> {
  $$SavedGamesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get gameId =>
      $composableBuilder(column: $table.gameId, builder: (column) => column);

  GeneratedColumn<String> get dailyDay =>
      $composableBuilder(column: $table.dailyDay, builder: (column) => column);

  GeneratedColumn<int> get difficulty => $composableBuilder(
    column: $table.difficulty,
    builder: (column) => column,
  );

  GeneratedColumn<int> get seed =>
      $composableBuilder(column: $table.seed, builder: (column) => column);

  GeneratedColumn<int> get elapsedMs =>
      $composableBuilder(column: $table.elapsedMs, builder: (column) => column);

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$SavedGamesTableTableManager
    extends
        RootTableManager<
          _$ArenaDatabase,
          $SavedGamesTable,
          SavedGame,
          $$SavedGamesTableFilterComposer,
          $$SavedGamesTableOrderingComposer,
          $$SavedGamesTableAnnotationComposer,
          $$SavedGamesTableCreateCompanionBuilder,
          $$SavedGamesTableUpdateCompanionBuilder,
          (
            SavedGame,
            BaseReferences<_$ArenaDatabase, $SavedGamesTable, SavedGame>,
          ),
          SavedGame,
          PrefetchHooks Function()
        > {
  $$SavedGamesTableTableManager(_$ArenaDatabase db, $SavedGamesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SavedGamesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SavedGamesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SavedGamesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> gameId = const Value.absent(),
                Value<String> dailyDay = const Value.absent(),
                Value<int> difficulty = const Value.absent(),
                Value<int> seed = const Value.absent(),
                Value<int> elapsedMs = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SavedGamesCompanion(
                gameId: gameId,
                dailyDay: dailyDay,
                difficulty: difficulty,
                seed: seed,
                elapsedMs: elapsedMs,
                state: state,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String gameId,
                Value<String> dailyDay = const Value.absent(),
                required int difficulty,
                required int seed,
                required int elapsedMs,
                required String state,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => SavedGamesCompanion.insert(
                gameId: gameId,
                dailyDay: dailyDay,
                difficulty: difficulty,
                seed: seed,
                elapsedMs: elapsedMs,
                state: state,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SavedGamesTable, SavedGame>(table),
                  BaseReferences<_$ArenaDatabase, $SavedGamesTable, SavedGame>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SavedGamesTableProcessedTableManager =
    ProcessedTableManager<
      _$ArenaDatabase,
      $SavedGamesTable,
      SavedGame,
      $$SavedGamesTableFilterComposer,
      $$SavedGamesTableOrderingComposer,
      $$SavedGamesTableAnnotationComposer,
      $$SavedGamesTableCreateCompanionBuilder,
      $$SavedGamesTableUpdateCompanionBuilder,
      (SavedGame, BaseReferences<_$ArenaDatabase, $SavedGamesTable, SavedGame>),
      SavedGame,
      PrefetchHooks Function()
    >;
typedef $$UnlocksTableCreateCompanionBuilder =
    UnlocksCompanion Function({
      required String achievementId,
      required DateTime unlockedAt,
      Value<int> rowid,
    });
typedef $$UnlocksTableUpdateCompanionBuilder =
    UnlocksCompanion Function({
      Value<String> achievementId,
      Value<DateTime> unlockedAt,
      Value<int> rowid,
    });

class $$UnlocksTableFilterComposer
    extends Composer<_$ArenaDatabase, $UnlocksTable> {
  $$UnlocksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get achievementId => $composableBuilder(
    column: $table.achievementId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get unlockedAt => $composableBuilder(
    column: $table.unlockedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$UnlocksTableOrderingComposer
    extends Composer<_$ArenaDatabase, $UnlocksTable> {
  $$UnlocksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get achievementId => $composableBuilder(
    column: $table.achievementId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get unlockedAt => $composableBuilder(
    column: $table.unlockedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$UnlocksTableAnnotationComposer
    extends Composer<_$ArenaDatabase, $UnlocksTable> {
  $$UnlocksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get achievementId => $composableBuilder(
    column: $table.achievementId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get unlockedAt => $composableBuilder(
    column: $table.unlockedAt,
    builder: (column) => column,
  );
}

class $$UnlocksTableTableManager
    extends
        RootTableManager<
          _$ArenaDatabase,
          $UnlocksTable,
          Unlock,
          $$UnlocksTableFilterComposer,
          $$UnlocksTableOrderingComposer,
          $$UnlocksTableAnnotationComposer,
          $$UnlocksTableCreateCompanionBuilder,
          $$UnlocksTableUpdateCompanionBuilder,
          (Unlock, BaseReferences<_$ArenaDatabase, $UnlocksTable, Unlock>),
          Unlock,
          PrefetchHooks Function()
        > {
  $$UnlocksTableTableManager(_$ArenaDatabase db, $UnlocksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UnlocksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UnlocksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UnlocksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> achievementId = const Value.absent(),
                Value<DateTime> unlockedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UnlocksCompanion(
                achievementId: achievementId,
                unlockedAt: unlockedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String achievementId,
                required DateTime unlockedAt,
                Value<int> rowid = const Value.absent(),
              }) => UnlocksCompanion.insert(
                achievementId: achievementId,
                unlockedAt: unlockedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UnlocksTable, Unlock>(table),
                  BaseReferences<_$ArenaDatabase, $UnlocksTable, Unlock>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$UnlocksTableProcessedTableManager =
    ProcessedTableManager<
      _$ArenaDatabase,
      $UnlocksTable,
      Unlock,
      $$UnlocksTableFilterComposer,
      $$UnlocksTableOrderingComposer,
      $$UnlocksTableAnnotationComposer,
      $$UnlocksTableCreateCompanionBuilder,
      $$UnlocksTableUpdateCompanionBuilder,
      (Unlock, BaseReferences<_$ArenaDatabase, $UnlocksTable, Unlock>),
      Unlock,
      PrefetchHooks Function()
    >;

class $ArenaDatabaseManager {
  final _$ArenaDatabase _db;
  $ArenaDatabaseManager(this._db);
  $$SessionsTableTableManager get sessions =>
      $$SessionsTableTableManager(_db, _db.sessions);
  $$SavedGamesTableTableManager get savedGames =>
      $$SavedGamesTableTableManager(_db, _db.savedGames);
  $$UnlocksTableTableManager get unlocks =>
      $$UnlocksTableTableManager(_db, _db.unlocks);
}

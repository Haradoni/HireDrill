import 'dart:math';
import 'dart:convert';

import 'package:hiredrill_engine/hiredrill_engine.dart';
import 'package:sqflite/sqflite.dart';

import 'onboarding_preferences.dart';
import 'practice_progress.dart';

typedef Session = PracticeSession<PracticeQuestion>;

enum SessionStatus { active, completed, interrupted, abandoned }

typedef SessionEntry = ({
  int id,
  PracticeKind kind,
  int level,
  PracticeMode mode,
  SessionStatus status,
  DateTime date,
  int? correct,
});

abstract interface class PracticeStore {
  Future<void> recoverInterrupted();
  Future<Map<PracticeKind, int>> unlockedLevels();
  Future<List<String>> recent(PracticeKind kind);
  Future<int?> draftId(PracticeKind kind, int level);
  Future<Session> read(int id);
  Future<List<SessionEntry>> history({int? before});
  Future<PracticeProgress> progress(DateTime now);
  Future<int> start(Session session, PracticeMode mode);
  Future<void> save(int id, Session session, Duration elapsed);
  Future<void> abandon(int id);
  Future<void> clear();
}

final class SqlitePracticeStore implements PracticeStore, OnboardingStore {
  SqlitePracticeStore({
    DatabaseFactory? factory,
    String? path,
    String? accountId,
  }) : _factory = factory ?? databaseFactory,
       _path = path,
       _accountId = accountId;

  final DatabaseFactory _factory;
  final String? _path;
  final String? _accountId;
  void Function()? onCompletion;
  Future<Database>? _opening;

  Future<Database> get _database => _opening ??= _open();

  Future<Database> _open() async {
    try {
      return await _factory.openDatabase(
        _path ??
            '${await _factory.getDatabasesPath()}/${_accountId == null ? 'hiredrill.db' : 'hiredrill-$_accountId.db'}',
        options: OpenDatabaseOptions(
          version: 3,
          onCreate: (db, _) async {
            await db.execute('''
              CREATE TABLE sessions (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                test_id TEXT NOT NULL,
                level INTEGER NOT NULL,
                mode TEXT NOT NULL,
                status TEXT NOT NULL,
                snapshot TEXT NOT NULL,
                fingerprints TEXT NOT NULL,
                responses TEXT NOT NULL DEFAULT '[]',
                started_at INTEGER NOT NULL,
                ended_at INTEGER,
                elapsed_ms INTEGER NOT NULL DEFAULT 0,
                correct INTEGER,
                passed INTEGER NOT NULL DEFAULT 0
              )
            ''');
            await db.execute(
              'CREATE INDEX sessions_test_id ON sessions(test_id, id)',
            );
            await db.execute(
              'CREATE INDEX sessions_history ON sessions(status, id)',
            );
            await db.execute('''
              CREATE UNIQUE INDEX sessions_active_level ON sessions(test_id, level, mode)
              WHERE status = 'active'
            ''');
            await _createSettings(db);
            await _createSync(db);
          },
          onUpgrade: (db, from, _) async {
            if (from < 2) await _createSettings(db);
            if (from < 3) await _createSync(db);
          },
        ),
      );
    } catch (_) {
      _opening = null;
      rethrow;
    }
  }

  Future<void> _createSync(Database db) async {
    await db.execute('ALTER TABLE sessions ADD COLUMN sync_id TEXT');
    await db.execute(
      'ALTER TABLE sessions ADD COLUMN uploaded INTEGER NOT NULL DEFAULT 0',
    );
    await db.execute(
      'UPDATE sessions SET sync_id = lower(hex(randomblob(16)))',
    );
    await db.execute(
      'CREATE UNIQUE INDEX sessions_sync_id ON sessions(sync_id)',
    );
    await db.execute(
      'CREATE TABLE removed_sessions (sync_id TEXT PRIMARY KEY, uploaded INTEGER NOT NULL)',
    );
  }

  Future<void> importGuestResults(SqlitePracticeStore guest) async {
    final rows = await (await guest._database).query(
      'sessions',
      where: "status = 'completed'",
    );
    for (final row in rows) {
      await mergeResult(row['sync_id'] as String, row, upload: true);
    }
  }

  Future<List<Map<String, Object?>>> pendingResults() async =>
      (await _database).query(
        'sessions',
        where: "status = 'completed' AND uploaded = 0",
        limit: 50,
      );

  Future<List<String>> pendingRemovals() async => [
    for (final row in await (await _database).query(
      'removed_sessions',
      where: 'uploaded = 0',
      limit: 50,
    ))
      row['sync_id'] as String,
  ];

  Future<void> markUploaded(String id, {bool removed = false}) async {
    await (await _database).update(
      removed ? 'removed_sessions' : 'sessions',
      {'uploaded': 1},
      where: 'sync_id = ?',
      whereArgs: [id],
    );
  }

  Future<bool> mergeResult(
    String id,
    Map<String, dynamic>? result, {
    bool upload = false,
  }) async {
    return (await _database).transaction((db) async {
      if (result == null) {
        await db.insert('removed_sessions', {
          'sync_id': id,
          'uploaded': 1,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
        return await db.delete(
              'sessions',
              where: 'sync_id = ?',
              whereArgs: [id],
            ) >
            0;
      }
      if ((await db.query(
        'removed_sessions',
        where: 'sync_id = ?',
        whereArgs: [id],
      )).isNotEmpty)
        return false;
      if ((await db.query(
        'sessions',
        columns: ['id'],
        where: 'sync_id = ?',
        whereArgs: [id],
      )).isNotEmpty)
        return false;
      final snapshot = result['snapshot'] as String;
      final responses = result['responses'] as String;
      final session = PracticeSession.restore(
        snapshot,
        (jsonDecode(responses) as List).cast<int?>(),
      );
      if (!session.completed) return false;
      return await db.insert('sessions', {
            'sync_id': id,
            'uploaded': upload ? 0 : 1,
            'test_id': session.kind.testId,
            'level': session.level,
            'mode': PracticeMode.values.byName(result['mode'] as String).name,
            'status': 'completed',
            'snapshot': snapshot,
            'responses': responses,
            'fingerprints': jsonEncode(
              session.questions.map((item) => item.fingerprint).toList(),
            ),
            'started_at': result['started_at'] as int,
            'ended_at': result['ended_at'] as int,
            'elapsed_ms': result['elapsed_ms'] as int,
            'correct': session.score.correct,
            'passed': session.score.passed ? 1 : 0,
          }, conflictAlgorithm: ConflictAlgorithm.ignore) !=
          0;
    });
  }

  Future<void> _createSettings(Database db) => db.execute('''
    CREATE TABLE settings (key TEXT PRIMARY KEY NOT NULL, value TEXT NOT NULL)
  ''');

  @override
  Future<OnboardingPreferences?> readOnboarding() async {
    final rows = await (await _database).query(
      'settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: ['onboarding'],
    );
    return rows.isEmpty
        ? null
        : OnboardingPreferences.decode(rows.single['value'] as String);
  }

  @override
  Future<void> saveOnboarding(OnboardingPreferences preferences) async {
    await (await _database).insert('settings', {
      'key': 'onboarding',
      'value': preferences.encode(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> close() async {
    if (_opening case final pending?) await (await pending).close();
    _opening = null;
  }

  @override
  Future<void> recoverInterrupted() async {
    await (await _database).update('sessions', {
      'status': 'interrupted',
      'ended_at': DateTime.now().millisecondsSinceEpoch,
    }, where: "status = 'active' AND mode = 'timed'");
  }

  @override
  Future<Map<PracticeKind, int>> unlockedLevels() async {
    final rows = await (await _database).rawQuery('''
      SELECT test_id, MAX(level) AS best FROM sessions
      WHERE status = 'completed' AND passed = 1 GROUP BY test_id
    ''');
    return {
      for (final row in rows)
        _kind(row['test_id']): ((row['best'] as int) + 1).clamp(1, lastLevel),
    };
  }

  @override
  Future<List<String>> recent(PracticeKind kind) async {
    final rows = await (await _database).query(
      'sessions',
      columns: ['fingerprints'],
      where: 'test_id = ?',
      whereArgs: [kind.testId],
      orderBy: 'id DESC',
      limit: recentLimit ~/ practiceLength,
    );
    return [
      for (final row in rows.reversed)
        ...(jsonDecode(row['fingerprints'] as String) as List).cast<String>(),
    ];
  }

  @override
  Future<int?> draftId(PracticeKind kind, int level) async {
    final rows = await (await _database).query(
      'sessions',
      columns: ['id'],
      where:
          "test_id = ? AND level = ? AND status = 'active' AND mode = 'untimed'",
      whereArgs: [kind.testId, level],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.single['id'] as int;
  }

  @override
  Future<Session> read(int id) async {
    final rows = await (await _database).query(
      'sessions',
      columns: ['snapshot', 'responses'],
      where: 'id = ?',
      whereArgs: [id],
    );
    final row = rows.single;
    return PracticeSession.restore(
      row['snapshot'] as String,
      (jsonDecode(row['responses'] as String) as List).cast<int?>(),
    );
  }

  @override
  Future<List<SessionEntry>> history({int? before}) async {
    final rows = await (await _database).query(
      'sessions',
      columns: [
        'id',
        'test_id',
        'level',
        'mode',
        'status',
        'ended_at',
        'correct',
      ],
      where:
          "status IN ('completed', 'interrupted')${before == null ? '' : ' AND (ended_at, id) < (SELECT ended_at, id FROM sessions WHERE id = ?)'}",
      whereArgs: before == null ? null : [before],
      orderBy: 'ended_at DESC, id DESC',
      limit: 30,
    );
    return [
      for (final row in rows)
        (
          id: row['id'] as int,
          kind: _kind(row['test_id']),
          level: row['level'] as int,
          mode: PracticeMode.values.byName(row['mode'] as String),
          status: SessionStatus.values.byName(row['status'] as String),
          date: DateTime.fromMillisecondsSinceEpoch(row['ended_at'] as int),
          correct: row['correct'] as int?,
        ),
    ];
  }

  static String _newSyncId() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  @override
  Future<int> start(Session session, PracticeMode mode) async =>
      (await _database).insert('sessions', {
        'sync_id': _newSyncId(),
        'test_id': session.kind.testId,
        'level': session.level,
        'mode': mode.name,
        'status': 'active',
        'snapshot': session.canonicalSnapshot,
        'fingerprints': jsonEncode(
          session.questions.map((item) => item.fingerprint).toList(),
        ),
        'started_at': DateTime.now().millisecondsSinceEpoch,
      });

  @override
  Future<PracticeProgress> progress(DateTime now) async {
    final localNow = now.toLocal();
    final start = DateTime(
      localNow.year,
      localNow.month,
      localNow.day - localNow.weekday - 6,
    );
    final end = DateTime(
      localNow.year,
      localNow.month,
      localNow.day + 8 - localNow.weekday,
    );
    return (await _database).transaction((db) async {
      final total = await db.rawQuery(
        "SELECT COUNT(*) FROM sessions WHERE status = 'completed'",
      );
      final recent = await db.query(
        'sessions',
        columns: ['ended_at'],
        where: "status = 'completed' AND ended_at >= ? AND ended_at < ?",
        whereArgs: [start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
      );
      return PracticeProgress(
        completed: Sqflite.firstIntValue(total)!,
        now: localNow,
        recentCompletions: recent.map(
          (row) => DateTime.fromMillisecondsSinceEpoch(row['ended_at'] as int),
        ),
      );
    });
  }

  @override
  Future<void> save(int id, Session session, Duration elapsed) async {
    final responses = jsonEncode(session.responses);
    final completed = session.completed;
    final data = <String, Object>{
      'responses': responses,
      'elapsed_ms': elapsed.inMilliseconds,
      if (completed) ...{
        'status': 'completed',
        'ended_at': DateTime.now().millisecondsSinceEpoch,
        'correct': session.score.correct,
        'passed': session.score.passed ? 1 : 0,
      },
    };
    await (await _database).transaction((db) async {
      final count = await db.update(
        'sessions',
        data,
        where: "id = ? AND status = 'active'",
        whereArgs: [id],
      );
      if (count == 1) return;
      final rows = await db.query('sessions', where: 'id = ?', whereArgs: [id]);
      if (completed &&
          rows.isNotEmpty &&
          rows.single['status'] == 'completed' &&
          rows.single['responses'] == responses)
        return;
      throw StateError('Session is no longer active.');
    });
    if (completed) onCompletion?.call();
  }

  @override
  Future<void> abandon(int id) async {
    await (await _database).update(
      'sessions',
      {'status': 'abandoned'},
      where: "id = ? AND status = 'active'",
      whereArgs: [id],
    );
  }

  @override
  Future<void> clear() async {
    await (await _database).transaction((db) async {
      if (_accountId != null) {
        await db.execute(
          "INSERT OR IGNORE INTO removed_sessions SELECT sync_id, 0 FROM sessions WHERE status = 'completed'",
        );
      }
      await db.delete('sessions');
    });
    onCompletion?.call();
  }

  static PracticeKind _kind(Object? id) =>
      PracticeKind.values.firstWhere((kind) => kind.testId == id);
}

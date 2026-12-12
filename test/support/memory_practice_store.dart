import 'package:hiredrill/data/practice_store.dart';
import 'package:hiredrill/data/practice_progress.dart';
import 'package:hiredrill_engine/hiredrill_engine.dart';

class MemoryPracticeStore implements PracticeStore {
  final entries = <int, SessionEntry>{};
  final snapshots = <int, String>{};
  final responses = <int, List<int?>>{};
  int _lastId = 0;

  SessionEntry _entry(
    int id,
    Session session,
    PracticeMode mode,
    SessionStatus status,
    int? correct,
  ) => (
    id: id,
    kind: session.kind,
    level: session.level,
    mode: mode,
    status: status,
    date: DateTime(2026, 12, 11),
    correct: correct,
  );

  @override
  Future<void> recoverInterrupted() async {
    for (final row in entries.values.toList()) {
      if (row.mode == PracticeMode.timed &&
          row.status == SessionStatus.active) {
        entries[row.id] = _entry(
          row.id,
          await read(row.id),
          row.mode,
          SessionStatus.interrupted,
          null,
        );
      }
    }
  }

  @override
  Future<Map<PracticeKind, int>> unlockedLevels() async {
    final levels = <PracticeKind, int>{};
    for (final entry in entries.values) {
      if ((entry.correct ?? 0) < 8) continue;
      final next = (entry.level + 1).clamp(1, lastLevel);
      if (next > (levels[entry.kind] ?? 1)) levels[entry.kind] = next;
    }
    return levels;
  }

  @override
  Future<List<String>> recent(PracticeKind kind) async {
    final history = <String>[];
    for (final entry in entries.values.where((entry) => entry.kind == kind)) {
      history.addAll(
        (await read(entry.id)).questions.map((q) => q.fingerprint),
      );
    }
    return history;
  }

  @override
  Future<int?> draftId(PracticeKind kind, int level) async {
    for (final entry in entries.values) {
      if (entry.kind == kind &&
          entry.level == level &&
          entry.mode == PracticeMode.untimed &&
          entry.status == SessionStatus.active) {
        return entry.id;
      }
    }
    return null;
  }

  @override
  Future<Session> read(int id) async =>
      PracticeSession.restore(snapshots[id]!, responses[id] ?? []);

  @override
  Future<List<SessionEntry>> history({int? before}) async => entries.values
      .where(
        (entry) =>
            entry.status == SessionStatus.completed ||
            entry.status == SessionStatus.interrupted,
      )
      .where((entry) => before == null || entry.id < before)
      .toList()
      .reversed
      .take(30)
      .toList();

  @override
  Future<PracticeProgress> progress(DateTime now) async {
    final completed = entries.values.where(
      (entry) => entry.status == SessionStatus.completed,
    );
    return PracticeProgress(
      completed: completed.length,
      now: now,
      recentCompletions: completed.map((entry) => entry.date),
    );
  }

  @override
  Future<int> start(Session session, PracticeMode mode) async {
    final id = ++_lastId;
    entries[id] = _entry(id, session, mode, SessionStatus.active, null);
    snapshots[id] = session.canonicalSnapshot;
    return id;
  }

  @override
  Future<void> save(int id, Session session, Duration elapsed) async {
    responses[id] = session.responses;
    if (session.completed) {
      entries[id] = _entry(
        id,
        session,
        entries[id]!.mode,
        SessionStatus.completed,
        session.score.correct,
      );
    }
  }

  @override
  Future<void> abandon(int id) async {
    final session = await read(id);
    entries[id] = _entry(
      id,
      session,
      entries[id]!.mode,
      SessionStatus.abandoned,
      null,
    );
  }

  @override
  Future<void> clear() async {
    entries.clear();
    responses.clear();
    snapshots.clear();
  }
}

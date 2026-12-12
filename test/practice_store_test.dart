import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiredrill/data/onboarding_preferences.dart';
import 'package:hiredrill/data/practice_store.dart';
import 'package:hiredrill_engine/hiredrill_engine.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test(
    'replaying a cloud result awards XP once and removal is durable',
    () async {
      sqfliteFfiInit();
      final store = SqlitePracticeStore(
        factory: databaseFactoryFfiNoIsolate,
        path: inMemoryDatabasePath,
        accountId: 'test-user',
      );
      addTearDown(store.close);
      final session = generateLetters(seed: 21, level: 1);
      for (var i = 0; i < session.questions.length; i++) {
        final question = session.questions[i];
        session.submit(i, question.choices.indexOf(question.answer));
      }
      final id = await store.start(session, PracticeMode.untimed);
      await store.save(id, session, Duration.zero);
      final result = (await store.pendingResults()).single;
      final syncId = result['sync_id'] as String;
      expect(await store.mergeResult(syncId, result), isFalse);
      expect((await store.history()).length, 1);
      expect((await store.unlockedLevels())[PracticeKind.letters], 2);
      await store.clear();
      expect(await store.pendingRemovals(), [syncId]);
      expect(await store.mergeResult(syncId, result), isFalse);
      expect(await store.history(), isEmpty);
    },
  );

  test(
    'upgrading an existing database keeps drafts and stores onboarding locally',
    () async {
      sqfliteFfiInit();
      final directory = await Directory.systemTemp.createTemp(
        'hiredrill-onboarding-',
      );
      final path = '${directory.path}/practice.db';
      final factory = databaseFactoryFfiNoIsolate;
      var store = SqlitePracticeStore(factory: factory, path: path);
      addTearDown(() async {
        await store.close();
        await directory.delete(recursive: true);
      });
      final running = generateLetters(seed: 27, level: 1)..submit(0, 1);
      final id = await store.start(running, PracticeMode.untimed);
      await store.save(id, running, Duration.zero);
      await store.close();
      final old = await factory.openDatabase(path);
      await old.execute('DROP TABLE settings');
      await old.execute('DROP INDEX sessions_sync_id');
      await old.execute('ALTER TABLE sessions DROP COLUMN sync_id');
      await old.execute('ALTER TABLE sessions DROP COLUMN uploaded');
      await old.execute('DROP TABLE removed_sessions');
      await old.setVersion(1);
      await old.close();

      store = SqlitePracticeStore(factory: factory, path: path);
      expect(await store.readOnboarding(), isNull);
      expect(await store.draftId(PracticeKind.letters, 1), id);
      expect((await store.read(id)).responses, [1]);
      await store.saveOnboarding(
        OnboardingPreferences(
          goal: RecruitmentGoal.cpns,
          topics: {PracticeKind.arithmetic},
          dailyMinutes: 10,
        ),
      );
      await store.close();
      store = SqlitePracticeStore(factory: factory, path: path);
      await store.clear();
      final preferences = await store.readOnboarding();
      expect(preferences?.goal, RecruitmentGoal.cpns);
      expect(preferences?.topics, {PracticeKind.arithmetic});
      expect(preferences?.dailyMinutes, 10);
    },
  );

  test(
    'file database survives reopening and clears progress with history',
    () async {
      sqfliteFfiInit();
      final directory = await Directory.systemTemp.createTemp('hiredrill-db-');
      final path = '${directory.path}/practice.db';
      SqlitePracticeStore open() =>
          SqlitePracticeStore(factory: databaseFactoryFfiNoIsolate, path: path);
      var store = open();
      addTearDown(() async {
        await store.close();
        await directory.delete(recursive: true);
      });

      final finished = generatePractice(seed: 10, level: 1);
      final doneId = await store.start(finished, PracticeMode.untimed);
      for (var index = 0; index < finished.questions.length; index++) {
        final question = finished.questions[index];
        finished.submit(
          index,
          index == 9 ? null : question.choices.indexOf(question.answer),
        );
      }
      await store.save(doneId, finished, const Duration(seconds: 32));
      await store.save(doneId, finished, const Duration(seconds: 32));
      final draft = generatePractice(seed: 14, level: 2)..submit(0, 2);
      final draftId = await store.start(draft, PracticeMode.untimed);
      await store.save(draftId, draft, const Duration(seconds: 7));
      final timed = generateLetters(seed: 59, level: 1)..submit(0, 1);
      final timedId = await store.start(timed, PracticeMode.timed);
      await store.save(timedId, timed, const Duration(seconds: 11));
      await store.close();
      store = open();

      await store.recoverInterrupted();
      expect(await store.unlockedLevels(), {PracticeKind.numbers: 2});
      expect(await store.recent(PracticeKind.numbers), hasLength(20));
      final history = await store.history();
      expect(history.map((entry) => entry.id), [timedId, doneId]);
      expect(history.first.status, SessionStatus.interrupted);
      expect(history.last.correct, 9);
      final progress = await store.progress(history.last.date);
      expect(progress.totalXp, 25);
      expect(progress.level, 1);
      expect(progress.thisWeek[history.last.date.weekday - 1], 1);
      expect(progress.lastWeek, List.filled(7, 0));
      final day = history.last.date;
      final nextMonday = DateTime(
        day.year,
        day.month,
        day.day + 8 - day.weekday,
      );
      final nextWeek = await store.progress(nextMonday);
      expect(nextWeek.thisWeek, List.filled(7, 0));
      expect(nextWeek.lastWeek[day.weekday - 1], 1);
      expect(
        (await store.read(doneId)).canonicalSnapshot,
        finished.canonicalSnapshot,
      );
      expect(await store.draftId(PracticeKind.numbers, 2), draftId);
      expect((await store.read(draftId)).responses, [2]);
      expect(await store.draftId(PracticeKind.letters, 1), isNull);
      await expectLater(
        store.save(timedId, timed, Duration.zero),
        throwsStateError,
      );
      for (var seed = 100; seed < 103; seed++) {
        final replay = generatePractice(seed: seed, level: 1);
        final replayId = await store.start(replay, PracticeMode.untimed);
        for (var i = 0; i < replay.questions.length; i++) {
          replay.submit(i, null);
        }
        await store.save(replayId, replay, Duration.zero);
      }
      final levelUp = await store.progress(DateTime.now());
      expect(levelUp.totalXp, 100);
      expect(levelUp.level, 2);
      expect(levelUp.levelXp, 0);
      await store.clear();
      expect((await store.progress(history.last.date)).totalXp, 0);
      expect(await store.history(), isEmpty);
      expect(await store.unlockedLevels(), isEmpty);
      expect(await store.recent(PracticeKind.numbers), isEmpty);
      expect(await store.draftId(PracticeKind.numbers, 2), isNull);
    },
  );
}

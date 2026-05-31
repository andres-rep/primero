import 'package:app_polla/features/competition/domain/entities/team.dart';
import 'package:app_polla/features/lock/domain/usecases/manage_prediction_lock.dart';
import 'package:app_polla/features/match/domain/entities/match.dart';
import 'package:app_polla/features/prediction/domain/entities/prediction.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late ManagePredictionLock lockManager;

  const homeTeam = Team(id: 'team-home', name: 'Home FC');
  const awayTeam = Team(id: 'team-away', name: 'Away FC');

  setUp(() {
    lockManager = ManagePredictionLock();
  });

  Match createMatch({
    required DateTime scheduledAt,
    MatchStatus status = MatchStatus.scheduled,
  }) {
    return Match(
      id: 'match-1',
      competitionId: 'comp-1',
      phaseId: 'phase-1',
      homeTeam: homeTeam,
      awayTeam: awayTeam,
      scheduledAt: scheduledAt,
      status: status,
      isEnabled: true,
    );
  }

  group('ManagePredictionLock - calculateLockStatus', () {
    group('unlocked state', () {
      test('returns unlocked when current time is well before lock time', () {
        final matchStart = DateTime(2026, 6, 15, 20, 0);
        final now = DateTime(2026, 6, 15, 19, 0); // 60 min before
        final match = createMatch(scheduledAt: matchStart);

        final status = lockManager.calculateLockStatus(match, now);

        expect(status, LockStatus.unlocked);
      });

      test('returns unlocked when current time is exactly 6 minutes before', () {
        final matchStart = DateTime(2026, 6, 15, 20, 0);
        final now = DateTime(2026, 6, 15, 19, 54); // 6 min before
        final match = createMatch(scheduledAt: matchStart);

        final status = lockManager.calculateLockStatus(match, now);

        expect(status, LockStatus.unlocked);
      });

      test('returns unlocked 1 second before lock time', () {
        final matchStart = DateTime(2026, 6, 15, 20, 0);
        // Lock time is 19:55:00, so 19:54:59 is still unlocked
        final now = DateTime(2026, 6, 15, 19, 54, 59);
        final match = createMatch(scheduledAt: matchStart);

        final status = lockManager.calculateLockStatus(match, now);

        expect(status, LockStatus.unlocked);
      });
    });

    group('lockedFirstHalf state', () {
      test('returns lockedFirstHalf exactly at lock time (5 min before start)', () {
        final matchStart = DateTime(2026, 6, 15, 20, 0);
        final now = DateTime(2026, 6, 15, 19, 55); // exactly 5 min before
        final match = createMatch(scheduledAt: matchStart);

        final status = lockManager.calculateLockStatus(match, now);

        expect(status, LockStatus.lockedFirstHalf);
      });

      test('returns lockedFirstHalf 1 minute before match start', () {
        final matchStart = DateTime(2026, 6, 15, 20, 0);
        final now = DateTime(2026, 6, 15, 19, 59);
        final match = createMatch(scheduledAt: matchStart);

        final status = lockManager.calculateLockStatus(match, now);

        expect(status, LockStatus.lockedFirstHalf);
      });

      test('returns lockedFirstHalf at match start time when status is still scheduled', () {
        final matchStart = DateTime(2026, 6, 15, 20, 0);
        final now = DateTime(2026, 6, 15, 20, 0);
        final match = createMatch(scheduledAt: matchStart);

        final status = lockManager.calculateLockStatus(match, now);

        expect(status, LockStatus.lockedFirstHalf);
      });

      test('returns lockedFirstHalf after match start when status is still scheduled', () {
        final matchStart = DateTime(2026, 6, 15, 20, 0);
        final now = DateTime(2026, 6, 15, 20, 10);
        final match = createMatch(scheduledAt: matchStart);

        final status = lockManager.calculateLockStatus(match, now);

        expect(status, LockStatus.lockedFirstHalf);
      });
    });

    group('unlockedHalfTime state', () {
      test('returns unlockedHalfTime when match status is halfTime', () {
        final matchStart = DateTime(2026, 6, 15, 20, 0);
        final now = DateTime(2026, 6, 15, 20, 47);
        final match = createMatch(
          scheduledAt: matchStart,
          status: MatchStatus.halfTime,
        );

        final status = lockManager.calculateLockStatus(match, now);

        expect(status, LockStatus.unlockedHalfTime);
      });

      test('returns unlockedHalfTime regardless of time when status is halfTime', () {
        final matchStart = DateTime(2026, 6, 15, 20, 0);
        final now = DateTime(2026, 6, 15, 21, 0);
        final match = createMatch(
          scheduledAt: matchStart,
          status: MatchStatus.halfTime,
        );

        final status = lockManager.calculateLockStatus(match, now);

        expect(status, LockStatus.unlockedHalfTime);
      });
    });

    group('lockedDefinitive state', () {
      test('returns lockedDefinitive when match is live (second half)', () {
        final matchStart = DateTime(2026, 6, 15, 20, 0);
        final now = DateTime(2026, 6, 15, 21, 5);
        final match = createMatch(
          scheduledAt: matchStart,
          status: MatchStatus.live,
        );

        final status = lockManager.calculateLockStatus(match, now);

        expect(status, LockStatus.lockedDefinitive);
      });

      test('returns lockedDefinitive when match is finished', () {
        final matchStart = DateTime(2026, 6, 15, 20, 0);
        final now = DateTime(2026, 6, 15, 22, 0);
        final match = createMatch(
          scheduledAt: matchStart,
          status: MatchStatus.finished,
        );

        final status = lockManager.calculateLockStatus(match, now);

        expect(status, LockStatus.lockedDefinitive);
      });

      test('returns lockedDefinitive when match is postponed', () {
        final matchStart = DateTime(2026, 6, 15, 20, 0);
        final now = DateTime(2026, 6, 15, 19, 0);
        final match = createMatch(
          scheduledAt: matchStart,
          status: MatchStatus.postponed,
        );

        final status = lockManager.calculateLockStatus(match, now);

        expect(status, LockStatus.lockedDefinitive);
      });
    });

    group('edge cases', () {
      test('finished match returns lockedDefinitive even if time is before lock time', () {
        final matchStart = DateTime(2026, 6, 15, 20, 0);
        final now = DateTime(2026, 6, 15, 18, 0); // well before lock time
        final match = createMatch(
          scheduledAt: matchStart,
          status: MatchStatus.finished,
        );

        final status = lockManager.calculateLockStatus(match, now);

        expect(status, LockStatus.lockedDefinitive);
      });

      test('postponed match returns lockedDefinitive regardless of time', () {
        final matchStart = DateTime(2026, 6, 15, 20, 0);
        final now = DateTime(2026, 6, 14, 10, 0); // day before
        final match = createMatch(
          scheduledAt: matchStart,
          status: MatchStatus.postponed,
        );

        final status = lockManager.calculateLockStatus(match, now);

        expect(status, LockStatus.lockedDefinitive);
      });
    });
  });

  group('ManagePredictionLock - shouldDiscardUnsavedChanges', () {
    test('returns true when transitioning from unlocked to lockedFirstHalf', () {
      final result = lockManager.shouldDiscardUnsavedChanges(
        LockStatus.unlocked,
        LockStatus.lockedFirstHalf,
      );

      expect(result, isTrue);
    });

    test('returns true when transitioning from unlocked to lockedDefinitive', () {
      final result = lockManager.shouldDiscardUnsavedChanges(
        LockStatus.unlocked,
        LockStatus.lockedDefinitive,
      );

      expect(result, isTrue);
    });

    test('returns true when transitioning from unlockedHalfTime to lockedDefinitive', () {
      final result = lockManager.shouldDiscardUnsavedChanges(
        LockStatus.unlockedHalfTime,
        LockStatus.lockedDefinitive,
      );

      expect(result, isTrue);
    });

    test('returns false when transitioning from lockedFirstHalf to unlockedHalfTime', () {
      final result = lockManager.shouldDiscardUnsavedChanges(
        LockStatus.lockedFirstHalf,
        LockStatus.unlockedHalfTime,
      );

      expect(result, isFalse);
    });

    test('returns false when transitioning from lockedFirstHalf to lockedDefinitive', () {
      final result = lockManager.shouldDiscardUnsavedChanges(
        LockStatus.lockedFirstHalf,
        LockStatus.lockedDefinitive,
      );

      expect(result, isFalse);
    });

    test('returns false when status does not change (unlocked to unlocked)', () {
      final result = lockManager.shouldDiscardUnsavedChanges(
        LockStatus.unlocked,
        LockStatus.unlocked,
      );

      expect(result, isFalse);
    });

    test('returns false when status does not change (lockedDefinitive to lockedDefinitive)', () {
      final result = lockManager.shouldDiscardUnsavedChanges(
        LockStatus.lockedDefinitive,
        LockStatus.lockedDefinitive,
      );

      expect(result, isFalse);
    });

    test('returns false when transitioning from unlocked to unlockedHalfTime', () {
      // This is an unusual transition but both are unlocked states
      final result = lockManager.shouldDiscardUnsavedChanges(
        LockStatus.unlocked,
        LockStatus.unlockedHalfTime,
      );

      expect(result, isFalse);
    });
  });

  group('ManagePredictionLock - getTimeUntilNextUnlock', () {
    test('returns null when status is unlocked', () {
      final matchStart = DateTime(2026, 6, 15, 20, 0);
      final now = DateTime(2026, 6, 15, 19, 0);
      final match = createMatch(scheduledAt: matchStart);

      final duration = lockManager.getTimeUntilNextUnlock(match, now);

      expect(duration, isNull);
    });

    test('returns null when status is lockedFirstHalf', () {
      final matchStart = DateTime(2026, 6, 15, 20, 0);
      final now = DateTime(2026, 6, 15, 19, 56);
      final match = createMatch(scheduledAt: matchStart);

      final duration = lockManager.getTimeUntilNextUnlock(match, now);

      expect(duration, isNull);
    });

    test('returns null when status is unlockedHalfTime', () {
      final matchStart = DateTime(2026, 6, 15, 20, 0);
      final now = DateTime(2026, 6, 15, 20, 47);
      final match = createMatch(
        scheduledAt: matchStart,
        status: MatchStatus.halfTime,
      );

      final duration = lockManager.getTimeUntilNextUnlock(match, now);

      expect(duration, isNull);
    });

    test('returns null when status is lockedDefinitive', () {
      final matchStart = DateTime(2026, 6, 15, 20, 0);
      final now = DateTime(2026, 6, 15, 21, 5);
      final match = createMatch(
        scheduledAt: matchStart,
        status: MatchStatus.live,
      );

      final duration = lockManager.getTimeUntilNextUnlock(match, now);

      expect(duration, isNull);
    });

    test('returns null for finished match', () {
      final matchStart = DateTime(2026, 6, 15, 20, 0);
      final now = DateTime(2026, 6, 15, 22, 0);
      final match = createMatch(
        scheduledAt: matchStart,
        status: MatchStatus.finished,
      );

      final duration = lockManager.getTimeUntilNextUnlock(match, now);

      expect(duration, isNull);
    });
  });

  group('ManagePredictionLock - state machine transitions', () {
    test('full lifecycle: unlocked → lockedFirstHalf → unlockedHalfTime → lockedDefinitive', () {
      final matchStart = DateTime(2026, 6, 15, 20, 0);

      // Phase 1: unlocked (well before match)
      final beforeLock = DateTime(2026, 6, 15, 19, 50);
      var match = createMatch(scheduledAt: matchStart);
      expect(
        lockManager.calculateLockStatus(match, beforeLock),
        LockStatus.unlocked,
      );

      // Phase 2: lockedFirstHalf (5 min before match, still scheduled)
      final atLockTime = DateTime(2026, 6, 15, 19, 55);
      expect(
        lockManager.calculateLockStatus(match, atLockTime),
        LockStatus.lockedFirstHalf,
      );

      // Phase 3: unlockedHalfTime (match enters half time)
      final duringHalfTime = DateTime(2026, 6, 15, 20, 47);
      match = createMatch(
        scheduledAt: matchStart,
        status: MatchStatus.halfTime,
      );
      expect(
        lockManager.calculateLockStatus(match, duringHalfTime),
        LockStatus.unlockedHalfTime,
      );

      // Phase 4: lockedDefinitive (second half starts)
      final secondHalf = DateTime(2026, 6, 15, 21, 5);
      match = createMatch(
        scheduledAt: matchStart,
        status: MatchStatus.live,
      );
      expect(
        lockManager.calculateLockStatus(match, secondHalf),
        LockStatus.lockedDefinitive,
      );

      // Phase 5: lockedDefinitive (match finished)
      final afterMatch = DateTime(2026, 6, 15, 22, 0);
      match = createMatch(
        scheduledAt: matchStart,
        status: MatchStatus.finished,
      );
      expect(
        lockManager.calculateLockStatus(match, afterMatch),
        LockStatus.lockedDefinitive,
      );
    });

    test('discard changes detected on transition from unlocked to lockedFirstHalf', () {
      final previousStatus = LockStatus.unlocked;
      final newStatus = LockStatus.lockedFirstHalf;

      expect(
        lockManager.shouldDiscardUnsavedChanges(previousStatus, newStatus),
        isTrue,
      );
    });

    test('discard changes detected on transition from unlockedHalfTime to lockedDefinitive', () {
      final previousStatus = LockStatus.unlockedHalfTime;
      final newStatus = LockStatus.lockedDefinitive;

      expect(
        lockManager.shouldDiscardUnsavedChanges(previousStatus, newStatus),
        isTrue,
      );
    });

    test('no discard on transition from lockedFirstHalf to unlockedHalfTime', () {
      final previousStatus = LockStatus.lockedFirstHalf;
      final newStatus = LockStatus.unlockedHalfTime;

      expect(
        lockManager.shouldDiscardUnsavedChanges(previousStatus, newStatus),
        isFalse,
      );
    });
  });

  group('ManagePredictionLock - constants', () {
    test('lockBeforeStart is 5 minutes', () {
      expect(
        ManagePredictionLock.lockBeforeStart,
        const Duration(minutes: 5),
      );
    });

    test('unlockTimeout is 30 seconds', () {
      expect(
        ManagePredictionLock.unlockTimeout,
        const Duration(seconds: 30),
      );
    });
  });
}

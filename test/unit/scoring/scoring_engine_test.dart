import 'package:app_polla/features/match/domain/entities/match.dart';
import 'package:app_polla/features/prediction/domain/entities/prediction.dart';
import 'package:app_polla/features/scoring/domain/entities/score.dart';
import 'package:app_polla/features/scoring/domain/usecases/scoring_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late ScoringEngine engine;

  setUp(() {
    engine = ScoringEngine();
  });

  group('ScoringEngine - calculateMatchScore', () {
    const matchId = 'match-1';

    test('perfect prediction with penalties scores 23 points', () {
      const prediction = PredictionData(
        homeFirstHalf: 1,
        awayFirstHalf: 0,
        homeSecondHalf: 1,
        awaySecondHalf: 1,
        homeFullTime: 2,
        awayFullTime: 1,
        totalGoals: 3,
        yellowCards: 4,
        redCards: 1,
        penaltyWinnerId: 'team-a',
      );

      const result = MatchResult(
        homeFirstHalf: 1,
        awayFirstHalf: 0,
        homeSecondHalf: 1,
        awaySecondHalf: 1,
        homeFullTime: 2,
        awayFullTime: 1,
        yellowCards: 4,
        redCards: 1,
        penalties: PenaltyResult(
          homeScore: 5,
          awayScore: 3,
          winnerId: 'team-a',
        ),
      );

      final score = engine.calculateMatchScore(prediction, result, matchId);

      expect(score.firstHalfPoints, 3);
      expect(score.secondHalfPoints, 3);
      expect(score.finalResultPoints, 5);
      expect(score.totalGoalsPoints, 3);
      expect(score.yellowCardPoints, 2);
      expect(score.redCardPoints, 2);
      expect(score.penaltyPoints, 5);
      expect(score.total, 23);
      expect(score.matchId, matchId);
    });

    test('all wrong prediction scores 0 points', () {
      const prediction = PredictionData(
        homeFirstHalf: 3,
        awayFirstHalf: 3,
        homeSecondHalf: 3,
        awaySecondHalf: 3,
        homeFullTime: 6,
        awayFullTime: 6,
        totalGoals: 12,
        yellowCards: 10,
        redCards: 5,
        penaltyWinnerId: 'team-b',
      );

      const result = MatchResult(
        homeFirstHalf: 1,
        awayFirstHalf: 0,
        homeSecondHalf: 1,
        awaySecondHalf: 1,
        homeFullTime: 2,
        awayFullTime: 1,
        yellowCards: 4,
        redCards: 1,
        penalties: PenaltyResult(
          homeScore: 5,
          awayScore: 3,
          winnerId: 'team-a',
        ),
      );

      final score = engine.calculateMatchScore(prediction, result, matchId);

      expect(score.firstHalfPoints, 0);
      expect(score.secondHalfPoints, 0);
      expect(score.finalResultPoints, 0);
      expect(score.totalGoalsPoints, 0);
      expect(score.yellowCardPoints, 0);
      expect(score.redCardPoints, 0);
      expect(score.penaltyPoints, 0);
      expect(score.total, 0);
    });

    test('partial correct - only first half correct scores 3 points', () {
      const prediction = PredictionData(
        homeFirstHalf: 1,
        awayFirstHalf: 0,
        homeSecondHalf: 0,
        awaySecondHalf: 0,
        homeFullTime: 0,
        awayFullTime: 0,
        totalGoals: 0,
        yellowCards: 0,
        redCards: 0,
        penaltyWinnerId: null,
      );

      const result = MatchResult(
        homeFirstHalf: 1,
        awayFirstHalf: 0,
        homeSecondHalf: 2,
        awaySecondHalf: 1,
        homeFullTime: 3,
        awayFullTime: 1,
        yellowCards: 3,
        redCards: 2,
      );

      final score = engine.calculateMatchScore(prediction, result, matchId);

      expect(score.firstHalfPoints, 3);
      expect(score.secondHalfPoints, 0);
      expect(score.finalResultPoints, 0);
      expect(score.totalGoalsPoints, 0);
      expect(score.yellowCardPoints, 0);
      expect(score.redCardPoints, 0);
      expect(score.penaltyPoints, 0);
      expect(score.total, 3);
    });

    test('no penalties scenario - penalty category ignored', () {
      const prediction = PredictionData(
        homeFirstHalf: 1,
        awayFirstHalf: 0,
        homeSecondHalf: 1,
        awaySecondHalf: 1,
        homeFullTime: 2,
        awayFullTime: 1,
        totalGoals: 3,
        yellowCards: 4,
        redCards: 1,
        penaltyWinnerId: 'team-a',
      );

      const result = MatchResult(
        homeFirstHalf: 1,
        awayFirstHalf: 0,
        homeSecondHalf: 1,
        awaySecondHalf: 1,
        homeFullTime: 2,
        awayFullTime: 1,
        yellowCards: 4,
        redCards: 1,
        // No penalties
      );

      final score = engine.calculateMatchScore(prediction, result, matchId);

      expect(score.firstHalfPoints, 3);
      expect(score.secondHalfPoints, 3);
      expect(score.finalResultPoints, 5);
      expect(score.totalGoalsPoints, 3);
      expect(score.yellowCardPoints, 2);
      expect(score.redCardPoints, 2);
      expect(score.penaltyPoints, 0); // Ignored, not deducted
      expect(score.total, 18); // 3+3+5+3+2+2 = 18
    });

    test('null prediction fields score 0 for each null category', () {
      const prediction = PredictionData(
        homeFirstHalf: null,
        awayFirstHalf: null,
        homeSecondHalf: null,
        awaySecondHalf: null,
        homeFullTime: null,
        awayFullTime: null,
        totalGoals: null,
        yellowCards: null,
        redCards: null,
        penaltyWinnerId: null,
      );

      const result = MatchResult(
        homeFirstHalf: 1,
        awayFirstHalf: 0,
        homeSecondHalf: 1,
        awaySecondHalf: 1,
        homeFullTime: 2,
        awayFullTime: 1,
        yellowCards: 4,
        redCards: 1,
        penalties: PenaltyResult(
          homeScore: 5,
          awayScore: 3,
          winnerId: 'team-a',
        ),
      );

      final score = engine.calculateMatchScore(prediction, result, matchId);

      expect(score.firstHalfPoints, 0);
      expect(score.secondHalfPoints, 0);
      expect(score.finalResultPoints, 0);
      expect(score.totalGoalsPoints, 0);
      expect(score.yellowCardPoints, 0);
      expect(score.redCardPoints, 0);
      expect(score.penaltyPoints, 0);
      expect(score.total, 0);
    });

    test('total is always >= 0 regardless of prediction values', () {
      const prediction = PredictionData(
        homeFirstHalf: -1,
        awayFirstHalf: -1,
        homeSecondHalf: -1,
        awaySecondHalf: -1,
        homeFullTime: -1,
        awayFullTime: -1,
        totalGoals: -1,
        yellowCards: -1,
        redCards: -1,
        penaltyWinnerId: 'wrong-team',
      );

      const result = MatchResult(
        homeFirstHalf: 1,
        awayFirstHalf: 0,
        homeSecondHalf: 1,
        awaySecondHalf: 1,
        homeFullTime: 2,
        awayFullTime: 1,
        yellowCards: 4,
        redCards: 1,
        penalties: PenaltyResult(
          homeScore: 5,
          awayScore: 3,
          winnerId: 'team-a',
        ),
      );

      final score = engine.calculateMatchScore(prediction, result, matchId);

      expect(score.total, greaterThanOrEqualTo(0));
    });

    test('partially null prediction - only some fields filled', () {
      const prediction = PredictionData(
        homeFirstHalf: 1,
        awayFirstHalf: 0,
        homeSecondHalf: null, // not filled
        awaySecondHalf: null, // not filled
        homeFullTime: 2,
        awayFullTime: 1,
        totalGoals: null, // not filled
        yellowCards: 4,
        redCards: null, // not filled
        penaltyWinnerId: null,
      );

      const result = MatchResult(
        homeFirstHalf: 1,
        awayFirstHalf: 0,
        homeSecondHalf: 1,
        awaySecondHalf: 1,
        homeFullTime: 2,
        awayFullTime: 1,
        yellowCards: 4,
        redCards: 1,
      );

      final score = engine.calculateMatchScore(prediction, result, matchId);

      expect(score.firstHalfPoints, 3); // correct
      expect(score.secondHalfPoints, 0); // null → 0
      expect(score.finalResultPoints, 5); // correct
      expect(score.totalGoalsPoints, 0); // null → 0
      expect(score.yellowCardPoints, 2); // correct
      expect(score.redCardPoints, 0); // null → 0
      expect(score.penaltyPoints, 0); // no penalties in result
      expect(score.total, 10); // 3+0+5+0+2+0+0 = 10
    });

    test('one half of first half null scores 0 for first half', () {
      // Only homeFirstHalf is filled, awayFirstHalf is null
      const prediction = PredictionData(
        homeFirstHalf: 1,
        awayFirstHalf: null,
      );

      const result = MatchResult(
        homeFirstHalf: 1,
        awayFirstHalf: 0,
        homeSecondHalf: 1,
        awaySecondHalf: 1,
        homeFullTime: 2,
        awayFullTime: 1,
        yellowCards: 4,
        redCards: 1,
      );

      final score = engine.calculateMatchScore(prediction, result, matchId);

      expect(score.firstHalfPoints, 0);
    });
  });

  group('ScoringEngine - constants', () {
    test('scoring constants have correct values', () {
      expect(ScoringEngine.firstHalfExact, 3);
      expect(ScoringEngine.secondHalfExact, 3);
      expect(ScoringEngine.finalResultExact, 5);
      expect(ScoringEngine.totalGoalsExact, 3);
      expect(ScoringEngine.yellowCardsExact, 2);
      expect(ScoringEngine.redCardsExact, 2);
      expect(ScoringEngine.penaltyWinnerCorrect, 5);
    });

    test('maximum possible score with penalties is 23', () {
      const maxScore = ScoringEngine.firstHalfExact +
          ScoringEngine.secondHalfExact +
          ScoringEngine.finalResultExact +
          ScoringEngine.totalGoalsExact +
          ScoringEngine.yellowCardsExact +
          ScoringEngine.redCardsExact +
          ScoringEngine.penaltyWinnerCorrect;
      expect(maxScore, 23);
    });

    test('maximum possible score without penalties is 18', () {
      const maxScore = ScoringEngine.firstHalfExact +
          ScoringEngine.secondHalfExact +
          ScoringEngine.finalResultExact +
          ScoringEngine.totalGoalsExact +
          ScoringEngine.yellowCardsExact +
          ScoringEngine.redCardsExact;
      expect(maxScore, 18);
    });
  });

  group('MatchScore - entity', () {
    test('MatchScore supports value equality', () {
      const score1 = MatchScore(
        matchId: 'match-1',
        firstHalfPoints: 3,
        secondHalfPoints: 3,
        finalResultPoints: 5,
        totalGoalsPoints: 3,
        yellowCardPoints: 2,
        redCardPoints: 2,
        penaltyPoints: 5,
        total: 23,
      );

      const score2 = MatchScore(
        matchId: 'match-1',
        firstHalfPoints: 3,
        secondHalfPoints: 3,
        finalResultPoints: 5,
        totalGoalsPoints: 3,
        yellowCardPoints: 2,
        redCardPoints: 2,
        penaltyPoints: 5,
        total: 23,
      );

      expect(score1, equals(score2));
    });
  });

  group('ParticipantScore - entity', () {
    test('ParticipantScore supports value equality', () {
      const participantScore1 = ParticipantScore(
        participantId: 'p1',
        pollaId: 'polla-1',
        totalPoints: 23,
        exactFinalResults: 1,
        exactFirstHalfResults: 1,
        matchScores: [],
      );

      const participantScore2 = ParticipantScore(
        participantId: 'p1',
        pollaId: 'polla-1',
        totalPoints: 23,
        exactFinalResults: 1,
        exactFirstHalfResults: 1,
        matchScores: [],
      );

      expect(participantScore1, equals(participantScore2));
    });
  });
}

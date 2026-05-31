import 'package:app_polla/features/scoring/domain/entities/score.dart';
import 'package:app_polla/features/scoring/domain/usecases/calculate_ranking.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late CalculateRanking calculateRanking;

  setUp(() {
    calculateRanking = CalculateRanking();
  });

  /// Helper to create a ParticipantScore with minimal boilerplate.
  ParticipantScore makeScore({
    required String id,
    required int totalPoints,
    int exactFinalResults = 0,
    int exactFirstHalfResults = 0,
  }) {
    return ParticipantScore(
      participantId: id,
      pollaId: 'polla-1',
      totalPoints: totalPoints,
      exactFinalResults: exactFinalResults,
      exactFirstHalfResults: exactFirstHalfResults,
      matchScores: const [],
    );
  }

  group('CalculateRanking - simple ordering by total points', () {
    test('orders participants by total points descending', () {
      final scores = [
        makeScore(id: 'p1', totalPoints: 10),
        makeScore(id: 'p2', totalPoints: 25),
        makeScore(id: 'p3', totalPoints: 15),
      ];

      final ranking = calculateRanking(scores);

      expect(ranking[0].participantId, 'p2'); // 25 pts
      expect(ranking[1].participantId, 'p3'); // 15 pts
      expect(ranking[2].participantId, 'p1'); // 10 pts
    });

    test('single participant returns same list', () {
      final scores = [makeScore(id: 'p1', totalPoints: 42)];

      final ranking = calculateRanking(scores);

      expect(ranking.length, 1);
      expect(ranking[0].participantId, 'p1');
      expect(ranking[0].totalPoints, 42);
    });

    test('empty list returns empty list', () {
      final ranking = calculateRanking([]);

      expect(ranking, isEmpty);
    });

    test('already sorted list remains unchanged', () {
      final scores = [
        makeScore(id: 'p1', totalPoints: 30),
        makeScore(id: 'p2', totalPoints: 20),
        makeScore(id: 'p3', totalPoints: 10),
      ];

      final ranking = calculateRanking(scores);

      expect(ranking[0].participantId, 'p1');
      expect(ranking[1].participantId, 'p2');
      expect(ranking[2].participantId, 'p3');
    });
  });

  group('CalculateRanking - tiebreaker by exact final results', () {
    test('same total points, breaks tie by exact final results', () {
      final scores = [
        makeScore(id: 'p1', totalPoints: 20, exactFinalResults: 2),
        makeScore(id: 'p2', totalPoints: 20, exactFinalResults: 5),
        makeScore(id: 'p3', totalPoints: 20, exactFinalResults: 3),
      ];

      final ranking = calculateRanking(scores);

      expect(ranking[0].participantId, 'p2'); // 5 exact finals
      expect(ranking[1].participantId, 'p3'); // 3 exact finals
      expect(ranking[2].participantId, 'p1'); // 2 exact finals
    });

    test('tiebreaker only applies when total points are equal', () {
      final scores = [
        makeScore(id: 'p1', totalPoints: 15, exactFinalResults: 10),
        makeScore(id: 'p2', totalPoints: 20, exactFinalResults: 1),
      ];

      final ranking = calculateRanking(scores);

      // p2 has more total points, so it ranks first despite fewer exact finals
      expect(ranking[0].participantId, 'p2');
      expect(ranking[1].participantId, 'p1');
    });
  });

  group('CalculateRanking - tiebreaker by exact first half results', () {
    test(
        'same total points and exact finals, breaks tie by exact first half results',
        () {
      final scores = [
        makeScore(
          id: 'p1',
          totalPoints: 20,
          exactFinalResults: 3,
          exactFirstHalfResults: 1,
        ),
        makeScore(
          id: 'p2',
          totalPoints: 20,
          exactFinalResults: 3,
          exactFirstHalfResults: 4,
        ),
        makeScore(
          id: 'p3',
          totalPoints: 20,
          exactFinalResults: 3,
          exactFirstHalfResults: 2,
        ),
      ];

      final ranking = calculateRanking(scores);

      expect(ranking[0].participantId, 'p2'); // 4 exact first halves
      expect(ranking[1].participantId, 'p3'); // 2 exact first halves
      expect(ranking[2].participantId, 'p1'); // 1 exact first half
    });

    test('third tiebreaker only applies when first two criteria are equal',
        () {
      final scores = [
        makeScore(
          id: 'p1',
          totalPoints: 20,
          exactFinalResults: 5,
          exactFirstHalfResults: 10,
        ),
        makeScore(
          id: 'p2',
          totalPoints: 20,
          exactFinalResults: 6,
          exactFirstHalfResults: 0,
        ),
      ];

      final ranking = calculateRanking(scores);

      // p2 has more exact final results, so it ranks first
      expect(ranking[0].participantId, 'p2');
      expect(ranking[1].participantId, 'p1');
    });
  });

  group('CalculateRanking - all equal (stable sort)', () {
    test('participants with identical scores preserve relative order', () {
      final scores = [
        makeScore(
          id: 'p1',
          totalPoints: 20,
          exactFinalResults: 3,
          exactFirstHalfResults: 2,
        ),
        makeScore(
          id: 'p2',
          totalPoints: 20,
          exactFinalResults: 3,
          exactFirstHalfResults: 2,
        ),
        makeScore(
          id: 'p3',
          totalPoints: 20,
          exactFinalResults: 3,
          exactFirstHalfResults: 2,
        ),
      ];

      final ranking = calculateRanking(scores);

      // All equal → stable sort preserves original order
      expect(ranking[0].participantId, 'p1');
      expect(ranking[1].participantId, 'p2');
      expect(ranking[2].participantId, 'p3');
    });

    test('mixed: some tied, some not', () {
      final scores = [
        makeScore(
          id: 'p1',
          totalPoints: 20,
          exactFinalResults: 3,
          exactFirstHalfResults: 2,
        ),
        makeScore(
          id: 'p2',
          totalPoints: 25,
          exactFinalResults: 1,
          exactFirstHalfResults: 1,
        ),
        makeScore(
          id: 'p3',
          totalPoints: 20,
          exactFinalResults: 3,
          exactFirstHalfResults: 2,
        ),
        makeScore(
          id: 'p4',
          totalPoints: 20,
          exactFinalResults: 4,
          exactFirstHalfResults: 0,
        ),
      ];

      final ranking = calculateRanking(scores);

      expect(ranking[0].participantId, 'p2'); // 25 pts (highest)
      expect(ranking[1].participantId, 'p4'); // 20 pts, 4 exact finals
      // p1 and p3 are fully tied → stable sort preserves p1 before p3
      expect(ranking[2].participantId, 'p1'); // 20 pts, 3 finals, 2 first half
      expect(ranking[3].participantId, 'p3'); // 20 pts, 3 finals, 2 first half
    });
  });

  group('CalculateRanking - does not modify original list', () {
    test('original list remains unchanged after ranking', () {
      final scores = [
        makeScore(id: 'p1', totalPoints: 10),
        makeScore(id: 'p2', totalPoints: 30),
        makeScore(id: 'p3', totalPoints: 20),
      ];

      final originalFirst = scores[0].participantId;
      calculateRanking(scores);

      expect(scores[0].participantId, originalFirst);
    });
  });
}

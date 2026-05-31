import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/score.dart';

/// Abstract interface for the score repository.
///
/// Provides operations to persist and retrieve participant scores.
/// Scores are stored locally with AES-256 encryption via Hive
/// (Requirements 4.9, 6.6, 10.1, 10.2).
abstract class ScoreRepository {
  /// Saves or updates a participant's score for a polla.
  ///
  /// If a score already exists for the same participant and polla,
  /// it is replaced with the new score. Otherwise, a new entry is created.
  ///
  /// Returns the saved [ParticipantScore] on success, or a [Failure]
  /// if the storage operation fails.
  Future<Either<Failure, ParticipantScore>> saveScore(
    ParticipantScore score,
  );

  /// Retrieves all participant scores for a given polla.
  ///
  /// Returns a list of [ParticipantScore] ordered by storage insertion
  /// (not ranked). Use [CalculateRanking] to sort by ranking criteria.
  ///
  /// Returns an empty list if no scores exist for the polla.
  Future<Either<Failure, List<ParticipantScore>>> getScoresByPolla(
    String pollaId,
  );

  /// Retrieves the score for a specific participant in a polla.
  ///
  /// Returns `null` (wrapped in Right) if no score exists yet.
  Future<Either<Failure, ParticipantScore?>> getScore({
    required String participantId,
    required String pollaId,
  });
}

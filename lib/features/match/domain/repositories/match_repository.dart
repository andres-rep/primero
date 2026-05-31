import 'package:dartz/dartz.dart';

import 'package:app_polla/core/error/failures.dart';
import 'package:app_polla/features/match/domain/entities/match.dart';

/// Abstract interface for the match repository.
///
/// Defines operations for retrieving, enabling/disabling, and creating
/// matches within a competition phase.
///
/// Requirements: 2.1, 2.3, 2.4, 2.5, 2.6, 1.2
abstract class MatchRepository {
  /// Returns all matches belonging to a specific phase.
  ///
  /// Requirement 2.1: Show all matches for a selected phase.
  Future<Either<Failure, List<Match>>> getMatchesByPhase(String phaseId);

  /// Returns a single match by its unique identifier.
  Future<Either<Failure, Match>> getMatchById(String matchId);

  /// Enables a match, making it visible to participants.
  ///
  /// Requirement 2.3: Enabled matches become visible within 5 seconds.
  Future<Either<Failure, void>> enableMatch(String matchId);

  /// Disables a match, hiding it from participants while preserving
  /// existing predictions.
  ///
  /// Requirement 2.5: Disabling hides the match but preserves predictions.
  Future<Either<Failure, void>> disableMatch(String matchId);

  /// Creates a custom match independent of any official competition.
  ///
  /// Validates that team names are 1-50 characters and the scheduled
  /// date/time is in the future.
  ///
  /// Requirement 1.2: Custom match creation with validation.
  Future<Either<Failure, Match>> createCustomMatch({
    required String homeTeamName,
    required String awayTeamName,
    required DateTime scheduledAt,
  });
}

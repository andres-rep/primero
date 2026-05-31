import 'package:dartz/dartz.dart';

import 'package:app_polla/core/error/failures.dart';
import 'package:app_polla/features/bracket/domain/entities/bracket.dart';
import 'package:app_polla/features/competition/domain/entities/phase.dart';

/// Abstract interface for the bracket repository.
///
/// Defines operations for generating, approving, and modifying
/// brackets for knockout phases of a competition.
///
/// Requirements: 9.1, 9.2, 9.3, 9.5
abstract class BracketRepository {
  /// Generates a bracket for the given [phase] of a competition.
  ///
  /// Verifies that all matches in the previous phase have confirmed
  /// results before generating the bracket. Returns a [Bracket] with
  /// status [BracketStatus.generated] (pending approval).
  ///
  /// Returns a [Failure] if:
  /// - Not all matches in the previous phase have results.
  /// - Pairing rules are not configured for the competition.
  ///
  /// Requirement 9.1, 9.2, 9.5
  Future<Either<Failure, Bracket>> generateBracket(
    String competitionId,
    PhaseType phase,
  );

  /// Approves a generated bracket, changing its status to [BracketStatus.approved].
  ///
  /// Requirement 9.4
  Future<Either<Failure, void>> approveBracket(String bracketId);

  /// Modifies a specific match within a bracket by assigning new teams.
  ///
  /// Only allowed while the bracket status is [BracketStatus.generated]
  /// (pending approval).
  ///
  /// Requirement 9.4
  Future<Either<Failure, void>> modifyBracketMatch(
    String bracketId,
    String matchId,
    String homeTeamId,
    String awayTeamId,
  );

  /// Retrieves a bracket by its ID.
  Future<Either<Failure, Bracket>> getBracketById(String bracketId);

  /// Retrieves all brackets for a given competition.
  Future<Either<Failure, List<Bracket>>> getBracketsByCompetition(
    String competitionId,
  );
}

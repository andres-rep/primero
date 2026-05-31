import 'package:dartz/dartz.dart';

import 'package:app_polla/core/error/failures.dart';
import 'package:app_polla/features/live_score/domain/entities/manual_score_input.dart';
import 'package:app_polla/features/live_score/domain/entities/match_update.dart';
import 'package:app_polla/features/live_score/domain/entities/score_input_mode.dart';
import 'package:app_polla/features/match/domain/entities/match.dart';

/// Abstract interface for the live score repository.
///
/// Provides a unified API for watching match updates, managing polling,
/// and submitting manual scores. The implementation uses the Strategy pattern
/// to select between API (automatic) and manual datasources based on the
/// polla's configured [ScoreInputMode] (Requirements 6.2, 6.4, 6.5, 6.7, 6.9, 6.10).
abstract class LiveScoreRepository {
  /// Emits [MatchUpdate] events for the given match.
  ///
  /// The stream emits updates from either the API datasource (polling every 60s)
  /// or the manual datasource, depending on the polla's score input mode.
  Stream<MatchUpdate> watchMatch(String matchId);

  /// Retrieves the latest [MatchResult] for a given match.
  ///
  /// Returns a [Failure] if the result is not available or the fetch fails.
  Future<Either<Failure, MatchResult>> getMatchResult(String matchId);

  /// Starts polling for live score updates for the given match.
  ///
  /// In automatic mode, this initiates periodic API calls every 60 seconds.
  /// In manual mode, this is a no-op that returns successfully.
  /// The optional [pollaId] associates the match with a polla for datasource routing.
  Future<Either<Failure, void>> startPolling(String matchId, {String? pollaId});

  /// Stops polling for live score updates for the given match.
  ///
  /// Cancels any active polling timers for the specified match.
  Future<Either<Failure, void>> stopPolling(String matchId);

  /// Submits a manual score entry for a match.
  ///
  /// Only allowed when the polla's score input mode is [ScoreInputMode.manual]
  /// and the submitter is the polla administrator (Requirements 6.9, 6.10).
  Future<Either<Failure, void>> submitManualScore(ManualScoreInput input);

  /// Gets the current score input mode for a polla.
  Future<Either<Failure, ScoreInputMode>> getScoreInputMode(String pollaId);

  /// Sets the score input mode for a polla.
  ///
  /// Only the polla administrator can change this setting (Requirement 6.1).
  Future<Either<Failure, void>> setScoreInputMode(
    String pollaId,
    ScoreInputMode mode,
  );
}

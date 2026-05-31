import 'package:app_polla/features/live_score/domain/entities/match_update.dart';

/// Abstract interface for score data sources.
///
/// Both [ApiScoreDataSource] (automatic mode) and [ManualScoreDataSource]
/// (manual mode) implement this interface, enabling the Strategy pattern
/// in [LiveScoreRepositoryImpl] to swap data sources transparently.
abstract class ScoreDataSource {
  /// Fetches the current score/update for the given match.
  ///
  /// Returns a [MatchUpdate] with the latest known state of the match.
  /// Throws an exception if the fetch fails (network error, invalid data, etc.).
  Future<MatchUpdate> fetchScore(String matchId);
}

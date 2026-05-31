import 'package:hive/hive.dart';

import 'package:app_polla/features/live_score/data/datasources/score_datasource.dart';
import 'package:app_polla/features/live_score/data/models/manual_score_model.dart';
import 'package:app_polla/features/live_score/domain/entities/manual_score_input.dart';
import 'package:app_polla/features/live_score/domain/entities/match_update.dart';
import 'package:app_polla/features/match/domain/entities/match.dart';

/// Data source that reads and writes manual scores from a Hive box.
///
/// Used when the polla's score input mode is [ScoreInputMode.manual].
/// The administrator enters scores through the UI, which are persisted
/// in the `manual_scores` Hive box (typeId: 9).
///
/// Requirements: 6.4, 6.9, 6.10
class ManualScoreDataSource implements ScoreDataSource {
  ManualScoreDataSource({required Box<ManualScoreModel> scoreBox})
      : _scoreBox = scoreBox;

  final Box<ManualScoreModel> _scoreBox;

  /// Fetches the latest manually entered score for the given match.
  ///
  /// Returns a [MatchUpdate] based on the stored manual score.
  /// Throws a [StateError] if no manual score exists for the match.
  @override
  Future<MatchUpdate> fetchScore(String matchId) async {
    final model = _scoreBox.get(matchId);
    if (model == null) {
      throw StateError('No manual score found for match $matchId');
    }

    return MatchUpdate(
      matchId: matchId,
      status: model.isFinalResult ? MatchStatus.finished : MatchStatus.live,
      homeScore: model.homeFirstHalf + model.homeSecondHalf,
      awayScore: model.awayFirstHalf + model.awaySecondHalf,
      minute: null,
      updatedAt: model.submittedAt,
    );
  }

  /// Saves a new manual score entry.
  ///
  /// Persists the [ManualScoreInput] to the Hive box, keyed by matchId.
  /// Overwrites any existing score for the same match.
  Future<void> saveManualScore(ManualScoreInput input) async {
    final model = ManualScoreModel.fromEntity(input);
    await _scoreBox.put(input.matchId, model);
  }

  /// Updates an existing manual score entry.
  ///
  /// Functionally equivalent to [saveManualScore] since Hive's `put`
  /// overwrites existing entries. Provided for semantic clarity.
  Future<void> updateManualScore(ManualScoreInput input) async {
    await saveManualScore(input);
  }

  /// Checks if a manual score exists for the given match.
  bool hasScore(String matchId) => _scoreBox.containsKey(matchId);

  /// Deletes the manual score for the given match.
  Future<void> deleteScore(String matchId) async {
    await _scoreBox.delete(matchId);
  }
}

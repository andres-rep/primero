import 'package:hive/hive.dart';

import '../models/score_model.dart';

/// Abstract interface for the score local datasource.
///
/// Defines low-level storage operations for participant scores
/// using Hive encrypted boxes (Requirements 10.1, 10.2).
abstract class ScoreLocalDatasource {
  /// Saves or updates a score model in the local store.
  ///
  /// Uses a composite key of `participantId_pollaId` for uniqueness.
  Future<void> saveScore(ScoreModel score);

  /// Retrieves all scores for a given polla.
  Future<List<ScoreModel>> getScoresByPolla(String pollaId);

  /// Retrieves the score for a specific participant in a polla.
  ///
  /// Returns `null` if no score exists.
  Future<ScoreModel?> getScore({
    required String participantId,
    required String pollaId,
  });
}

/// Hive-based implementation of [ScoreLocalDatasource].
///
/// Stores [ScoreModel] instances in an encrypted Hive box (typeId: 3).
/// Uses composite key `participantId_pollaId` for efficient lookups.
class ScoreLocalDatasourceImpl implements ScoreLocalDatasource {
  final Box<ScoreModel> _scoreBox;

  ScoreLocalDatasourceImpl({required Box<ScoreModel> scoreBox})
      : _scoreBox = scoreBox;

  /// Generates a composite key for unique identification.
  String _compositeKey(String participantId, String pollaId) =>
      '${participantId}_$pollaId';

  @override
  Future<void> saveScore(ScoreModel score) async {
    final key = _compositeKey(score.participantId, score.pollaId);
    await _scoreBox.put(key, score);
  }

  @override
  Future<List<ScoreModel>> getScoresByPolla(String pollaId) async {
    return _scoreBox.values
        .where((score) => score.pollaId == pollaId)
        .toList();
  }

  @override
  Future<ScoreModel?> getScore({
    required String participantId,
    required String pollaId,
  }) async {
    final key = _compositeKey(participantId, pollaId);
    return _scoreBox.get(key);
  }
}

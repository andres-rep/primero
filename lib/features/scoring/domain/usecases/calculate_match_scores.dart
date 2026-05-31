import 'dart:async';

import 'package:dartz/dartz.dart';

import 'package:app_polla/core/error/failures.dart';
import 'package:app_polla/features/live_score/domain/repositories/live_score_repository.dart';
import 'package:app_polla/features/match/domain/entities/match.dart';
import 'package:app_polla/features/prediction/domain/entities/prediction.dart';
import 'package:app_polla/features/prediction/domain/repositories/prediction_repository.dart';
import 'package:app_polla/features/scoring/domain/entities/score.dart';
import 'package:app_polla/features/scoring/domain/repositories/score_repository.dart';
import 'package:app_polla/features/scoring/domain/usecases/scoring_engine.dart';

import '../../../live_score/domain/entities/match_update.dart';

/// Use case that integrates the scoring flow by listening to match updates
/// and calculating scores when a match finishes.
///
/// This use case:
/// 1. Listens to [MatchUpdate] events from [LiveScoreRepository]
/// 2. When a match finishes (status == finished), gets the [MatchResult]
/// 3. Gets all predictions for that match from [PredictionRepository]
/// 4. For each prediction, calls [ScoringEngine.calculateMatchScore]
/// 5. Aggregates results into [ParticipantScore] objects
/// 6. Persists scores via [ScoreRepository]
///
/// The [ScoringEngine] receives a [MatchResult] regardless of whether it
/// came from API or manual mode. The calculation is identical
/// (Requirements 6.6, 6.13, 4.9).
class CalculateMatchScores {
  final LiveScoreRepository _liveScoreRepository;
  final PredictionRepository _predictionRepository;
  final ScoreRepository _scoreRepository;
  final ScoringEngine _scoringEngine;

  CalculateMatchScores({
    required LiveScoreRepository liveScoreRepository,
    required PredictionRepository predictionRepository,
    required ScoreRepository scoreRepository,
    required ScoringEngine scoringEngine,
  })  : _liveScoreRepository = liveScoreRepository,
        _predictionRepository = predictionRepository,
        _scoreRepository = scoreRepository,
        _scoringEngine = scoringEngine;

  /// Listens to match updates for a given match within a polla.
  ///
  /// Returns a stream that emits a list of [ParticipantScore] each time
  /// a match finishes and scores are calculated. Non-finished updates
  /// are filtered out.
  ///
  /// The stream completes when the underlying match update stream completes.
  Stream<Either<Failure, List<ParticipantScore>>> execute({
    required String matchId,
    required String pollaId,
  }) {
    return _liveScoreRepository
        .watchMatch(matchId)
        .where((update) => update.status == MatchStatus.finished)
        .asyncMap(
          (update) => _processFinishedMatch(
            matchId: matchId,
            pollaId: pollaId,
          ),
        );
  }

  /// Processes a finished match: retrieves the result, calculates scores
  /// for all predictions, and persists the updated participant scores.
  ///
  /// Can also be called directly (without the stream) for manual triggering
  /// or re-processing (Requirement 6.8).
  Future<Either<Failure, List<ParticipantScore>>> call({
    required String matchId,
    required String pollaId,
  }) async {
    return _processFinishedMatch(matchId: matchId, pollaId: pollaId);
  }

  Future<Either<Failure, List<ParticipantScore>>> _processFinishedMatch({
    required String matchId,
    required String pollaId,
  }) async {
    // 1. Get the match result
    final resultEither = await _liveScoreRepository.getMatchResult(matchId);
    return resultEither.fold(
      (failure) => Left(failure),
      (matchResult) async {
        // 2. Get all predictions for this match in this polla
        final predictionsEither =
            await _predictionRepository.getPredictionsByMatch(
          matchId: matchId,
          pollaId: pollaId,
        );

        return predictionsEither.fold(
          (failure) => Left(failure),
          (predictions) async {
            // 3. Calculate scores for each prediction and aggregate
            final updatedScores = <ParticipantScore>[];

            for (final prediction in predictions) {
              final scoreResult = await _calculateAndPersistScore(
                prediction: prediction,
                matchResult: matchResult,
                matchId: matchId,
                pollaId: pollaId,
              );

              scoreResult.fold(
                // If individual score calculation fails, skip this participant
                // but continue with others (Requirement 6.8)
                (_) {},
                (score) => updatedScores.add(score),
              );
            }

            return Right(updatedScores);
          },
        );
      },
    );
  }

  /// Calculates the match score for a single prediction and updates
  /// the participant's accumulated score.
  Future<Either<Failure, ParticipantScore>> _calculateAndPersistScore({
    required Prediction prediction,
    required MatchResult matchResult,
    required String matchId,
    required String pollaId,
  }) async {
    try {
      // Calculate match score using the ScoringEngine
      final matchScore = _scoringEngine.calculateMatchScore(
        prediction.data,
        matchResult,
        matchId,
      );

      // Get existing participant score (or create new one)
      final existingScoreEither = await _scoreRepository.getScore(
        participantId: prediction.participantId,
        pollaId: pollaId,
      );

      return existingScoreEither.fold(
        (failure) => Left(failure),
        (existingScore) async {
          // Build updated participant score
          final updatedScore = _aggregateScore(
            existingScore: existingScore,
            newMatchScore: matchScore,
            participantId: prediction.participantId,
            pollaId: pollaId,
          );

          // Persist the updated score
          return _scoreRepository.saveScore(updatedScore);
        },
      );
    } catch (e) {
      return Left(StorageFailure(
        'Error al calcular puntaje para participante ${prediction.participantId}: $e',
      ));
    }
  }

  /// Aggregates a new [MatchScore] into an existing [ParticipantScore].
  ///
  /// If no existing score is found, creates a new [ParticipantScore].
  /// If the match was already scored (e.g., re-processing), replaces
  /// the old match score with the new one.
  ParticipantScore _aggregateScore({
    required ParticipantScore? existingScore,
    required MatchScore newMatchScore,
    required String participantId,
    required String pollaId,
  }) {
    if (existingScore == null) {
      // First score for this participant in this polla
      return ParticipantScore(
        participantId: participantId,
        pollaId: pollaId,
        totalPoints: newMatchScore.total,
        exactFinalResults: newMatchScore.finalResultPoints > 0 ? 1 : 0,
        exactFirstHalfResults: newMatchScore.firstHalfPoints > 0 ? 1 : 0,
        matchScores: [newMatchScore],
      );
    }

    // Remove any existing score for this match (re-processing case)
    final filteredScores = existingScore.matchScores
        .where((ms) => ms.matchId != newMatchScore.matchId)
        .toList();

    // Add the new match score
    final allMatchScores = [...filteredScores, newMatchScore];

    // Recalculate totals
    final totalPoints =
        allMatchScores.fold<int>(0, (sum, ms) => sum + ms.total);
    final exactFinalResults = allMatchScores
        .where((ms) => ms.finalResultPoints > 0)
        .length;
    final exactFirstHalfResults = allMatchScores
        .where((ms) => ms.firstHalfPoints > 0)
        .length;

    return ParticipantScore(
      participantId: participantId,
      pollaId: pollaId,
      totalPoints: totalPoints,
      exactFinalResults: exactFinalResults,
      exactFirstHalfResults: exactFirstHalfResults,
      matchScores: allMatchScores,
    );
  }
}

import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:hive/hive.dart';

import 'package:app_polla/core/error/failures.dart';
import 'package:app_polla/features/competition/data/models/polla_model.dart';
import 'package:app_polla/features/live_score/data/datasources/api_score_datasource.dart';
import 'package:app_polla/features/live_score/data/datasources/manual_score_datasource.dart';
import 'package:app_polla/features/live_score/data/datasources/score_datasource.dart';
import 'package:app_polla/features/live_score/domain/entities/manual_score_input.dart';
import 'package:app_polla/features/live_score/domain/entities/match_update.dart';
import 'package:app_polla/features/live_score/domain/entities/score_input_mode.dart';
import 'package:app_polla/features/live_score/domain/repositories/live_score_repository.dart';
import 'package:app_polla/features/match/domain/entities/match.dart';

/// Implementation of [LiveScoreRepository] using the Strategy pattern.
///
/// Selects between [ApiScoreDataSource] and [ManualScoreDataSource] based on
/// the polla's configured [ScoreInputMode]. Uses a [StreamController] to emit
/// [MatchUpdate] events to subscribers.
///
/// Requirements: 6.2, 6.4, 6.5, 6.7, 6.9, 6.10
class LiveScoreRepositoryImpl implements LiveScoreRepository {
  LiveScoreRepositoryImpl({
    required ApiScoreDataSource apiDataSource,
    required ManualScoreDataSource manualDataSource,
    required Box<PollaModel> configBox,
  })  : _apiDataSource = apiDataSource,
        _manualDataSource = manualDataSource,
        _configBox = configBox;

  final ApiScoreDataSource _apiDataSource;
  final ManualScoreDataSource _manualDataSource;
  final Box<PollaModel> _configBox;

  /// Active polling timers keyed by matchId.
  final Map<String, Timer> _pollingTimers = {};

  /// Stream controllers keyed by matchId for emitting match updates.
  final Map<String, StreamController<MatchUpdate>> _controllers = {};

  /// Last known valid update per match (for fallback on invalid data).
  final Map<String, MatchUpdate> _lastValidUpdates = {};

  /// Polla ID associated with each match (set when polling starts).
  final Map<String, String> _matchPollaMap = {};

  @override
  Stream<MatchUpdate> watchMatch(String matchId) {
    _controllers[matchId] ??= StreamController<MatchUpdate>.broadcast();
    return _controllers[matchId]!.stream;
  }

  @override
  Future<Either<Failure, MatchResult>> getMatchResult(String matchId) async {
    try {
      final pollaId = _matchPollaMap[matchId];
      if (pollaId == null) {
        return const Left(
          StorageFailure('No polla associated with this match'),
        );
      }

      final dataSource = _getDataSource(pollaId);
      final update = await dataSource.fetchScore(matchId);

      if (update.homeScore == null || update.awayScore == null) {
        return const Left(
          NetworkFailure('Match result not yet available'),
        );
      }

      // Build a basic MatchResult from the update data.
      // Full detailed results come from the manual datasource or detailed API call.
      final result = MatchResult(
        homeFirstHalf: update.homeScore! ~/ 2,
        awayFirstHalf: update.awayScore! ~/ 2,
        homeSecondHalf: update.homeScore! - (update.homeScore! ~/ 2),
        awaySecondHalf: update.awayScore! - (update.awayScore! ~/ 2),
        homeFullTime: update.homeScore!,
        awayFullTime: update.awayScore!,
        yellowCards: 0,
        redCards: 0,
      );

      return Right(result);
    } catch (e) {
      return Left(NetworkFailure('Failed to get match result: $e'));
    }
  }

  @override
  Future<Either<Failure, void>> startPolling(
    String matchId, {
    String? pollaId,
  }) async {
    try {
      if (pollaId != null) {
        _matchPollaMap[matchId] = pollaId;
      }

      final effectivePollaId = _matchPollaMap[matchId];
      if (effectivePollaId == null) {
        return const Left(
          StorageFailure('No polla associated with this match'),
        );
      }

      final mode = _getScoreInputModeForPolla(effectivePollaId);

      // In manual mode, polling is a no-op — scores are pushed via submitManualScore.
      if (mode == ScoreInputMode.manual) {
        return const Right(null);
      }

      // Cancel existing timer if any.
      _pollingTimers[matchId]?.cancel();

      // Ensure stream controller exists.
      _controllers[matchId] ??= StreamController<MatchUpdate>.broadcast();

      // Perform initial fetch.
      await _fetchAndEmit(matchId, effectivePollaId);

      // Start periodic polling every 60 seconds.
      _pollingTimers[matchId] = Timer.periodic(
        ApiScoreDataSource.pollingInterval,
        (_) => _fetchAndEmit(matchId, effectivePollaId),
      );

      return const Right(null);
    } catch (e) {
      return Left(NetworkFailure('Failed to start polling: $e'));
    }
  }

  @override
  Future<Either<Failure, void>> stopPolling(String matchId) async {
    try {
      _pollingTimers[matchId]?.cancel();
      _pollingTimers.remove(matchId);
      return const Right(null);
    } catch (e) {
      return Left(NetworkFailure('Failed to stop polling: $e'));
    }
  }

  @override
  Future<Either<Failure, void>> submitManualScore(
    ManualScoreInput input,
  ) async {
    try {
      // Find the polla for this match to verify mode.
      final pollaId = _matchPollaMap[input.matchId];
      if (pollaId != null) {
        final mode = _getScoreInputModeForPolla(pollaId);
        if (mode != ScoreInputMode.manual) {
          return const Left(
            ManualScoreFailure(
              'Cannot submit manual score: polla is in automatic mode',
              type: ManualScoreFailureType.wrongMode,
            ),
          );
        }
      }

      // Persist the manual score.
      await _manualDataSource.saveManualScore(input);

      // Emit update via stream.
      final update = MatchUpdate(
        matchId: input.matchId,
        status: input.isFinalResult ? MatchStatus.finished : MatchStatus.live,
        homeScore: input.homeFirstHalf + input.homeSecondHalf,
        awayScore: input.awayFirstHalf + input.awaySecondHalf,
        minute: null,
        updatedAt: input.submittedAt,
      );

      _controllers[input.matchId] ??=
          StreamController<MatchUpdate>.broadcast();
      _controllers[input.matchId]!.add(update);
      _lastValidUpdates[input.matchId] = update;

      return const Right(null);
    } catch (e) {
      return Left(ManualScoreFailure(
        'Failed to submit manual score: $e',
        type: ManualScoreFailureType.invalidValues,
      ));
    }
  }

  @override
  Future<Either<Failure, ScoreInputMode>> getScoreInputMode(
    String pollaId,
  ) async {
    try {
      final mode = _getScoreInputModeForPolla(pollaId);
      return Right(mode);
    } catch (e) {
      return Left(StorageFailure('Failed to get score input mode: $e'));
    }
  }

  @override
  Future<Either<Failure, void>> setScoreInputMode(
    String pollaId,
    ScoreInputMode mode,
  ) async {
    try {
      final pollaModel = _configBox.get(pollaId);
      if (pollaModel == null) {
        return const Left(StorageFailure('Polla not found'));
      }

      pollaModel.scoreInputMode =
          mode == ScoreInputMode.automatic ? 'automatic' : 'manual';
      await pollaModel.save();

      return const Right(null);
    } catch (e) {
      return Left(StorageFailure('Failed to set score input mode: $e'));
    }
  }

  /// Returns the appropriate [ScoreDataSource] based on the polla's config.
  ///
  /// Uses the Strategy pattern: if the polla is configured for automatic mode,
  /// returns the API datasource; otherwise returns the manual datasource.
  ScoreDataSource _getDataSource(String pollaId) {
    final mode = _getScoreInputModeForPolla(pollaId);
    return mode == ScoreInputMode.automatic
        ? _apiDataSource
        : _manualDataSource;
  }

  /// Reads the score input mode from the config box for the given polla.
  ScoreInputMode _getScoreInputModeForPolla(String pollaId) {
    final pollaModel = _configBox.get(pollaId);
    if (pollaModel == null) {
      // Default to manual if polla config not found.
      return ScoreInputMode.manual;
    }
    return pollaModel.scoreInputMode == 'automatic'
        ? ScoreInputMode.automatic
        : ScoreInputMode.manual;
  }

  /// Fetches score from the appropriate datasource and emits via stream.
  ///
  /// On failure, preserves the last valid update (Requirement 6.7).
  Future<void> _fetchAndEmit(String matchId, String pollaId) async {
    try {
      final dataSource = _getDataSource(pollaId);
      final update = await dataSource.fetchScore(matchId);

      _lastValidUpdates[matchId] = update;
      _controllers[matchId]?.add(update);
    } catch (_) {
      // On failure, do not emit — preserve last valid state (Requirement 6.7).
      // The UI will show the last known score with a "no connection" indicator.
    }
  }

  /// Associates a match with a polla for routing to the correct datasource.
  void registerMatchPolla(String matchId, String pollaId) {
    _matchPollaMap[matchId] = pollaId;
  }

  /// Disposes all resources: cancels timers and closes stream controllers.
  void dispose() {
    for (final timer in _pollingTimers.values) {
      timer.cancel();
    }
    _pollingTimers.clear();

    for (final controller in _controllers.values) {
      controller.close();
    }
    _controllers.clear();
  }
}

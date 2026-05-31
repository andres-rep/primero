import 'package:dartz/dartz.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/prediction.dart';
import '../../domain/repositories/prediction_repository.dart';
import '../datasources/prediction_local_datasource.dart';
import '../models/prediction_model.dart';

/// Implementation of [PredictionRepository] using local encrypted storage.
///
/// Delegates persistence operations to [PredictionLocalDataSource] and
/// handles error mapping from exceptions to failures.
///
/// Requirement 4.1: Stores predictions with all scoring categories.
/// Requirement 10.1: Data encrypted with AES-256 via Hive encrypted box.
/// Requirement 10.2: Data stored exclusively on the participant's device.
class PredictionRepositoryImpl implements PredictionRepository {
  final PredictionLocalDataSource localDataSource;

  const PredictionRepositoryImpl({
    required this.localDataSource,
  });

  @override
  Future<Either<Failure, Prediction>> savePrediction(
    Prediction prediction,
  ) async {
    try {
      final model = PredictionModel.fromEntity(prediction);
      await localDataSource.savePrediction(model);
      return Right(prediction);
    } on StorageException catch (e) {
      return Left(StorageFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, List<Prediction>>> getPredictions({
    required String participantId,
    required String pollaId,
  }) async {
    try {
      final models = await localDataSource.getPredictions(
        participantId: participantId,
        pollaId: pollaId,
      );
      final predictions = models.map((m) => m.toEntity()).toList();
      return Right(predictions);
    } on StorageException catch (e) {
      return Left(StorageFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, List<Prediction>>> getPredictionsByMatch({
    required String matchId,
    required String pollaId,
  }) async {
    try {
      final models = await localDataSource.getPredictionsByMatch(
        matchId: matchId,
        pollaId: pollaId,
      );
      final predictions = models.map((m) => m.toEntity()).toList();
      return Right(predictions);
    } on StorageException catch (e) {
      return Left(StorageFailure(e.message));
    }
  }
}

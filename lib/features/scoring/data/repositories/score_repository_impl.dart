import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/score.dart';
import '../../domain/repositories/score_repository.dart';
import '../datasources/score_local_datasource.dart';
import '../models/score_model.dart';

/// Implementation of [ScoreRepository] using local Hive storage.
///
/// Delegates persistence operations to [ScoreLocalDatasource] and
/// handles entity/model conversion. All storage errors are caught
/// and returned as [StorageFailure] (Requirements 4.9, 6.6, 10.1).
class ScoreRepositoryImpl implements ScoreRepository {
  final ScoreLocalDatasource _localDatasource;

  ScoreRepositoryImpl({required ScoreLocalDatasource localDatasource})
      : _localDatasource = localDatasource;

  @override
  Future<Either<Failure, ParticipantScore>> saveScore(
    ParticipantScore score,
  ) async {
    try {
      final model = ScoreModel.fromEntity(score);
      await _localDatasource.saveScore(model);
      return Right(score);
    } catch (e) {
      return const Left(
        StorageFailure('Error al guardar el puntaje del participante'),
      );
    }
  }

  @override
  Future<Either<Failure, List<ParticipantScore>>> getScoresByPolla(
    String pollaId,
  ) async {
    try {
      final models = await _localDatasource.getScoresByPolla(pollaId);
      final scores = models.map((m) => m.toEntity()).toList();
      return Right(scores);
    } catch (e) {
      return const Left(
        StorageFailure('Error al obtener los puntajes de la polla'),
      );
    }
  }

  @override
  Future<Either<Failure, ParticipantScore?>> getScore({
    required String participantId,
    required String pollaId,
  }) async {
    try {
      final model = await _localDatasource.getScore(
        participantId: participantId,
        pollaId: pollaId,
      );
      return Right(model?.toEntity());
    } catch (e) {
      return const Left(
        StorageFailure('Error al obtener el puntaje del participante'),
      );
    }
  }
}

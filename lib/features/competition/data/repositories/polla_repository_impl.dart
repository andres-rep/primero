import 'package:dartz/dartz.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../live_score/domain/entities/score_input_mode.dart';
import '../../domain/entities/participant.dart';
import '../../domain/entities/polla.dart';
import '../../domain/repositories/polla_repository.dart';
import '../datasources/polla_local_datasource.dart';
import '../models/participant_model.dart';
import '../models/polla_model.dart';

/// Implementation of [PollaRepository] using local encrypted storage.
///
/// Delegates persistence operations to [PollaLocalDataSource] and
/// handles error mapping from exceptions to failures.
class PollaRepositoryImpl implements PollaRepository {
  final PollaLocalDataSource localDataSource;
  final Uuid uuid;

  const PollaRepositoryImpl({
    required this.localDataSource,
    required this.uuid,
  });

  @override
  Future<Either<Failure, Polla>> createPolla({
    required String name,
    required String competitionId,
    required String adminId,
    required int maxParticipants,
    required String scoreInputMode,
  }) async {
    try {
      final pollaModel = PollaModel(
        id: uuid.v4(),
        name: name,
        competitionId: competitionId,
        adminId: adminId,
        maxParticipants: maxParticipants,
        createdAt: DateTime.now(),
        scoreInputMode: scoreInputMode,
      );

      final savedModel = await localDataSource.savePolla(pollaModel);
      return Right(savedModel.toEntity());
    } on StorageException catch (e) {
      return Left(StorageFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, Polla>> getPolla(String pollaId) async {
    try {
      final pollaModel = await localDataSource.getPolla(pollaId);
      final participantModels =
          await localDataSource.getParticipants(pollaId);

      final participants =
          participantModels.map((m) => m.toEntity()).toList();

      // Reconstruct polla with participants
      final polla = Polla(
        id: pollaModel.id,
        name: pollaModel.name,
        competitionId: pollaModel.competitionId,
        adminId: pollaModel.adminId,
        maxParticipants: pollaModel.maxParticipants,
        scoreInputMode: pollaModel.scoreInputMode == 'automatic'
            ? ScoreInputMode.automatic
            : ScoreInputMode.manual,
        createdAt: pollaModel.createdAt,
        participants: participants,
      );

      return Right(polla);
    } on StorageException catch (e) {
      return Left(StorageFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, Participant>> registerParticipant({
    required String pollaId,
    required String participantName,
  }) async {
    try {
      final participantModel = ParticipantModel(
        id: uuid.v4(),
        pollaId: pollaId,
        name: participantName,
        joinedAt: DateTime.now(),
      );

      final savedModel =
          await localDataSource.saveParticipant(participantModel);
      return Right(savedModel.toEntity());
    } on CapacityException catch (e) {
      return Left(CapacityFailure(e.message));
    } on StorageException catch (e) {
      return Left(StorageFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, List<Participant>>> getParticipants(
    String pollaId,
  ) async {
    try {
      final participantModels =
          await localDataSource.getParticipants(pollaId);
      final participants =
          participantModels.map((m) => m.toEntity()).toList();
      return Right(participants);
    } on StorageException catch (e) {
      return Left(StorageFailure(e.message));
    }
  }
}

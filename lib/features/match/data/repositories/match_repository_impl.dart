import 'package:dartz/dartz.dart';
import 'package:uuid/uuid.dart';

import 'package:app_polla/core/error/exceptions.dart';
import 'package:app_polla/core/error/failures.dart';
import 'package:app_polla/features/competition/domain/entities/team.dart';
import 'package:app_polla/features/match/data/datasources/match_local_datasource.dart';
import 'package:app_polla/features/match/data/models/match_model.dart';
import 'package:app_polla/features/match/domain/entities/match.dart';
import 'package:app_polla/features/match/domain/repositories/match_repository.dart';

/// Implementation of [MatchRepository] backed by local encrypted storage.
///
/// Delegates data operations to [MatchLocalDataSource] and converts
/// exceptions into typed [Failure] objects for the domain layer.
class MatchRepositoryImpl implements MatchRepository {
  final MatchLocalDataSource localDataSource;
  final Uuid uuid;

  const MatchRepositoryImpl({
    required this.localDataSource,
    required this.uuid,
  });

  @override
  Future<Either<Failure, List<Match>>> getMatchesByPhase(
    String phaseId,
  ) async {
    try {
      final models = await localDataSource.getMatchesByPhase(phaseId);
      final matches = models.map((model) => model.toEntity()).toList();
      return Right(matches);
    } on StorageException catch (e) {
      return Left(StorageFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, Match>> getMatchById(String matchId) async {
    try {
      final model = await localDataSource.getMatchById(matchId);
      return Right(model.toEntity());
    } on StorageException catch (e) {
      return Left(StorageFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, void>> enableMatch(String matchId) async {
    try {
      await localDataSource.updateMatchEnabled(matchId, isEnabled: true);
      return const Right(null);
    } on StorageException catch (e) {
      return Left(StorageFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, void>> disableMatch(String matchId) async {
    try {
      await localDataSource.updateMatchEnabled(matchId, isEnabled: false);
      return const Right(null);
    } on StorageException catch (e) {
      return Left(StorageFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, Match>> createCustomMatch({
    required String homeTeamName,
    required String awayTeamName,
    required DateTime scheduledAt,
  }) async {
    try {
      final matchId = uuid.v4();
      final homeTeamId = uuid.v4();
      final awayTeamId = uuid.v4();

      final model = MatchModel(
        id: matchId,
        competitionId: 'custom',
        phaseId: 'custom',
        homeTeamId: homeTeamId,
        homeTeamName: homeTeamName,
        awayTeamId: awayTeamId,
        awayTeamName: awayTeamName,
        scheduledAt: scheduledAt,
        status: MatchStatus.scheduled.name,
        isEnabled: true,
      );

      await localDataSource.saveMatch(model);

      final match = Match(
        id: matchId,
        competitionId: 'custom',
        phaseId: 'custom',
        homeTeam: Team(id: homeTeamId, name: homeTeamName),
        awayTeam: Team(id: awayTeamId, name: awayTeamName),
        scheduledAt: scheduledAt,
        status: MatchStatus.scheduled,
        isEnabled: true,
      );

      return Right(match);
    } on StorageException catch (e) {
      return Left(StorageFailure(e.message));
    }
  }
}

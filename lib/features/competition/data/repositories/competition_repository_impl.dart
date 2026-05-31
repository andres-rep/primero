import 'package:dartz/dartz.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/competition.dart';
import '../../domain/repositories/competition_repository.dart';
import '../datasources/competition_local_datasource.dart';

/// Implementation of [CompetitionRepository] using local encrypted storage.
///
/// Delegates persistence operations to [CompetitionLocalDataSource] and
/// handles error mapping from exceptions to failures.
///
/// Requirement 1.1: Provides available competitions from local catalog.
/// Requirement 1.3: Returns competition details with phases.
/// Requirement 1.4: syncCompetitionCatalog is a placeholder — actual API
///   sync will be implemented in the live_score module.
class CompetitionRepositoryImpl implements CompetitionRepository {
  final CompetitionLocalDataSource localDataSource;

  const CompetitionRepositoryImpl({
    required this.localDataSource,
  });

  @override
  Future<Either<Failure, List<Competition>>> getAvailableCompetitions() async {
    try {
      final competitionModels = await localDataSource.getAllCompetitions();

      final competitions = <Competition>[];
      for (final model in competitionModels) {
        final phaseModels =
            await localDataSource.getPhases(model.id);
        final phases = phaseModels.map((p) => p.toEntity()).toList();
        competitions.add(model.toEntity(phases: phases));
      }

      return Right(competitions);
    } on StorageException catch (e) {
      return Left(StorageFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, Competition>> getCompetitionDetails(
    String id,
  ) async {
    try {
      final competitionModel = await localDataSource.getCompetition(id);
      final phaseModels = await localDataSource.getPhases(id);
      final phases = phaseModels.map((p) => p.toEntity()).toList();

      return Right(competitionModel.toEntity(phases: phases));
    } on StorageException catch (e) {
      return Left(StorageFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, void>> syncCompetitionCatalog() async {
    // Placeholder: actual API sync will be implemented in the live_score module.
    // For now, returns success immediately.
    return const Right(null);
  }
}

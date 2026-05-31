import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import 'package:app_polla/core/error/failures.dart';
import 'package:app_polla/core/usecases/usecase.dart';
import 'package:app_polla/features/match/domain/entities/match.dart';
import 'package:app_polla/features/match/domain/repositories/match_repository.dart';

/// Retrieves all matches belonging to a specific phase.
///
/// Requirement 2.1: Show all matches for a selected phase with
/// teams, date/time, and enabled status.
class GetMatchesByPhase implements UseCase<List<Match>, GetMatchesByPhaseParams> {
  final MatchRepository repository;

  const GetMatchesByPhase(this.repository);

  @override
  Future<Either<Failure, List<Match>>> call(GetMatchesByPhaseParams params) {
    return repository.getMatchesByPhase(params.phaseId);
  }
}

class GetMatchesByPhaseParams extends Equatable {
  final String phaseId;

  const GetMatchesByPhaseParams({required this.phaseId});

  @override
  List<Object?> get props => [phaseId];
}

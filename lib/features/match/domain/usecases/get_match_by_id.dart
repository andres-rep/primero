import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import 'package:app_polla/core/error/failures.dart';
import 'package:app_polla/core/usecases/usecase.dart';
import 'package:app_polla/features/match/domain/entities/match.dart';
import 'package:app_polla/features/match/domain/repositories/match_repository.dart';

/// Retrieves a single match by its unique identifier.
class GetMatchById implements UseCase<Match, GetMatchByIdParams> {
  final MatchRepository repository;

  const GetMatchById(this.repository);

  @override
  Future<Either<Failure, Match>> call(GetMatchByIdParams params) {
    return repository.getMatchById(params.matchId);
  }
}

class GetMatchByIdParams extends Equatable {
  final String matchId;

  const GetMatchByIdParams({required this.matchId});

  @override
  List<Object?> get props => [matchId];
}

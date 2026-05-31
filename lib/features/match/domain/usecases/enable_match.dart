import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import 'package:app_polla/core/error/failures.dart';
import 'package:app_polla/core/usecases/usecase.dart';
import 'package:app_polla/features/match/domain/repositories/match_repository.dart';

/// Enables a match, making it visible to all participants.
///
/// Requirement 2.3: Enabled matches become visible within 5 seconds.
class EnableMatch implements UseCase<void, EnableMatchParams> {
  final MatchRepository repository;

  const EnableMatch(this.repository);

  @override
  Future<Either<Failure, void>> call(EnableMatchParams params) {
    return repository.enableMatch(params.matchId);
  }
}

class EnableMatchParams extends Equatable {
  final String matchId;

  const EnableMatchParams({required this.matchId});

  @override
  List<Object?> get props => [matchId];
}

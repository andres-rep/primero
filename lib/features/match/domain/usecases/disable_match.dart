import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import 'package:app_polla/core/error/failures.dart';
import 'package:app_polla/core/usecases/usecase.dart';
import 'package:app_polla/features/match/domain/repositories/match_repository.dart';

/// Disables a match, hiding it from participants while preserving
/// any existing predictions.
///
/// Requirement 2.5: Disabling hides the match but preserves predictions.
class DisableMatch implements UseCase<void, DisableMatchParams> {
  final MatchRepository repository;

  const DisableMatch(this.repository);

  @override
  Future<Either<Failure, void>> call(DisableMatchParams params) {
    return repository.disableMatch(params.matchId);
  }
}

class DisableMatchParams extends Equatable {
  final String matchId;

  const DisableMatchParams({required this.matchId});

  @override
  List<Object?> get props => [matchId];
}

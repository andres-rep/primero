import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import 'package:app_polla/core/error/failures.dart';
import 'package:app_polla/core/usecases/usecase.dart';
import 'package:app_polla/features/bracket/domain/entities/bracket.dart';
import 'package:app_polla/features/bracket/domain/repositories/bracket_repository.dart';
import 'package:app_polla/features/competition/domain/entities/phase.dart';

/// Parameters for the [GenerateBracket] use case.
class GenerateBracketParams extends Equatable {
  final String competitionId;
  final PhaseType targetPhase;

  const GenerateBracketParams({
    required this.competitionId,
    required this.targetPhase,
  });

  @override
  List<Object?> get props => [competitionId, targetPhase];
}

/// Use case that generates a bracket for a knockout phase.
///
/// Takes a [competitionId] and a target [PhaseType], verifies that all
/// matches in the previous phase have confirmed results, and generates
/// bracket matches based on winners. Returns a bracket with status
/// [BracketStatus.generated] (pending admin approval).
///
/// Requirements: 9.1, 9.2, 9.3, 9.5
class GenerateBracket implements UseCase<Bracket, GenerateBracketParams> {
  final BracketRepository repository;

  const GenerateBracket({required this.repository});

  @override
  Future<Either<Failure, Bracket>> call(GenerateBracketParams params) {
    return repository.generateBracket(
      params.competitionId,
      params.targetPhase,
    );
  }
}

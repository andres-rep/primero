import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/polla.dart';
import '../repositories/polla_repository.dart';

/// Parameters required to create a new polla.
class CreatePollaParams extends Equatable {
  final String name;
  final String competitionId;
  final String adminId;
  final int maxParticipants;
  final String scoreInputMode;

  const CreatePollaParams({
    required this.name,
    required this.competitionId,
    required this.adminId,
    required this.maxParticipants,
    this.scoreInputMode = 'manual',
  });

  @override
  List<Object?> get props => [
        name,
        competitionId,
        adminId,
        maxParticipants,
        scoreInputMode,
      ];
}

/// Use case for creating a new polla.
///
/// Validates that [maxParticipants] is an integer in the range [2, 100]
/// before delegating to the repository.
///
/// Returns a [ValidationFailure] if maxParticipants is out of range.
/// The [scoreInputMode] defaults to 'manual' if not specified.
class CreatePolla implements UseCase<Polla, CreatePollaParams> {
  final PollaRepository repository;

  const CreatePolla(this.repository);

  @override
  Future<Either<Failure, Polla>> call(CreatePollaParams params) async {
    // Validate maxParticipants is in range [2, 100]
    if (params.maxParticipants < 2 || params.maxParticipants > 100) {
      return const Left(
        ValidationFailure(
          'El número máximo de participantes debe ser un entero entre 2 y 100',
        ),
      );
    }

    // Validate scoreInputMode is a valid value
    if (params.scoreInputMode != 'manual' &&
        params.scoreInputMode != 'automatic') {
      return const Left(
        ValidationFailure(
          'El modo de ingreso de marcadores debe ser "manual" o "automatic"',
        ),
      );
    }

    return repository.createPolla(
      name: params.name,
      competitionId: params.competitionId,
      adminId: params.adminId,
      maxParticipants: params.maxParticipants,
      scoreInputMode: params.scoreInputMode,
    );
  }
}

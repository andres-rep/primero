import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import 'package:app_polla/core/error/failures.dart';
import 'package:app_polla/core/usecases/usecase.dart';
import 'package:app_polla/features/match/domain/entities/match.dart';
import 'package:app_polla/features/match/domain/repositories/match_repository.dart';

/// Creates a custom match independent of any official competition.
///
/// Validates that team names are 1-50 characters and the scheduled
/// date/time is in the future before delegating to the repository.
///
/// Requirement 1.2: Custom match creation with validation.
/// Requirement 1.5: Reject creation with empty or invalid fields.
class CreateCustomMatch implements UseCase<Match, CreateCustomMatchParams> {
  final MatchRepository repository;

  const CreateCustomMatch(this.repository);

  @override
  Future<Either<Failure, Match>> call(CreateCustomMatchParams params) {
    final validationResult = params.validate();
    if (validationResult != null) {
      return Future.value(Left(validationResult));
    }

    return repository.createCustomMatch(
      homeTeamName: params.homeTeamName,
      awayTeamName: params.awayTeamName,
      scheduledAt: params.scheduledAt,
    );
  }
}

/// Parameters for creating a custom match.
///
/// Includes validation logic:
/// - homeTeamName: 1-50 characters
/// - awayTeamName: 1-50 characters
/// - scheduledAt: must be in the future
class CreateCustomMatchParams extends Equatable {
  final String homeTeamName;
  final String awayTeamName;
  final DateTime scheduledAt;

  const CreateCustomMatchParams({
    required this.homeTeamName,
    required this.awayTeamName,
    required this.scheduledAt,
  });

  /// Validates the parameters and returns a [ValidationFailure] if invalid,
  /// or `null` if all validations pass.
  ValidationFailure? validate() {
    final errors = <String, String>{};

    if (homeTeamName.isEmpty) {
      errors['homeTeamName'] = 'El nombre del equipo local es obligatorio';
    } else if (homeTeamName.length > 50) {
      errors['homeTeamName'] =
          'El nombre del equipo local no debe exceder 50 caracteres';
    }

    if (awayTeamName.isEmpty) {
      errors['awayTeamName'] = 'El nombre del equipo visitante es obligatorio';
    } else if (awayTeamName.length > 50) {
      errors['awayTeamName'] =
          'El nombre del equipo visitante no debe exceder 50 caracteres';
    }

    if (!scheduledAt.isAfter(DateTime.now())) {
      errors['scheduledAt'] =
          'La fecha y hora debe ser posterior al momento actual';
    }

    if (errors.isNotEmpty) {
      return ValidationFailure(
        'Datos de partido personalizado inválidos',
        fieldErrors: errors,
      );
    }

    return null;
  }

  @override
  List<Object?> get props => [homeTeamName, awayTeamName, scheduledAt];
}

import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/competition.dart';
import '../repositories/competition_repository.dart';

/// Caso de uso para obtener los detalles de una competición específica.
///
/// Retorna la competición con sus fases y estructura completa,
/// permitiendo al usuario navegar por las etapas del torneo.
///
/// Requirement 1.3: Mostrar fases disponibles de una competición.
class GetCompetitionDetails implements UseCase<Competition, String> {
  final CompetitionRepository repository;

  const GetCompetitionDetails(this.repository);

  /// [params] - El identificador único de la competición (competitionId).
  @override
  Future<Either<Failure, Competition>> call(String params) {
    return repository.getCompetitionDetails(params);
  }
}

import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/competition.dart';
import '../repositories/competition_repository.dart';

/// Caso de uso para obtener las competiciones disponibles.
///
/// Retorna la lista de competiciones oficiales y personalizadas
/// que el administrador puede seleccionar al crear una polla.
///
/// Requirement 1.1: Selección de competiciones oficiales.
class GetAvailableCompetitions
    implements UseCase<List<Competition>, NoParams> {
  final CompetitionRepository repository;

  const GetAvailableCompetitions(this.repository);

  @override
  Future<Either<Failure, List<Competition>>> call(NoParams params) {
    return repository.getAvailableCompetitions();
  }
}

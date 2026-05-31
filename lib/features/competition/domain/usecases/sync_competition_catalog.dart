import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/competition_repository.dart';

/// Caso de uso para sincronizar el catálogo de competiciones.
///
/// Actualiza el catálogo local de equipos y calendarios con las
/// fuentes oficiales. Debe ejecutarse al menos cada 24 horas.
///
/// Requirement 1.4: Mantener catálogo sincronizado.
class SyncCompetitionCatalog implements UseCase<void, NoParams> {
  final CompetitionRepository repository;

  const SyncCompetitionCatalog(this.repository);

  @override
  Future<Either<Failure, void>> call(NoParams params) {
    return repository.syncCompetitionCatalog();
  }
}

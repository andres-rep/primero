import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/competition.dart';

/// Interfaz abstracta del repositorio de competiciones.
///
/// Define las operaciones disponibles para obtener y sincronizar
/// el catálogo de competiciones deportivas soportadas por la aplicación.
///
/// Requirement 1.1: Selección de competiciones oficiales.
/// Requirement 1.3: Mostrar fases disponibles de una competición.
/// Requirement 1.4: Mantener catálogo sincronizado cada 24 horas.
abstract class CompetitionRepository {
  /// Obtiene la lista de competiciones disponibles para crear pollas.
  ///
  /// Retorna todas las competiciones oficiales soportadas
  /// (World Cup, Champions League, Europa League, Copa Sudamericana,
  /// Copa Libertadores) más cualquier competición personalizada.
  ///
  /// Requirement 1.1
  Future<Either<Failure, List<Competition>>> getAvailableCompetitions();

  /// Obtiene los detalles completos de una competición específica,
  /// incluyendo sus fases y estructura.
  ///
  /// [id] - Identificador único de la competición.
  ///
  /// Requirement 1.3
  Future<Either<Failure, Competition>> getCompetitionDetails(String id);

  /// Sincroniza el catálogo local de competiciones con las fuentes oficiales.
  ///
  /// Actualiza equipos, calendarios y estructura de fases.
  /// Debe ejecutarse al menos una vez cada 24 horas.
  ///
  /// Requirement 1.4
  Future<Either<Failure, void>> syncCompetitionCatalog();
}

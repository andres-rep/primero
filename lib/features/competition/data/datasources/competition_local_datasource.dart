import 'package:hive/hive.dart';

import '../../../../core/error/exceptions.dart';
import '../models/competition_model.dart';
import '../models/phase_model.dart';

/// Abstract interface for the competition local datasource.
///
/// Defines operations for persisting and retrieving competition and phase
/// data from the encrypted Hive box.
abstract class CompetitionLocalDataSource {
  /// Retrieves all competitions from the encrypted box.
  ///
  /// Throws [StorageException] if the operation fails.
  Future<List<CompetitionModel>> getAllCompetitions();

  /// Retrieves a competition by its ID from the encrypted box.
  ///
  /// Throws [StorageException] if the competition is not found or operation fails.
  Future<CompetitionModel> getCompetition(String competitionId);

  /// Retrieves all phases for a given competition from the encrypted box.
  ///
  /// Throws [StorageException] if the operation fails.
  Future<List<PhaseModel>> getPhases(String competitionId);

  /// Saves a competition to the encrypted box.
  ///
  /// Throws [StorageException] if the operation fails.
  Future<void> saveCompetition(CompetitionModel competition);

  /// Saves a phase to the encrypted box.
  ///
  /// Throws [StorageException] if the operation fails.
  Future<void> savePhase(PhaseModel phase);

  /// Saves multiple competitions to the encrypted box (batch operation).
  ///
  /// Throws [StorageException] if the operation fails.
  Future<void> saveCompetitions(List<CompetitionModel> competitions);

  /// Saves multiple phases to the encrypted box (batch operation).
  ///
  /// Throws [StorageException] if the operation fails.
  Future<void> savePhases(List<PhaseModel> phases);
}

/// Implementation of [CompetitionLocalDataSource] using encrypted Hive boxes.
///
/// Uses two encrypted boxes:
/// - `competitions` box for storing competition catalog (typeId: 6)
/// - `phases` box for storing phase data (typeId: 11)
class CompetitionLocalDataSourceImpl implements CompetitionLocalDataSource {
  final Box<CompetitionModel> competitionBox;
  final Box<PhaseModel> phaseBox;

  const CompetitionLocalDataSourceImpl({
    required this.competitionBox,
    required this.phaseBox,
  });

  @override
  Future<List<CompetitionModel>> getAllCompetitions() async {
    try {
      return competitionBox.values.toList();
    } catch (e) {
      throw StorageException(
        'Error al obtener las competiciones: ${e.toString()}',
      );
    }
  }

  @override
  Future<CompetitionModel> getCompetition(String competitionId) async {
    try {
      final competition = competitionBox.get(competitionId);
      if (competition == null) {
        throw const StorageException('Competición no encontrada');
      }
      return competition;
    } catch (e) {
      if (e is StorageException) rethrow;
      throw StorageException(
        'Error al obtener la competición: ${e.toString()}',
      );
    }
  }

  @override
  Future<List<PhaseModel>> getPhases(String competitionId) async {
    try {
      return phaseBox.values
          .where((p) => p.competitionId == competitionId)
          .toList()
        ..sort((a, b) => a.order.compareTo(b.order));
    } catch (e) {
      throw StorageException(
        'Error al obtener las fases: ${e.toString()}',
      );
    }
  }

  @override
  Future<void> saveCompetition(CompetitionModel competition) async {
    try {
      await competitionBox.put(competition.id, competition);
    } catch (e) {
      throw StorageException(
        'Error al guardar la competición: ${e.toString()}',
      );
    }
  }

  @override
  Future<void> savePhase(PhaseModel phase) async {
    try {
      await phaseBox.put(phase.id, phase);
    } catch (e) {
      throw StorageException(
        'Error al guardar la fase: ${e.toString()}',
      );
    }
  }

  @override
  Future<void> saveCompetitions(List<CompetitionModel> competitions) async {
    try {
      final entries = {for (final c in competitions) c.id: c};
      await competitionBox.putAll(entries);
    } catch (e) {
      throw StorageException(
        'Error al guardar las competiciones: ${e.toString()}',
      );
    }
  }

  @override
  Future<void> savePhases(List<PhaseModel> phases) async {
    try {
      final entries = {for (final p in phases) p.id: p};
      await phaseBox.putAll(entries);
    } catch (e) {
      throw StorageException(
        'Error al guardar las fases: ${e.toString()}',
      );
    }
  }
}

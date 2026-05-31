import 'package:hive/hive.dart';

import '../../../../core/error/exceptions.dart';
import '../models/participant_model.dart';
import '../models/polla_model.dart';

/// Abstract interface for the polla local datasource.
///
/// Defines operations for persisting and retrieving polla and participant
/// data from the encrypted Hive box.
abstract class PollaLocalDataSource {
  /// Saves a new polla to the encrypted box.
  ///
  /// Throws [StorageException] if the operation fails.
  Future<PollaModel> savePolla(PollaModel polla);

  /// Retrieves a polla by its ID from the encrypted box.
  ///
  /// Throws [StorageException] if the polla is not found or operation fails.
  Future<PollaModel> getPolla(String pollaId);

  /// Saves a new participant to the encrypted box.
  ///
  /// Throws [StorageException] if the operation fails.
  /// Throws [CapacityException] if the polla is at maximum capacity.
  Future<ParticipantModel> saveParticipant(ParticipantModel participant);

  /// Retrieves all participants for a given polla from the encrypted box.
  ///
  /// Throws [StorageException] if the operation fails.
  Future<List<ParticipantModel>> getParticipants(String pollaId);
}

/// Implementation of [PollaLocalDataSource] using encrypted Hive boxes.
///
/// Uses two encrypted boxes:
/// - `pollas` box for storing polla configurations
/// - `participants` box for storing participant registrations
class PollaLocalDataSourceImpl implements PollaLocalDataSource {
  final Box<PollaModel> pollaBox;
  final Box<ParticipantModel> participantBox;

  const PollaLocalDataSourceImpl({
    required this.pollaBox,
    required this.participantBox,
  });

  @override
  Future<PollaModel> savePolla(PollaModel polla) async {
    try {
      await pollaBox.put(polla.id, polla);
      return polla;
    } catch (e) {
      throw StorageException(
        'Error al guardar la polla: ${e.toString()}',
      );
    }
  }

  @override
  Future<PollaModel> getPolla(String pollaId) async {
    try {
      final polla = pollaBox.get(pollaId);
      if (polla == null) {
        throw const StorageException('Polla no encontrada');
      }
      return polla;
    } catch (e) {
      if (e is StorageException) rethrow;
      throw StorageException(
        'Error al obtener la polla: ${e.toString()}',
      );
    }
  }

  @override
  Future<ParticipantModel> saveParticipant(
    ParticipantModel participant,
  ) async {
    try {
      await participantBox.put(participant.id, participant);
      return participant;
    } catch (e) {
      throw StorageException(
        'Error al guardar el participante: ${e.toString()}',
      );
    }
  }

  @override
  Future<List<ParticipantModel>> getParticipants(String pollaId) async {
    try {
      return participantBox.values
          .where((p) => p.pollaId == pollaId)
          .toList();
    } catch (e) {
      throw StorageException(
        'Error al obtener los participantes: ${e.toString()}',
      );
    }
  }
}

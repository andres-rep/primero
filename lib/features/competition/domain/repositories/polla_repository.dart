import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/participant.dart';
import '../entities/polla.dart';

/// Abstract interface for polla repository operations.
///
/// Defines the contract for creating pollas, retrieving polla data,
/// registering participants, and listing participants.
abstract class PollaRepository {
  /// Creates a new polla with the given parameters.
  ///
  /// Returns the created [Polla] on success or a [Failure] on error.
  Future<Either<Failure, Polla>> createPolla({
    required String name,
    required String competitionId,
    required String adminId,
    required int maxParticipants,
    required String scoreInputMode,
  });

  /// Retrieves a polla by its unique identifier.
  ///
  /// Returns the [Polla] if found, or a [Failure] if not found or on error.
  Future<Either<Failure, Polla>> getPolla(String pollaId);

  /// Registers a new participant in the specified polla.
  ///
  /// Returns the registered [Participant] on success or a [Failure] on error.
  /// Returns [CapacityFailure] if the polla has reached its maximum capacity.
  Future<Either<Failure, Participant>> registerParticipant({
    required String pollaId,
    required String participantName,
  });

  /// Retrieves all participants registered in the specified polla.
  ///
  /// Returns a list of [Participant] on success or a [Failure] on error.
  Future<Either<Failure, List<Participant>>> getParticipants(String pollaId);
}

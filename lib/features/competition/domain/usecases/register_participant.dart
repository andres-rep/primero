import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/participant.dart';
import '../repositories/polla_repository.dart';

/// Parameters required to register a participant in a polla.
class RegisterParticipantParams extends Equatable {
  final String pollaId;
  final String participantName;

  const RegisterParticipantParams({
    required this.pollaId,
    required this.participantName,
  });

  @override
  List<Object?> get props => [pollaId, participantName];
}

/// Use case for registering a new participant in a polla.
///
/// Validates that the polla has not reached its maximum capacity
/// before registering the participant.
///
/// Returns a [CapacityFailure] if the polla is full.
class RegisterParticipant
    implements UseCase<Participant, RegisterParticipantParams> {
  final PollaRepository repository;

  const RegisterParticipant(this.repository);

  @override
  Future<Either<Failure, Participant>> call(
    RegisterParticipantParams params,
  ) async {
    // Retrieve the polla to check capacity
    final pollaResult = await repository.getPolla(params.pollaId);

    return pollaResult.fold(
      (failure) => Left(failure),
      (polla) {
        // Check if polla has reached maximum capacity
        if (polla.participants.length >= polla.maxParticipants) {
          return const Left(
            CapacityFailure(
              'La polla ha alcanzado su capacidad máxima de participantes',
            ),
          );
        }

        // Delegate registration to the repository
        return repository.registerParticipant(
          pollaId: params.pollaId,
          participantName: params.participantName,
        );
      },
    );
  }
}

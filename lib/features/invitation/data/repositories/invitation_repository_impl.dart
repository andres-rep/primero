import 'package:dartz/dartz.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../competition/domain/repositories/polla_repository.dart';
import '../../domain/entities/invitation.dart';
import '../../domain/repositories/invitation_repository.dart';
import '../datasources/invitation_local_datasource.dart';
import '../models/invitation_model.dart';

/// Implementation of [InvitationRepository] using local Hive storage.
///
/// Handles invitation generation, validation, and acceptance with:
/// - 72-hour expiration logic
/// - Polla capacity validation
/// - Duplicate participant detection
class InvitationRepositoryImpl implements InvitationRepository {
  final InvitationLocalDataSource localDataSource;
  final PollaRepository pollaRepository;
  final Uuid uuid;

  const InvitationRepositoryImpl({
    required this.localDataSource,
    required this.pollaRepository,
    required this.uuid,
  });

  @override
  Future<Either<Failure, Invitation>> generateInvitation({
    required String pollaId,
    required String createdBy,
  }) async {
    try {
      final invitation = Invitation.create(
        id: uuid.v4(),
        pollaId: pollaId,
        createdBy: createdBy,
        createdAt: DateTime.now(),
      );

      await localDataSource.saveInvitation(
        InvitationModel.fromEntity(invitation),
      );

      return Right(invitation);
    } on StorageException catch (e) {
      return Left(StorageFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, Invitation>> validateInvitation({
    required String invitationId,
    required String userId,
  }) async {
    try {
      final model = await localDataSource.getInvitation(invitationId);
      final invitation = model.toEntity();

      // Check if invitation is expired by time
      if (invitation.isExpired) {
        return const Left(
          InvitationFailure('La invitación ha expirado'),
        );
      }

      // Check if invitation status is not active
      if (invitation.status != InvitationStatus.active) {
        return Left(
          InvitationFailure(
            'La invitación no es válida (estado: ${invitation.status.name})',
          ),
        );
      }

      // Check polla capacity
      final pollaResult = await pollaRepository.getPolla(invitation.pollaId);
      return pollaResult.fold(
        (failure) => Left(failure),
        (polla) {
          // Check if polla is at capacity
          if (polla.participants.length >= polla.maxParticipants) {
            return const Left(
              CapacityFailure(
                'La polla ha alcanzado su capacidad máxima',
              ),
            );
          }

          // Check if user is already a participant
          final isAlreadyParticipant = polla.participants.any(
            (p) => p.id == userId,
          );
          if (isAlreadyParticipant) {
            return const Left(
              InvitationFailure('Ya eres participante de esta polla'),
            );
          }

          return Right(invitation);
        },
      );
    } on StorageException catch (e) {
      return Left(InvitationFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, Invitation>> acceptInvitation({
    required String invitationId,
    required String userId,
    required String userName,
  }) async {
    // First validate the invitation
    final validationResult = await validateInvitation(
      invitationId: invitationId,
      userId: userId,
    );

    return validationResult.fold(
      (failure) => Left(failure),
      (invitation) async {
        try {
          // Register the user as a participant in the polla
          final registerResult = await pollaRepository.registerParticipant(
            pollaId: invitation.pollaId,
            participantName: userName,
          );

          return registerResult.fold(
            (failure) => Left(failure),
            (_) async {
              // Mark invitation as used
              final usedInvitation = invitation.copyWith(
                status: InvitationStatus.used,
              );
              await localDataSource.updateInvitation(
                InvitationModel.fromEntity(usedInvitation),
              );
              return Right(usedInvitation);
            },
          );
        } on StorageException catch (e) {
          return Left(StorageFailure(e.message));
        }
      },
    );
  }

  @override
  Future<Either<Failure, Invitation>> getInvitation(String invitationId) async {
    try {
      final model = await localDataSource.getInvitation(invitationId);
      return Right(model.toEntity());
    } on StorageException catch (e) {
      return Left(InvitationFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, List<Invitation>>> getInvitationsByPolla(
    String pollaId,
  ) async {
    try {
      final models = await localDataSource.getInvitationsByPolla(pollaId);
      final invitations = models.map((m) => m.toEntity()).toList();
      return Right(invitations);
    } on StorageException catch (e) {
      return Left(StorageFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, Invitation>> revokeInvitation(
    String invitationId,
  ) async {
    try {
      final model = await localDataSource.getInvitation(invitationId);
      final invitation = model.toEntity();

      if (invitation.status != InvitationStatus.active) {
        return Left(
          InvitationFailure(
            'Solo se pueden revocar invitaciones activas',
          ),
        );
      }

      final revokedInvitation = invitation.copyWith(
        status: InvitationStatus.revoked,
      );
      await localDataSource.updateInvitation(
        InvitationModel.fromEntity(revokedInvitation),
      );
      return Right(revokedInvitation);
    } on StorageException catch (e) {
      return Left(InvitationFailure(e.message));
    }
  }
}

import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/invitation.dart';

/// Abstract interface for invitation repository operations.
///
/// Defines the contract for generating, validating, and accepting invitations.
abstract class InvitationRepository {
  /// Generates a new invitation for the specified polla.
  ///
  /// Returns the created [Invitation] on success or a [Failure] on error.
  Future<Either<Failure, Invitation>> generateInvitation({
    required String pollaId,
    required String createdBy,
  });

  /// Validates an invitation by its ID.
  ///
  /// Checks expiration (72h), polla capacity, and duplicate participation.
  /// Returns the [Invitation] if valid, or an [InvitationFailure] with
  /// the specific reason for rejection.
  Future<Either<Failure, Invitation>> validateInvitation({
    required String invitationId,
    required String userId,
  });

  /// Accepts an invitation and registers the user as a participant.
  ///
  /// Validates the invitation, checks capacity, and detects duplicates
  /// before registering the user.
  /// Returns the accepted [Invitation] (with status changed to used)
  /// on success, or an appropriate [Failure] on error:
  /// - [InvitationFailure] if expired or invalid
  /// - [CapacityFailure] if polla is full
  /// - [InvitationFailure] if user is already a participant
  Future<Either<Failure, Invitation>> acceptInvitation({
    required String invitationId,
    required String userId,
    required String userName,
  });

  /// Retrieves an invitation by its unique identifier.
  ///
  /// Returns the [Invitation] if found, or a [Failure] if not found.
  Future<Either<Failure, Invitation>> getInvitation(String invitationId);

  /// Retrieves all invitations for a specific polla.
  ///
  /// Returns a list of [Invitation] on success or a [Failure] on error.
  Future<Either<Failure, List<Invitation>>> getInvitationsByPolla(String pollaId);

  /// Revokes an active invitation.
  ///
  /// Returns the revoked [Invitation] on success or a [Failure] on error.
  Future<Either<Failure, Invitation>> revokeInvitation(String invitationId);
}

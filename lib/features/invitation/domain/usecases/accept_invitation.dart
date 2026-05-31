import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/invitation.dart';
import '../repositories/invitation_repository.dart';

/// Use case for accepting an invitation and joining a polla.
///
/// Validates the invitation before accepting:
/// - Checks that the invitation is not expired (72h window)
/// - Checks that the polla has not reached its maximum capacity
/// - Checks that the user is not already a participant in the polla
///
/// Returns appropriate [Failure] for each validation case:
/// - [InvitationFailure] if the invitation is expired or invalid
/// - [CapacityFailure] if the polla is full
/// - [InvitationFailure] if the user is already a participant
class AcceptInvitation implements UseCase<Invitation, AcceptInvitationParams> {
  final InvitationRepository repository;

  const AcceptInvitation(this.repository);

  @override
  Future<Either<Failure, Invitation>> call(AcceptInvitationParams params) {
    return repository.acceptInvitation(
      invitationId: params.invitationId,
      userId: params.userId,
      userName: params.userName,
    );
  }
}

/// Parameters for the [AcceptInvitation] use case.
class AcceptInvitationParams extends Equatable {
  final String invitationId;
  final String userId;
  final String userName;

  const AcceptInvitationParams({
    required this.invitationId,
    required this.userId,
    required this.userName,
  });

  @override
  List<Object?> get props => [invitationId, userId, userName];
}

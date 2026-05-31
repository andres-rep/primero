import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/invitation.dart';
import '../repositories/invitation_repository.dart';

/// Use case for generating a new invitation link for a polla.
///
/// Creates an invitation with a 72-hour expiration window that can be
/// shared via messaging apps.
class GenerateInvitation implements UseCase<Invitation, GenerateInvitationParams> {
  final InvitationRepository repository;

  const GenerateInvitation(this.repository);

  @override
  Future<Either<Failure, Invitation>> call(GenerateInvitationParams params) {
    return repository.generateInvitation(
      pollaId: params.pollaId,
      createdBy: params.createdBy,
    );
  }
}

/// Parameters for the [GenerateInvitation] use case.
class GenerateInvitationParams extends Equatable {
  final String pollaId;
  final String createdBy;

  const GenerateInvitationParams({
    required this.pollaId,
    required this.createdBy,
  });

  @override
  List<Object?> get props => [pollaId, createdBy];
}

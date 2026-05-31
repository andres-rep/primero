import 'package:hive/hive.dart';

import '../../../../core/error/exceptions.dart';
import '../models/invitation_model.dart';

/// Local data source for invitation persistence using Hive encrypted box.
///
/// Manages CRUD operations for invitations stored locally on the device.
abstract class InvitationLocalDataSource {
  /// Saves an invitation to local storage.
  Future<void> saveInvitation(InvitationModel invitation);

  /// Retrieves an invitation by its ID.
  ///
  /// Throws [StorageException] if not found.
  Future<InvitationModel> getInvitation(String invitationId);

  /// Retrieves all invitations for a specific polla.
  Future<List<InvitationModel>> getInvitationsByPolla(String pollaId);

  /// Updates an existing invitation.
  Future<void> updateInvitation(InvitationModel invitation);

  /// Deletes an invitation by its ID.
  Future<void> deleteInvitation(String invitationId);
}

/// Implementation of [InvitationLocalDataSource] using Hive.
class InvitationLocalDataSourceImpl implements InvitationLocalDataSource {
  final Box<InvitationModel> invitationBox;

  const InvitationLocalDataSourceImpl({required this.invitationBox});

  @override
  Future<void> saveInvitation(InvitationModel invitation) async {
    try {
      await invitationBox.put(invitation.id, invitation);
    } catch (e) {
      throw StorageException('Failed to save invitation: $e');
    }
  }

  @override
  Future<InvitationModel> getInvitation(String invitationId) async {
    final invitation = invitationBox.get(invitationId);
    if (invitation == null) {
      throw StorageException('Invitation not found: $invitationId');
    }
    return invitation;
  }

  @override
  Future<List<InvitationModel>> getInvitationsByPolla(String pollaId) async {
    return invitationBox.values
        .where((invitation) => invitation.pollaId == pollaId)
        .toList();
  }

  @override
  Future<void> updateInvitation(InvitationModel invitation) async {
    try {
      await invitationBox.put(invitation.id, invitation);
    } catch (e) {
      throw StorageException('Failed to update invitation: $e');
    }
  }

  @override
  Future<void> deleteInvitation(String invitationId) async {
    try {
      await invitationBox.delete(invitationId);
    } catch (e) {
      throw StorageException('Failed to delete invitation: $e');
    }
  }
}

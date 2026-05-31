import 'package:hive/hive.dart';

import '../../domain/entities/invitation.dart';

/// Hive model for persisting [Invitation] entities.
///
/// Uses a MANUAL type adapter with typeId: 4.
/// Stores InvitationStatus as a string for forward compatibility.
class InvitationModel extends HiveObject {
  String id;
  String pollaId;
  String createdBy;
  DateTime createdAt;
  DateTime expiresAt;
  String status;

  InvitationModel({
    required this.id,
    required this.pollaId,
    required this.createdBy,
    required this.createdAt,
    required this.expiresAt,
    required this.status,
  });

  /// Converts this model to a domain [Invitation] entity.
  Invitation toEntity() => Invitation(
        id: id,
        pollaId: pollaId,
        createdBy: createdBy,
        createdAt: createdAt,
        expiresAt: expiresAt,
        status: _parseInvitationStatus(status),
      );

  /// Creates an [InvitationModel] from a domain [Invitation] entity.
  factory InvitationModel.fromEntity(Invitation invitation) => InvitationModel(
        id: invitation.id,
        pollaId: invitation.pollaId,
        createdBy: invitation.createdBy,
        createdAt: invitation.createdAt,
        expiresAt: invitation.expiresAt,
        status: _invitationStatusToString(invitation.status),
      );

  static InvitationStatus _parseInvitationStatus(String value) {
    switch (value) {
      case 'active':
        return InvitationStatus.active;
      case 'used':
        return InvitationStatus.used;
      case 'expired':
        return InvitationStatus.expired;
      case 'revoked':
        return InvitationStatus.revoked;
      default:
        return InvitationStatus.expired;
    }
  }

  static String _invitationStatusToString(InvitationStatus status) {
    switch (status) {
      case InvitationStatus.active:
        return 'active';
      case InvitationStatus.used:
        return 'used';
      case InvitationStatus.expired:
        return 'expired';
      case InvitationStatus.revoked:
        return 'revoked';
    }
  }
}

/// Manual Hive TypeAdapter for [InvitationModel].
///
/// TypeId: 4 (as defined in the design document — `invitations` box).
class InvitationModelAdapter extends TypeAdapter<InvitationModel> {
  @override
  final int typeId = 4;

  @override
  InvitationModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{};
    for (int i = 0; i < numOfFields; i++) {
      fields[reader.readByte()] = reader.read();
    }
    return InvitationModel(
      id: fields[0] as String,
      pollaId: fields[1] as String,
      createdBy: fields[2] as String,
      createdAt: fields[3] as DateTime,
      expiresAt: fields[4] as DateTime,
      status: fields[5] as String,
    );
  }

  @override
  void write(BinaryWriter writer, InvitationModel obj) {
    writer
      ..writeByte(6) // number of fields
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.pollaId)
      ..writeByte(2)
      ..write(obj.createdBy)
      ..writeByte(3)
      ..write(obj.createdAt)
      ..writeByte(4)
      ..write(obj.expiresAt)
      ..writeByte(5)
      ..write(obj.status);
  }
}

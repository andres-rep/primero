import 'package:equatable/equatable.dart';

/// Status of an invitation in its lifecycle.
enum InvitationStatus { active, used, expired, revoked }

/// Represents an invitation to join a specific polla.
///
/// Invitations have a 72-hour expiration window from creation.
/// They can be in one of four states: active, used, expired, or revoked.
class Invitation extends Equatable {
  final String id;
  final String pollaId;
  final String createdBy;
  final DateTime createdAt;
  final DateTime expiresAt;
  final InvitationStatus status;

  /// Default invitation validity duration: 72 hours.
  static const Duration expirationDuration = Duration(hours: 72);

  const Invitation({
    required this.id,
    required this.pollaId,
    required this.createdBy,
    required this.createdAt,
    required this.expiresAt,
    required this.status,
  });

  /// Creates an invitation with automatic expiration set to 72h from [createdAt].
  factory Invitation.create({
    required String id,
    required String pollaId,
    required String createdBy,
    required DateTime createdAt,
  }) {
    return Invitation(
      id: id,
      pollaId: pollaId,
      createdBy: createdBy,
      createdAt: createdAt,
      expiresAt: createdAt.add(expirationDuration),
      status: InvitationStatus.active,
    );
  }

  /// Whether the invitation has passed its expiration time.
  bool get isExpired => DateTime.now().isAfter(expiresAt);

  /// Whether the invitation can be used to join a polla.
  ///
  /// An invitation is valid only if its status is active AND it has not expired.
  bool get isValid => status == InvitationStatus.active && !isExpired;

  /// Returns a copy of this invitation with the given status.
  Invitation copyWith({InvitationStatus? status}) {
    return Invitation(
      id: id,
      pollaId: pollaId,
      createdBy: createdBy,
      createdAt: createdAt,
      expiresAt: expiresAt,
      status: status ?? this.status,
    );
  }

  @override
  List<Object?> get props => [id, pollaId, createdBy, createdAt, expiresAt, status];
}

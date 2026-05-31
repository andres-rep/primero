import 'package:equatable/equatable.dart';

/// Base class for all failures in the application.
///
/// Failures represent expected error conditions that are handled
/// gracefully through the Either type in use cases.
abstract class Failure extends Equatable {
  final String message;

  const Failure(this.message);

  @override
  List<Object?> get props => [message];
}

/// Failure related to network operations.
class NetworkFailure extends Failure {
  const NetworkFailure(super.message);
}

/// Failure related to local storage operations.
class StorageFailure extends Failure {
  const StorageFailure(super.message);
}

/// Failure related to input validation.
class ValidationFailure extends Failure {
  final Map<String, String>? fieldErrors;

  const ValidationFailure(super.message, {this.fieldErrors});

  @override
  List<Object?> get props => [message, fieldErrors];
}

/// Failure related to data integrity checks.
class IntegrityFailure extends Failure {
  const IntegrityFailure(super.message);
}

/// Failure when capacity limits are reached.
class CapacityFailure extends Failure {
  const CapacityFailure(super.message);
}

/// Failure related to invitation operations.
class InvitationFailure extends Failure {
  const InvitationFailure(super.message);
}

/// Failure related to prediction lock operations.
class LockFailure extends Failure {
  const LockFailure(super.message);
}

/// Types of manual score submission failures.
enum ManualScoreFailureType {
  /// The user attempting to submit is not the admin of the polla.
  notAdmin,

  /// The polla is configured in automatic mode, not manual.
  wrongMode,

  /// The input values are invalid (negative or non-numeric).
  invalidValues,
}

/// Failure related to manual score submission.
///
/// Contains a [type] indicating the specific reason for the failure:
/// - [ManualScoreFailureType.notAdmin]: User is not the polla admin.
/// - [ManualScoreFailureType.wrongMode]: Polla is in automatic mode.
/// - [ManualScoreFailureType.invalidValues]: Input contains invalid values.
class ManualScoreFailure extends Failure {
  final ManualScoreFailureType type;
  final Map<String, String>? fieldErrors;

  const ManualScoreFailure(
    super.message, {
    required this.type,
    this.fieldErrors,
  });

  @override
  List<Object?> get props => [message, type, fieldErrors];
}

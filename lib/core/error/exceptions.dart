/// Base exception for the application.
/// Exceptions are thrown in the data layer and caught by repositories
/// to be converted into Failure objects.
class AppException implements Exception {
  final String message;
  final int? code;

  const AppException(this.message, {this.code});

  @override
  String toString() => 'AppException: $message (code: $code)';
}

/// Exception thrown when a network operation fails.
/// Caught by repositories and converted to NetworkFailure.
class NetworkException extends AppException {
  const NetworkException(super.message, {super.code});

  @override
  String toString() => 'NetworkException: $message (code: $code)';
}

/// Exception thrown when a local storage operation fails.
/// Caught by repositories and converted to StorageFailure.
class StorageException extends AppException {
  const StorageException(super.message, {super.code});

  @override
  String toString() => 'StorageException: $message (code: $code)';
}

/// Exception thrown when input validation fails.
/// Caught by repositories and converted to ValidationFailure.
class ValidationException extends AppException {
  final Map<String, String> fieldErrors;

  const ValidationException(super.message, {super.code, this.fieldErrors = const {}});

  @override
  String toString() => 'ValidationException: $message (fieldErrors: $fieldErrors)';
}

/// Exception thrown when data integrity verification fails.
/// Caught by repositories and converted to IntegrityFailure.
class IntegrityException extends AppException {
  final bool hasBackup;

  const IntegrityException(super.message, {super.code, this.hasBackup = false});

  @override
  String toString() => 'IntegrityException: $message (hasBackup: $hasBackup)';
}

/// Exception thrown when a polla has reached its maximum capacity.
/// Caught by repositories and converted to CapacityFailure.
class CapacityException extends AppException {
  const CapacityException(super.message, {super.code});

  @override
  String toString() => 'CapacityException: $message (code: $code)';
}

/// Exception thrown when an invitation operation fails.
/// Caught by repositories and converted to InvitationFailure.
class InvitationException extends AppException {
  final String errorType;

  const InvitationException(super.message, {super.code, required this.errorType});

  @override
  String toString() => 'InvitationException: $message (errorType: $errorType)';
}

/// Exception thrown when a prediction lock operation fails.
/// Caught by repositories and converted to LockFailure.
class LockException extends AppException {
  final Duration? timeUntilUnlock;

  const LockException(super.message, {super.code, this.timeUntilUnlock});

  @override
  String toString() => 'LockException: $message (timeUntilUnlock: $timeUntilUnlock)';
}

/// Exception thrown when a manual score entry operation fails.
/// Caught by repositories and converted to ManualScoreFailure.
class ManualScoreException extends AppException {
  final String errorType;

  const ManualScoreException(super.message, {super.code, required this.errorType});

  @override
  String toString() => 'ManualScoreException: $message (errorType: $errorType)';
}

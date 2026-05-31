/// Abstract interface for the encryption service.
///
/// Provides methods for initializing encryption, retrieving encryption keys,
/// validating data integrity, and managing backups.
///
/// Requirements: 10.1, 10.3, 10.4, 10.5, 10.6, 10.7
abstract class EncryptionService {
  /// Initializes the encryption service.
  ///
  /// This method should:
  /// 1. Retrieve or generate the AES-256 encryption key.
  /// 2. Validate data integrity via SHA-256 hash comparison.
  /// 3. Handle integrity failures (restore from backup or reset).
  ///
  /// Requirement 10.5: Must complete within 3 seconds.
  Future<void> initialize();

  /// Returns the AES-256 encryption key as a list of bytes.
  ///
  /// The key is stored securely in flutter_secure_storage (Keychain on iOS,
  /// EncryptedSharedPreferences on Android).
  ///
  /// Requirement 10.1: All data encrypted with AES-256.
  Future<List<int>> getEncryptionKey();

  /// Validates the integrity of stored data using SHA-256 hash comparison.
  ///
  /// Returns `true` if the data integrity check passes, `false` otherwise.
  ///
  /// Requirement 10.5: Validation must complete within 3 seconds.
  Future<bool> validateIntegrity();

  /// Creates a backup of the current data state.
  ///
  /// Stores a valid copy that can be restored if integrity validation fails.
  ///
  /// Requirement 10.6: Supports restoration from backup.
  Future<void> createBackup();

  /// Restores data from the last valid backup.
  ///
  /// Returns `true` if restoration was successful, `false` if no backup exists.
  ///
  /// Requirement 10.6: If integrity fails and backup exists, restore from backup.
  /// Requirement 10.7: If integrity fails and no backup exists, reset to initial state.
  Future<bool> restoreFromBackup();
}

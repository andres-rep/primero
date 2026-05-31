import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive/hive.dart';

import 'encryption_service.dart';

/// Implementation of [EncryptionService] using Hive's AES-256 encryption
/// and flutter_secure_storage for key management.
///
/// Key storage uses Keychain (iOS) / EncryptedSharedPreferences (Android)
/// via flutter_secure_storage. Data integrity is validated using SHA-256
/// hash comparison on each app startup.
///
/// Requirements: 10.1, 10.3, 10.4, 10.5, 10.6, 10.7
class HiveEncryptionService implements EncryptionService {
  final FlutterSecureStorage _secureStorage;

  /// Key used to store the AES-256 encryption key in secure storage.
  static const String keyStorageKey = 'hive_encryption_key';

  /// Key used to store the SHA-256 integrity hash in secure storage.
  static const String integrityHashKey = 'data_integrity_hash';

  /// Key used to store the backup data in secure storage.
  static const String backupDataKey = 'hive_backup_data';

  /// Key used to store the backup integrity hash in secure storage.
  static const String backupHashKey = 'hive_backup_hash';

  HiveEncryptionService({
    FlutterSecureStorage? secureStorage,
  }) : _secureStorage = secureStorage ?? const FlutterSecureStorage();

  @override
  Future<void> initialize() async {
    // 1. Ensure encryption key exists (generate if needed)
    await getEncryptionKey();

    // 2. Validate data integrity
    final isValid = await validateIntegrity();

    if (!isValid) {
      // 3. Attempt to restore from backup
      final restored = await restoreFromBackup();

      if (!restored) {
        // No backup available — reset to initial state (Req 10.7)
        await _resetToInitialState();
      }
    }
  }

  @override
  Future<List<int>> getEncryptionKey() async {
    final existingKey = await _secureStorage.read(key: keyStorageKey);

    if (existingKey != null) {
      return base64Decode(existingKey);
    }

    // Generate a new secure AES-256 key using Hive's Fortuna generator
    final newKey = Hive.generateSecureKey();

    // Store the key in secure storage
    await _secureStorage.write(
      key: keyStorageKey,
      value: base64Encode(newKey),
    );

    return newKey;
  }

  @override
  Future<bool> validateIntegrity() async {
    final storedHash = await _secureStorage.read(key: integrityHashKey);

    // If no hash exists yet, this is a fresh install — integrity is valid
    if (storedHash == null) {
      return true;
    }

    // Calculate current data hash
    final currentHash = await _calculateDataHash();

    // Compare stored hash with current hash
    return storedHash == currentHash;
  }

  @override
  Future<void> createBackup() async {
    // Calculate and store the current data hash as the backup hash
    final currentHash = await _calculateDataHash();
    final dataSnapshot = await _getDataSnapshot();

    await _secureStorage.write(key: backupHashKey, value: currentHash);
    await _secureStorage.write(key: backupDataKey, value: dataSnapshot);
  }

  @override
  Future<bool> restoreFromBackup() async {
    final backupData = await _secureStorage.read(key: backupDataKey);
    final backupHash = await _secureStorage.read(key: backupHashKey);

    if (backupData == null || backupHash == null) {
      return false;
    }

    // Verify backup integrity before restoring
    final backupDataHash = _computeHash(backupData);
    if (backupDataHash != backupHash) {
      return false;
    }

    // Restore data from backup
    await _restoreDataFromSnapshot(backupData);

    // Update the integrity hash to match restored data
    await _secureStorage.write(key: integrityHashKey, value: backupHash);

    return true;
  }

  /// Updates the stored integrity hash to reflect the current data state.
  ///
  /// Should be called after any successful data write operation.
  Future<void> updateIntegrityHash() async {
    final currentHash = await _calculateDataHash();
    await _secureStorage.write(key: integrityHashKey, value: currentHash);
  }

  /// Calculates the SHA-256 hash of all application data.
  ///
  /// Iterates over all open Hive boxes and computes a combined hash
  /// of their contents to detect unauthorized modifications.
  Future<String> _calculateDataHash() async {
    final dataSnapshot = await _getDataSnapshot();
    return _computeHash(dataSnapshot);
  }

  /// Computes a SHA-256 hash of the given string data.
  String _computeHash(String data) {
    final bytes = utf8.encode(data);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// Gets a serialized snapshot of all Hive box data for hashing.
  ///
  /// Returns a JSON string representing the current state of all
  /// application data boxes.
  Future<String> _getDataSnapshot() async {
    final boxNames = [
      'pollas',
      'predictions',
      'matches',
      'scores',
      'invitations',
      'chat_messages',
      'competitions',
      'brackets',
      'integrity',
      'manual_scores',
    ];

    final snapshot = <String, dynamic>{};

    for (final boxName in boxNames) {
      if (Hive.isBoxOpen(boxName)) {
        final box = Hive.box(boxName);
        final boxData = <String, dynamic>{};
        for (var i = 0; i < box.length; i++) {
          final key = box.keyAt(i);
          boxData[key.toString()] = box.get(key)?.toString() ?? '';
        }
        snapshot[boxName] = boxData;
      }
    }

    return jsonEncode(snapshot);
  }

  /// Restores data from a JSON snapshot string.
  ///
  /// Clears existing boxes and repopulates them from the backup snapshot.
  Future<void> _restoreDataFromSnapshot(String snapshotJson) async {
    final snapshot = jsonDecode(snapshotJson) as Map<String, dynamic>;

    for (final entry in snapshot.entries) {
      final boxName = entry.key;
      if (Hive.isBoxOpen(boxName)) {
        final box = Hive.box(boxName);
        await box.clear();

        final boxData = entry.value as Map<String, dynamic>;
        for (final dataEntry in boxData.entries) {
          await box.put(dataEntry.key, dataEntry.value);
        }
      }
    }
  }

  /// Resets the application to its initial state.
  ///
  /// Clears all data boxes and removes the integrity hash.
  /// This is the fallback when integrity fails and no backup exists (Req 10.7).
  Future<void> _resetToInitialState() async {
    final boxNames = [
      'pollas',
      'predictions',
      'matches',
      'scores',
      'invitations',
      'chat_messages',
      'competitions',
      'brackets',
      'integrity',
      'manual_scores',
    ];

    for (final boxName in boxNames) {
      if (Hive.isBoxOpen(boxName)) {
        final box = Hive.box(boxName);
        await box.clear();
      }
    }

    // Clear the integrity hash since we're starting fresh
    await _secureStorage.delete(key: integrityHashKey);
  }
}

import 'package:hive/hive.dart';

import '../../../../core/error/exceptions.dart';
import '../models/bracket_model.dart';

/// Abstract interface for the bracket local datasource.
///
/// Defines operations for persisting and retrieving brackets
/// from the encrypted Hive box.
abstract class BracketLocalDataSource {
  /// Saves a bracket to the local store.
  ///
  /// Throws [StorageException] if the operation fails.
  Future<BracketModel> saveBracket(BracketModel bracket);

  /// Retrieves a bracket by its ID.
  ///
  /// Throws [StorageException] if the bracket is not found or the
  /// operation fails.
  Future<BracketModel> getBracketById(String bracketId);

  /// Retrieves all brackets for a given competition.
  ///
  /// Throws [StorageException] if the operation fails.
  Future<List<BracketModel>> getBracketsByCompetition(String competitionId);

  /// Updates an existing bracket in the local store.
  ///
  /// Throws [StorageException] if the bracket is not found or the
  /// operation fails.
  Future<BracketModel> updateBracket(BracketModel bracket);

  /// Deletes a bracket from the local store.
  ///
  /// Throws [StorageException] if the operation fails.
  Future<void> deleteBracket(String bracketId);
}

/// Implementation of [BracketLocalDataSource] using an encrypted Hive box.
class BracketLocalDataSourceImpl implements BracketLocalDataSource {
  final Box<BracketModel> bracketBox;

  BracketLocalDataSourceImpl({required this.bracketBox});

  @override
  Future<BracketModel> saveBracket(BracketModel bracket) async {
    try {
      await bracketBox.put(bracket.id, bracket);
      return bracket;
    } catch (e) {
      throw StorageException(
        'Error al guardar el bracket: ${e.toString()}',
      );
    }
  }

  @override
  Future<BracketModel> getBracketById(String bracketId) async {
    try {
      final bracket = bracketBox.get(bracketId);
      if (bracket == null) {
        throw StorageException(
          'Bracket no encontrado con id: $bracketId',
        );
      }
      return bracket;
    } catch (e) {
      if (e is StorageException) rethrow;
      throw StorageException(
        'Error al obtener el bracket: ${e.toString()}',
      );
    }
  }

  @override
  Future<List<BracketModel>> getBracketsByCompetition(
    String competitionId,
  ) async {
    try {
      return bracketBox.values
          .where((b) => b.competitionId == competitionId)
          .toList();
    } catch (e) {
      throw StorageException(
        'Error al obtener los brackets: ${e.toString()}',
      );
    }
  }

  @override
  Future<BracketModel> updateBracket(BracketModel bracket) async {
    try {
      final existing = bracketBox.get(bracket.id);
      if (existing == null) {
        throw StorageException(
          'Bracket no encontrado para actualizar: ${bracket.id}',
        );
      }
      await bracketBox.put(bracket.id, bracket);
      return bracket;
    } catch (e) {
      if (e is StorageException) rethrow;
      throw StorageException(
        'Error al actualizar el bracket: ${e.toString()}',
      );
    }
  }

  @override
  Future<void> deleteBracket(String bracketId) async {
    try {
      await bracketBox.delete(bracketId);
    } catch (e) {
      throw StorageException(
        'Error al eliminar el bracket: ${e.toString()}',
      );
    }
  }
}

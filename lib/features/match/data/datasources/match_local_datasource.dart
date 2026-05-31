import 'package:hive/hive.dart';

import 'package:app_polla/core/error/exceptions.dart';
import 'package:app_polla/features/match/data/models/match_model.dart';

/// Abstract interface for the match local data source.
///
/// Defines CRUD operations on the encrypted Hive box for matches.
abstract class MatchLocalDataSource {
  /// Returns all matches belonging to a specific phase.
  ///
  /// Throws [StorageException] if the box cannot be read.
  Future<List<MatchModel>> getMatchesByPhase(String phaseId);

  /// Returns a single match by its unique identifier.
  ///
  /// Throws [StorageException] if the match is not found or box cannot be read.
  Future<MatchModel> getMatchById(String matchId);

  /// Saves a match to the encrypted box.
  ///
  /// Throws [StorageException] if the box cannot be written.
  Future<void> saveMatch(MatchModel match);

  /// Updates the enabled status of a match.
  ///
  /// Throws [StorageException] if the match is not found or box cannot be written.
  Future<void> updateMatchEnabled(String matchId, {required bool isEnabled});

  /// Deletes a match from the encrypted box.
  ///
  /// Throws [StorageException] if the box cannot be written.
  Future<void> deleteMatch(String matchId);
}

/// Implementation of [MatchLocalDataSource] using an encrypted Hive box.
///
/// The box is opened with an AES-256 encryption key provided by the
/// [EncryptionService] during app initialization.
class MatchLocalDataSourceImpl implements MatchLocalDataSource {
  final Box<MatchModel> matchBox;

  const MatchLocalDataSourceImpl({required this.matchBox});

  @override
  Future<List<MatchModel>> getMatchesByPhase(String phaseId) async {
    try {
      final matches = matchBox.values
          .where((match) => match.phaseId == phaseId)
          .toList();
      return matches;
    } catch (e) {
      throw StorageException(
        'Error al leer partidos de la fase $phaseId: ${e.toString()}',
      );
    }
  }

  @override
  Future<MatchModel> getMatchById(String matchId) async {
    try {
      final match = matchBox.get(matchId);
      if (match == null) {
        throw const StorageException('Partido no encontrado');
      }
      return match;
    } catch (e) {
      if (e is StorageException) rethrow;
      throw StorageException(
        'Error al leer el partido $matchId: ${e.toString()}',
      );
    }
  }

  @override
  Future<void> saveMatch(MatchModel match) async {
    try {
      await matchBox.put(match.id, match);
    } catch (e) {
      throw StorageException(
        'Error al guardar el partido ${match.id}: ${e.toString()}',
      );
    }
  }

  @override
  Future<void> updateMatchEnabled(
    String matchId, {
    required bool isEnabled,
  }) async {
    try {
      final existing = matchBox.get(matchId);
      if (existing == null) {
        throw const StorageException('Partido no encontrado');
      }

      final updated = MatchModel(
        id: existing.id,
        competitionId: existing.competitionId,
        phaseId: existing.phaseId,
        homeTeamId: existing.homeTeamId,
        homeTeamName: existing.homeTeamName,
        homeTeamLogoUrl: existing.homeTeamLogoUrl,
        homeTeamCountryCode: existing.homeTeamCountryCode,
        awayTeamId: existing.awayTeamId,
        awayTeamName: existing.awayTeamName,
        awayTeamLogoUrl: existing.awayTeamLogoUrl,
        awayTeamCountryCode: existing.awayTeamCountryCode,
        scheduledAt: existing.scheduledAt,
        status: existing.status,
        isEnabled: isEnabled,
        homeFirstHalf: existing.homeFirstHalf,
        awayFirstHalf: existing.awayFirstHalf,
        homeSecondHalf: existing.homeSecondHalf,
        awaySecondHalf: existing.awaySecondHalf,
        homeFullTime: existing.homeFullTime,
        awayFullTime: existing.awayFullTime,
        yellowCards: existing.yellowCards,
        redCards: existing.redCards,
        penaltyHomeScore: existing.penaltyHomeScore,
        penaltyAwayScore: existing.penaltyAwayScore,
        penaltyWinnerId: existing.penaltyWinnerId,
      );

      await matchBox.put(matchId, updated);
    } catch (e) {
      if (e is StorageException) rethrow;
      throw StorageException(
        'Error al actualizar el partido $matchId: ${e.toString()}',
      );
    }
  }

  @override
  Future<void> deleteMatch(String matchId) async {
    try {
      await matchBox.delete(matchId);
    } catch (e) {
      throw StorageException(
        'Error al eliminar el partido $matchId: ${e.toString()}',
      );
    }
  }
}

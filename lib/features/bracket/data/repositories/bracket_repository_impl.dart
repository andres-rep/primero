import 'package:dartz/dartz.dart';
import 'package:uuid/uuid.dart';

import 'package:app_polla/core/error/exceptions.dart';
import 'package:app_polla/core/error/failures.dart';
import 'package:app_polla/features/bracket/domain/entities/bracket.dart';
import 'package:app_polla/features/bracket/domain/repositories/bracket_repository.dart';
import 'package:app_polla/features/competition/domain/entities/phase.dart';
import 'package:app_polla/features/match/domain/entities/match.dart';
import 'package:app_polla/features/match/domain/repositories/match_repository.dart';
import '../datasources/bracket_local_datasource.dart';
import '../models/bracket_model.dart';

/// Failure specific to bracket generation operations.
class BracketFailure extends Failure {
  const BracketFailure(super.message);
}

/// Implementation of [BracketRepository] using local Hive storage
/// and the match repository for accessing phase results.
///
/// The bracket generation logic:
/// 1. Retrieves all matches from the previous phase.
/// 2. Verifies all matches have confirmed results (status == finished).
/// 3. Determines winners from each match.
/// 4. Pairs winners according to sequential order (1st vs 2nd, 3rd vs 4th, etc.).
/// 5. Creates a bracket with status [BracketStatus.generated].
///
/// Requirements: 9.1, 9.2, 9.3, 9.5
class BracketRepositoryImpl implements BracketRepository {
  final BracketLocalDataSource localDataSource;
  final MatchRepository matchRepository;
  final Uuid uuid;

  BracketRepositoryImpl({
    required this.localDataSource,
    required this.matchRepository,
    required this.uuid,
  });

  @override
  Future<Either<Failure, Bracket>> generateBracket(
    String competitionId,
    PhaseType targetPhase,
  ) async {
    try {
      // Determine the previous phase
      final previousPhase = _getPreviousPhase(targetPhase);
      if (previousPhase == null) {
        return const Left(BracketFailure(
          'No se puede generar un bracket para la fase de grupos',
        ));
      }

      // Get all matches from the previous phase
      final matchesResult = await matchRepository.getMatchesByPhase(
        _getPhaseId(competitionId, previousPhase),
      );

      return matchesResult.fold(
        (failure) => Left(failure),
        (matches) => _generateFromMatches(
          competitionId,
          targetPhase,
          matches,
        ),
      );
    } on StorageException catch (e) {
      return Left(StorageFailure(e.message));
    } catch (e) {
      return Left(BracketFailure(
        'Error al generar el bracket: ${e.toString()}',
      ));
    }
  }

  @override
  Future<Either<Failure, void>> approveBracket(String bracketId) async {
    try {
      final model = await localDataSource.getBracketById(bracketId);
      final bracket = model.toEntity();

      if (bracket.status != BracketStatus.generated) {
        return const Left(BracketFailure(
          'Solo se pueden aprobar brackets en estado "generado"',
        ));
      }

      final updatedModel = BracketModel.fromEntity(
        Bracket(
          id: bracket.id,
          competitionId: bracket.competitionId,
          targetPhase: bracket.targetPhase,
          matches: bracket.matches,
          status: BracketStatus.approved,
        ),
      );

      await localDataSource.updateBracket(updatedModel);
      return const Right(null);
    } on StorageException catch (e) {
      return Left(StorageFailure(e.message));
    } catch (e) {
      return Left(BracketFailure(
        'Error al aprobar el bracket: ${e.toString()}',
      ));
    }
  }

  @override
  Future<Either<Failure, void>> modifyBracketMatch(
    String bracketId,
    String matchId,
    String homeTeamId,
    String awayTeamId,
  ) async {
    try {
      final model = await localDataSource.getBracketById(bracketId);
      final bracket = model.toEntity();

      if (bracket.status != BracketStatus.generated) {
        return const Left(BracketFailure(
          'Solo se pueden modificar brackets en estado "generado" (pendiente de aprobación)',
        ));
      }

      final matchIndex = bracket.matches.indexWhere((m) => m.id == matchId);
      if (matchIndex == -1) {
        return const Left(BracketFailure(
          'Partido no encontrado en el bracket',
        ));
      }

      final updatedMatches = List<BracketMatch>.from(bracket.matches);
      final existingMatch = updatedMatches[matchIndex];
      updatedMatches[matchIndex] = BracketMatch(
        id: existingMatch.id,
        homeTeamId: homeTeamId,
        awayTeamId: awayTeamId,
        sourceMatchHomeId: existingMatch.sourceMatchHomeId,
        sourceMatchAwayId: existingMatch.sourceMatchAwayId,
        status: existingMatch.status,
      );

      final updatedModel = BracketModel.fromEntity(
        Bracket(
          id: bracket.id,
          competitionId: bracket.competitionId,
          targetPhase: bracket.targetPhase,
          matches: updatedMatches,
          status: bracket.status,
        ),
      );

      await localDataSource.updateBracket(updatedModel);
      return const Right(null);
    } on StorageException catch (e) {
      return Left(StorageFailure(e.message));
    } catch (e) {
      return Left(BracketFailure(
        'Error al modificar el partido del bracket: ${e.toString()}',
      ));
    }
  }

  @override
  Future<Either<Failure, Bracket>> getBracketById(String bracketId) async {
    try {
      final model = await localDataSource.getBracketById(bracketId);
      return Right(model.toEntity());
    } on StorageException catch (e) {
      return Left(StorageFailure(e.message));
    } catch (e) {
      return Left(BracketFailure(
        'Error al obtener el bracket: ${e.toString()}',
      ));
    }
  }

  @override
  Future<Either<Failure, List<Bracket>>> getBracketsByCompetition(
    String competitionId,
  ) async {
    try {
      final models =
          await localDataSource.getBracketsByCompetition(competitionId);
      return Right(models.map((m) => m.toEntity()).toList());
    } on StorageException catch (e) {
      return Left(StorageFailure(e.message));
    } catch (e) {
      return Left(BracketFailure(
        'Error al obtener los brackets: ${e.toString()}',
      ));
    }
  }

  /// Generates bracket matches from a list of completed matches.
  ///
  /// Verifies all matches are finished, determines winners, and pairs
  /// them sequentially to create the bracket.
  Either<Failure, Bracket> _generateFromMatches(
    String competitionId,
    PhaseType targetPhase,
    List<Match> previousPhaseMatches,
  ) {
    if (previousPhaseMatches.isEmpty) {
      return const Left(BracketFailure(
        'No hay partidos en la fase anterior',
      ));
    }

    // Verify all matches have confirmed results
    final unfinishedMatches = previousPhaseMatches
        .where((m) => m.status != MatchStatus.finished || m.result == null)
        .toList();

    if (unfinishedMatches.isNotEmpty) {
      final matchIds = unfinishedMatches.map((m) => m.id).join(', ');
      return Left(BracketFailure(
        'Los siguientes partidos no tienen resultado confirmado: $matchIds',
      ));
    }

    // Determine winners from each match
    final bracketMatches = <BracketMatch>[];

    // Pair matches sequentially: match[0] winner vs match[1] winner, etc.
    for (int i = 0; i < previousPhaseMatches.length - 1; i += 2) {
      final homeSourceMatch = previousPhaseMatches[i];
      final awaySourceMatch = previousPhaseMatches[i + 1];

      final homeWinnerId = _getWinnerId(homeSourceMatch);
      final awayWinnerId = _getWinnerId(awaySourceMatch);

      bracketMatches.add(BracketMatch(
        id: uuid.v4(),
        homeTeamId: homeWinnerId,
        awayTeamId: awayWinnerId,
        sourceMatchHomeId: homeSourceMatch.id,
        sourceMatchAwayId: awaySourceMatch.id,
        status: BracketMatchStatus.pending,
      ));
    }

    // Handle odd number of matches (last match winner gets a bye — unlikely
    // in official tournaments but handled for robustness)
    if (previousPhaseMatches.length.isOdd) {
      final lastMatch = previousPhaseMatches.last;
      final winnerId = _getWinnerId(lastMatch);

      bracketMatches.add(BracketMatch(
        id: uuid.v4(),
        homeTeamId: winnerId,
        awayTeamId: null,
        sourceMatchHomeId: lastMatch.id,
        sourceMatchAwayId: '',
        status: BracketMatchStatus.pending,
      ));
    }

    final bracket = Bracket(
      id: uuid.v4(),
      competitionId: competitionId,
      targetPhase: targetPhase,
      matches: bracketMatches,
      status: BracketStatus.generated,
    );

    // Persist the generated bracket
    _saveBracket(bracket);

    return Right(bracket);
  }

  /// Determines the winner of a finished match.
  ///
  /// If the match went to penalties, uses the penalty winner.
  /// Otherwise, compares full-time scores.
  String? _getWinnerId(Match match) {
    final result = match.result;
    if (result == null) return null;

    // If penalties decided the match, use penalty winner
    if (result.penalties != null) {
      return result.penalties!.winnerId;
    }

    // Compare full-time scores
    if (result.homeFullTime > result.awayFullTime) {
      return match.homeTeam.id;
    } else if (result.awayFullTime > result.homeFullTime) {
      return match.awayTeam.id;
    }

    // Draw at full time without penalties — shouldn't happen in knockout
    // but return home team as fallback (admin can modify)
    return match.homeTeam.id;
  }

  /// Persists a bracket asynchronously (fire-and-forget from the
  /// synchronous generation logic).
  Future<void> _saveBracket(Bracket bracket) async {
    try {
      final model = BracketModel.fromEntity(bracket);
      await localDataSource.saveBracket(model);
    } catch (_) {
      // Persistence failure is non-critical during generation;
      // the bracket is returned to the caller regardless.
    }
  }

  /// Returns the previous phase in the tournament sequence.
  ///
  /// Returns null if there is no previous phase (e.g., groups).
  PhaseType? _getPreviousPhase(PhaseType targetPhase) {
    switch (targetPhase) {
      case PhaseType.roundOf16:
        return PhaseType.groups;
      case PhaseType.quarterFinals:
        return PhaseType.roundOf16;
      case PhaseType.semiFinals:
        return PhaseType.quarterFinals;
      case PhaseType.final_:
        return PhaseType.semiFinals;
      case PhaseType.groups:
        return null;
    }
  }

  /// Constructs a phase ID from competition ID and phase type.
  ///
  /// This follows the convention used in the match module where
  /// phase IDs are composed of the competition ID and phase type.
  String _getPhaseId(String competitionId, PhaseType phase) {
    return '${competitionId}_${phase.name}';
  }
}

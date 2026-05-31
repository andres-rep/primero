import 'dart:async';

import 'package:dartz/dartz.dart';

import 'package:app_polla/core/error/failures.dart';
import 'package:app_polla/features/bracket/domain/entities/bracket.dart';
import 'package:app_polla/features/bracket/domain/usecases/generate_bracket.dart';
import 'package:app_polla/features/competition/domain/entities/phase.dart';
import 'package:app_polla/features/match/domain/entities/match.dart';
import 'package:app_polla/features/match/domain/repositories/match_repository.dart';

/// Event emitted by [BracketAutoGenerator] when a bracket is generated
/// and ready for admin approval.
class BracketReadyForApproval {
  final Bracket bracket;
  final String competitionId;
  final PhaseType targetPhase;

  const BracketReadyForApproval({
    required this.bracket,
    required this.competitionId,
    required this.targetPhase,
  });
}

/// Service that integrates bracket generation with match completion.
///
/// Responsibilities:
/// 1. Checks if all matches in a phase have status == finished.
/// 2. If yes, calls [GenerateBracket] for the next phase.
/// 3. Emits a [BracketReadyForApproval] event that the admin can react to.
///
/// Requirements: 9.1, 9.2
class BracketAutoGenerator {
  final GenerateBracket generateBracket;
  final MatchRepository matchRepository;

  final StreamController<BracketReadyForApproval> _eventController =
      StreamController<BracketReadyForApproval>.broadcast();

  /// Stream of events emitted when a bracket is generated and ready
  /// for admin approval.
  Stream<BracketReadyForApproval> get onBracketReady =>
      _eventController.stream;

  BracketAutoGenerator({
    required this.generateBracket,
    required this.matchRepository,
  });

  /// Checks if all matches in the given [phaseId] are finished.
  ///
  /// Returns `true` if every match in the phase has
  /// [MatchStatus.finished] status, `false` otherwise.
  Future<Either<Failure, bool>> areAllMatchesFinished(String phaseId) async {
    final matchesResult = await matchRepository.getMatchesByPhase(phaseId);

    return matchesResult.fold(
      (failure) => Left(failure),
      (matches) {
        if (matches.isEmpty) {
          return const Right(false);
        }

        final allFinished =
            matches.every((match) => match.status == MatchStatus.finished);
        return Right(allFinished);
      },
    );
  }

  /// Called when a match completes. Checks if the entire phase is done
  /// and, if so, triggers bracket generation for the next phase.
  ///
  /// Parameters:
  /// - [competitionId]: The competition the match belongs to.
  /// - [phaseId]: The phase ID of the completed match.
  /// - [currentPhase]: The [PhaseType] of the current phase.
  ///
  /// Returns the generated [Bracket] on success, or a [Failure] if
  /// generation cannot proceed (e.g., not all matches finished, no
  /// next phase available).
  ///
  /// Requirements: 9.1, 9.2
  Future<Either<Failure, Bracket>> onMatchCompleted({
    required String competitionId,
    required String phaseId,
    required PhaseType currentPhase,
  }) async {
    // 1. Check if all matches in the phase are finished
    final allFinishedResult = await areAllMatchesFinished(phaseId);

    return allFinishedResult.fold(
      (failure) => Left(failure),
      (allFinished) async {
        if (!allFinished) {
          return const Left(BracketGenerationFailure(
            'No todos los partidos de la fase han finalizado',
          ));
        }

        // 2. Determine the next phase
        final nextPhase = _getNextPhase(currentPhase);
        if (nextPhase == null) {
          return const Left(BracketGenerationFailure(
            'No hay siguiente fase disponible (la competición ha terminado)',
          ));
        }

        // 3. Generate bracket for the next phase
        final bracketResult = await generateBracket(
          GenerateBracketParams(
            competitionId: competitionId,
            targetPhase: nextPhase,
          ),
        );

        // 4. Emit event for admin notification
        bracketResult.fold(
          (_) {},
          (bracket) {
            _eventController.add(BracketReadyForApproval(
              bracket: bracket,
              competitionId: competitionId,
              targetPhase: nextPhase,
            ));
          },
        );

        return bracketResult;
      },
    );
  }

  /// Returns the next phase in the tournament sequence.
  ///
  /// Returns null if there is no next phase (e.g., final).
  PhaseType? _getNextPhase(PhaseType currentPhase) {
    switch (currentPhase) {
      case PhaseType.groups:
        return PhaseType.roundOf16;
      case PhaseType.roundOf16:
        return PhaseType.quarterFinals;
      case PhaseType.quarterFinals:
        return PhaseType.semiFinals;
      case PhaseType.semiFinals:
        return PhaseType.final_;
      case PhaseType.final_:
        return null;
    }
  }

  /// Disposes the internal stream controller.
  void dispose() {
    _eventController.close();
  }
}

/// Failure specific to automatic bracket generation.
class BracketGenerationFailure extends Failure {
  const BracketGenerationFailure(super.message);
}

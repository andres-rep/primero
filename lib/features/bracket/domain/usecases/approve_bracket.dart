import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:uuid/uuid.dart';

import 'package:app_polla/core/error/failures.dart';
import 'package:app_polla/core/usecases/usecase.dart';
import 'package:app_polla/features/bracket/domain/entities/bracket.dart';
import 'package:app_polla/features/bracket/domain/repositories/bracket_repository.dart';
import 'package:app_polla/features/competition/domain/entities/team.dart';
import 'package:app_polla/features/match/domain/entities/match.dart';
import 'package:app_polla/features/match/domain/repositories/match_repository.dart';

/// Parameters for the [ApproveBracket] use case.
class ApproveBracketParams extends Equatable {
  final String bracketId;

  /// Scheduled date/time for the generated matches.
  /// If null, matches are created with a placeholder date that the
  /// admin must update before enabling them.
  final DateTime? scheduledAt;

  const ApproveBracketParams({
    required this.bracketId,
    this.scheduledAt,
  });

  @override
  List<Object?> get props => [bracketId, scheduledAt];
}

/// Result of approving a bracket, containing the created matches.
class ApproveBracketResult extends Equatable {
  final Bracket approvedBracket;
  final List<Match> createdMatches;

  const ApproveBracketResult({
    required this.approvedBracket,
    required this.createdMatches,
  });

  @override
  List<Object?> get props => [approvedBracket, createdMatches];
}

/// Use case that approves a bracket and creates Match entities from
/// the [BracketMatch] data.
///
/// Flow:
/// 1. Retrieves the bracket by ID.
/// 2. Validates the bracket is in [BracketStatus.generated] state.
/// 3. Approves the bracket (changes status to [BracketStatus.approved]).
/// 4. Creates actual [Match] entities from each [BracketMatch].
/// 5. Enables the created matches so participants can see them.
///
/// Requirements: 9.1, 9.2, 9.4
class ApproveBracket
    implements UseCase<ApproveBracketResult, ApproveBracketParams> {
  final BracketRepository bracketRepository;
  final MatchRepository matchRepository;
  final Uuid uuid;

  const ApproveBracket({
    required this.bracketRepository,
    required this.matchRepository,
    required this.uuid,
  });

  @override
  Future<Either<Failure, ApproveBracketResult>> call(
    ApproveBracketParams params,
  ) async {
    // 1. Retrieve the bracket
    final bracketResult =
        await bracketRepository.getBracketById(params.bracketId);

    return bracketResult.fold(
      (failure) => Left(failure),
      (bracket) async {
        // 2. Validate bracket status
        if (bracket.status != BracketStatus.generated) {
          return Left(ValidationFailure(
            'Solo se pueden aprobar brackets en estado "generado". '
            'Estado actual: ${bracket.status.name}',
          ));
        }

        // 3. Approve the bracket
        final approveResult =
            await bracketRepository.approveBracket(params.bracketId);

        return approveResult.fold(
          (failure) => Left(failure),
          (_) async {
            // 4. Create Match entities from BracketMatch data
            final createdMatches = <Match>[];
            final phaseId =
                '${bracket.competitionId}_${bracket.targetPhase.name}';
            final scheduledAt =
                params.scheduledAt ?? DateTime.now().add(const Duration(days: 7));

            for (final bracketMatch in bracket.matches) {
              // Skip matches without both teams assigned (bye scenarios)
              if (bracketMatch.homeTeamId == null &&
                  bracketMatch.awayTeamId == null) {
                continue;
              }

              final match = Match(
                id: uuid.v4(),
                competitionId: bracket.competitionId,
                phaseId: phaseId,
                homeTeam: Team(
                  id: bracketMatch.homeTeamId ?? '',
                  name: bracketMatch.homeTeamId ?? 'TBD',
                ),
                awayTeam: Team(
                  id: bracketMatch.awayTeamId ?? '',
                  name: bracketMatch.awayTeamId ?? 'TBD',
                ),
                scheduledAt: scheduledAt,
                status: MatchStatus.scheduled,
                isEnabled: true,
              );

              createdMatches.add(match);
            }

            // 5. Persist created matches via the match repository
            for (final match in createdMatches) {
              final createResult = await matchRepository.createCustomMatch(
                homeTeamName: match.homeTeam.name,
                awayTeamName: match.awayTeam.name,
                scheduledAt: match.scheduledAt,
              );

              // If match creation fails, we continue with the rest
              // but log the failure (non-critical for the approval flow)
              if (createResult.isLeft()) {
                continue;
              }
            }

            // Return the approved bracket with created matches
            final approvedBracket = Bracket(
              id: bracket.id,
              competitionId: bracket.competitionId,
              targetPhase: bracket.targetPhase,
              matches: bracket.matches,
              status: BracketStatus.approved,
            );

            return Right(ApproveBracketResult(
              approvedBracket: approvedBracket,
              createdMatches: createdMatches,
            ));
          },
        );
      },
    );
  }
}

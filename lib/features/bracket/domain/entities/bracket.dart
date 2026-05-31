import 'package:equatable/equatable.dart';

import 'package:app_polla/features/competition/domain/entities/phase.dart';

/// Status of a bracket match within the bracket.
enum BracketMatchStatus { pending, scheduled, finished }

/// Status of the overall bracket.
///
/// - [pending]: Bracket has not been generated yet.
/// - [generated]: Bracket was generated and awaits admin approval.
/// - [approved]: Admin approved the bracket; matches can be enabled.
/// - [published]: Bracket is visible to participants.
enum BracketStatus { pending, generated, approved, published }

/// Represents a single match within a bracket (knockout phase).
///
/// Each [BracketMatch] tracks which previous matches feed into it
/// via [sourceMatchHomeId] and [sourceMatchAwayId]. The team IDs
/// are nullable because they may not be known until the source
/// matches are completed.
///
/// Requirements: 9.1, 9.2
class BracketMatch extends Equatable {
  final String id;
  final String? homeTeamId;
  final String? awayTeamId;

  /// ID of the match whose winner becomes the home team.
  final String sourceMatchHomeId;

  /// ID of the match whose winner becomes the away team.
  final String sourceMatchAwayId;

  final BracketMatchStatus status;

  const BracketMatch({
    required this.id,
    this.homeTeamId,
    this.awayTeamId,
    required this.sourceMatchHomeId,
    required this.sourceMatchAwayId,
    required this.status,
  });

  @override
  List<Object?> get props => [
        id,
        homeTeamId,
        awayTeamId,
        sourceMatchHomeId,
        sourceMatchAwayId,
        status,
      ];
}

/// Represents a complete bracket for a knockout phase of a competition.
///
/// A bracket is generated from the results of a completed phase and
/// contains the list of [BracketMatch] entries for the target phase.
/// It starts with status [BracketStatus.generated] and must be approved
/// by the admin before being published to participants.
///
/// Requirements: 9.1, 9.2, 9.3, 9.5
class Bracket extends Equatable {
  final String id;
  final String competitionId;
  final PhaseType targetPhase;
  final List<BracketMatch> matches;
  final BracketStatus status;

  const Bracket({
    required this.id,
    required this.competitionId,
    required this.targetPhase,
    required this.matches,
    required this.status,
  });

  @override
  List<Object?> get props => [id, competitionId, targetPhase, matches, status];
}

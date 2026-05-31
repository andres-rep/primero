import 'package:equatable/equatable.dart';

import 'package:app_polla/features/competition/domain/entities/team.dart';

/// Estados posibles de un partido.
///
/// Representa el ciclo de vida de un partido desde su programación
/// hasta su finalización o posposición.
enum MatchStatus { scheduled, live, halfTime, finished, postponed }

/// Resultado de una tanda de penales.
///
/// Solo se utiliza cuando un partido se define por penales
/// (Requirement 4.7, 4.8).
class PenaltyResult extends Equatable {
  final int homeScore;
  final int awayScore;
  final String winnerId;

  const PenaltyResult({
    required this.homeScore,
    required this.awayScore,
    required this.winnerId,
  });

  @override
  List<Object?> get props => [homeScore, awayScore, winnerId];
}

/// Resultado completo de un partido, incluyendo marcadores por tiempo,
/// tarjetas y penales opcionales.
///
/// Contiene la computed property `totalGoals` que suma los goles del
/// resultado final (Requirement 4.5, 6.4).
class MatchResult extends Equatable {
  final int homeFirstHalf;
  final int awayFirstHalf;
  final int homeSecondHalf;
  final int awaySecondHalf;
  final int homeFullTime;
  final int awayFullTime;
  final int yellowCards;
  final int redCards;
  final PenaltyResult? penalties;

  const MatchResult({
    required this.homeFirstHalf,
    required this.awayFirstHalf,
    required this.homeSecondHalf,
    required this.awaySecondHalf,
    required this.homeFullTime,
    required this.awayFullTime,
    required this.yellowCards,
    required this.redCards,
    this.penalties,
  });

  /// Total de goles del partido (suma de goles del resultado final).
  int get totalGoals => homeFullTime + awayFullTime;

  @override
  List<Object?> get props => [
        homeFirstHalf,
        awayFirstHalf,
        homeSecondHalf,
        awaySecondHalf,
        homeFullTime,
        awayFullTime,
        yellowCards,
        redCards,
        penalties,
      ];
}

/// Entidad de dominio que representa un partido de fútbol.
///
/// Un partido pertenece a una competición y fase específica, tiene
/// equipos local y visitante, y puede tener un resultado asociado
/// una vez finalizado (Requirements 2.1, 6.4).
class Match extends Equatable {
  final String id;
  final String competitionId;
  final String phaseId;
  final Team homeTeam;
  final Team awayTeam;
  final DateTime scheduledAt;
  final MatchStatus status;
  final MatchResult? result;
  final bool isEnabled;

  const Match({
    required this.id,
    required this.competitionId,
    required this.phaseId,
    required this.homeTeam,
    required this.awayTeam,
    required this.scheduledAt,
    required this.status,
    this.result,
    required this.isEnabled,
  });

  @override
  List<Object?> get props => [
        id,
        competitionId,
        phaseId,
        homeTeam,
        awayTeam,
        scheduledAt,
        status,
        result,
        isEnabled,
      ];
}

import 'package:equatable/equatable.dart';

/// Desglose de puntos obtenidos por un participante en un partido específico.
///
/// Cada campo representa los puntos otorgados por una categoría de predicción.
/// El total es la suma de todas las categorías y siempre es >= 0
/// (Requirements 4.2, 4.3, 4.4, 4.5, 4.6, 4.7, 4.8, 4.9).
class MatchScore extends Equatable {
  final String matchId;
  final int firstHalfPoints; // max 3
  final int secondHalfPoints; // max 3
  final int finalResultPoints; // max 5
  final int totalGoalsPoints; // max 3
  final int yellowCardPoints; // max 2
  final int redCardPoints; // max 2
  final int penaltyPoints; // max 5
  final int total;

  const MatchScore({
    required this.matchId,
    required this.firstHalfPoints,
    required this.secondHalfPoints,
    required this.finalResultPoints,
    required this.totalGoalsPoints,
    required this.yellowCardPoints,
    required this.redCardPoints,
    required this.penaltyPoints,
    required this.total,
  });

  @override
  List<Object?> get props => [
        matchId,
        firstHalfPoints,
        secondHalfPoints,
        finalResultPoints,
        totalGoalsPoints,
        yellowCardPoints,
        redCardPoints,
        penaltyPoints,
        total,
      ];
}

/// Puntaje acumulado de un participante en una polla.
///
/// Incluye el puntaje total, contadores de desempate y el desglose
/// por partido para visualización detallada (Requirements 4.9, 4.10).
class ParticipantScore extends Equatable {
  final String participantId;
  final String pollaId;
  final int totalPoints;
  final int exactFinalResults;
  final int exactFirstHalfResults;
  final List<MatchScore> matchScores;

  const ParticipantScore({
    required this.participantId,
    required this.pollaId,
    required this.totalPoints,
    required this.exactFinalResults,
    required this.exactFirstHalfResults,
    required this.matchScores,
  });

  @override
  List<Object?> get props => [
        participantId,
        pollaId,
        totalPoints,
        exactFinalResults,
        exactFirstHalfResults,
        matchScores,
      ];
}

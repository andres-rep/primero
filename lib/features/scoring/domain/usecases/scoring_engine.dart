import 'package:app_polla/features/match/domain/entities/match.dart';
import 'package:app_polla/features/prediction/domain/entities/prediction.dart';
import 'package:app_polla/features/scoring/domain/entities/score.dart';

/// Motor de puntuación puro que calcula los puntos de un participante
/// para un partido dado, comparando su predicción con el resultado real.
///
/// La lógica es independiente del origen del marcador (API o manual),
/// garantizando que el cálculo es idéntico en ambos modos
/// (Requirements 4.2-4.9, 6.13).
class ScoringEngine {
  /// Puntos por acertar el marcador exacto del primer tiempo.
  static const int firstHalfExact = 3;

  /// Puntos por acertar el marcador exacto del segundo tiempo.
  static const int secondHalfExact = 3;

  /// Puntos por acertar el resultado final exacto.
  static const int finalResultExact = 5;

  /// Puntos por acertar el total de goles del partido.
  static const int totalGoalsExact = 3;

  /// Puntos por acertar el número exacto de tarjetas amarillas.
  static const int yellowCardsExact = 2;

  /// Puntos por acertar el número exacto de tarjetas rojas.
  static const int redCardsExact = 2;

  /// Puntos por acertar el ganador de la tanda de penales.
  static const int penaltyWinnerCorrect = 5;

  /// Calcula el puntaje de un partido comparando la predicción con el resultado.
  ///
  /// - Si un campo de la predicción es null, se otorgan 0 puntos en esa categoría.
  /// - Si el partido no tiene penales, la categoría de penales se ignora (0 puntos).
  /// - El total siempre es >= 0.
  MatchScore calculateMatchScore(
    PredictionData prediction,
    MatchResult result,
    String matchId,
  ) {
    final firstHalfPoints = _calculateFirstHalfPoints(prediction, result);
    final secondHalfPoints = _calculateSecondHalfPoints(prediction, result);
    final finalResultPoints = _calculateFinalResultPoints(prediction, result);
    final totalGoalsPoints = _calculateTotalGoalsPoints(prediction, result);
    final yellowCardPoints = _calculateYellowCardPoints(prediction, result);
    final redCardPoints = _calculateRedCardPoints(prediction, result);
    final penaltyPoints = _calculatePenaltyPoints(prediction, result);

    final total = firstHalfPoints +
        secondHalfPoints +
        finalResultPoints +
        totalGoalsPoints +
        yellowCardPoints +
        redCardPoints +
        penaltyPoints;

    return MatchScore(
      matchId: matchId,
      firstHalfPoints: firstHalfPoints,
      secondHalfPoints: secondHalfPoints,
      finalResultPoints: finalResultPoints,
      totalGoalsPoints: totalGoalsPoints,
      yellowCardPoints: yellowCardPoints,
      redCardPoints: redCardPoints,
      penaltyPoints: penaltyPoints,
      total: total,
    );
  }

  /// Primer tiempo: 3 pts si ambos marcadores (local y visitante) coinciden.
  int _calculateFirstHalfPoints(PredictionData prediction, MatchResult result) {
    if (prediction.homeFirstHalf == null || prediction.awayFirstHalf == null) {
      return 0;
    }
    if (prediction.homeFirstHalf == result.homeFirstHalf &&
        prediction.awayFirstHalf == result.awayFirstHalf) {
      return firstHalfExact;
    }
    return 0;
  }

  /// Segundo tiempo: 3 pts si ambos marcadores (local y visitante) coinciden.
  int _calculateSecondHalfPoints(
      PredictionData prediction, MatchResult result) {
    if (prediction.homeSecondHalf == null ||
        prediction.awaySecondHalf == null) {
      return 0;
    }
    if (prediction.homeSecondHalf == result.homeSecondHalf &&
        prediction.awaySecondHalf == result.awaySecondHalf) {
      return secondHalfExact;
    }
    return 0;
  }

  /// Resultado final: 5 pts si ambos marcadores del tiempo completo coinciden.
  int _calculateFinalResultPoints(
      PredictionData prediction, MatchResult result) {
    if (prediction.homeFullTime == null || prediction.awayFullTime == null) {
      return 0;
    }
    if (prediction.homeFullTime == result.homeFullTime &&
        prediction.awayFullTime == result.awayFullTime) {
      return finalResultExact;
    }
    return 0;
  }

  /// Total de goles: 3 pts si el total predicho coincide con el real.
  int _calculateTotalGoalsPoints(
      PredictionData prediction, MatchResult result) {
    if (prediction.totalGoals == null) {
      return 0;
    }
    if (prediction.totalGoals == result.totalGoals) {
      return totalGoalsExact;
    }
    return 0;
  }

  /// Tarjetas amarillas: 2 pts si el número predicho coincide exactamente.
  int _calculateYellowCardPoints(
      PredictionData prediction, MatchResult result) {
    if (prediction.yellowCards == null) {
      return 0;
    }
    if (prediction.yellowCards == result.yellowCards) {
      return yellowCardsExact;
    }
    return 0;
  }

  /// Tarjetas rojas: 2 pts si el número predicho coincide exactamente.
  int _calculateRedCardPoints(PredictionData prediction, MatchResult result) {
    if (prediction.redCards == null) {
      return 0;
    }
    if (prediction.redCards == result.redCards) {
      return redCardsExact;
    }
    return 0;
  }

  /// Penales: 5 pts si hay penales Y el ganador predicho coincide.
  /// Si no hay penales en el resultado, se ignora (0 pts, no se descuenta).
  int _calculatePenaltyPoints(PredictionData prediction, MatchResult result) {
    if (result.penalties == null) {
      return 0;
    }
    if (prediction.penaltyWinnerId == null) {
      return 0;
    }
    if (prediction.penaltyWinnerId == result.penalties!.winnerId) {
      return penaltyWinnerCorrect;
    }
    return 0;
  }
}

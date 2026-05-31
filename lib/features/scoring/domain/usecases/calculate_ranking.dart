import '../entities/score.dart';

/// Caso de uso que calcula el ranking de participantes en una polla.
///
/// Ordena la lista de [ParticipantScore] aplicando desempate multi-criterio:
/// 1. Puntaje total (descendente)
/// 2. Resultados finales exactos acertados (descendente)
/// 3. Predicciones de primer tiempo exactas acertadas (descendente)
///
/// (Requirements 4.10)
class CalculateRanking {
  /// Retorna una nueva lista ordenada según los criterios de desempate.
  ///
  /// No modifica la lista original. Si todos los criterios son iguales,
  /// se preserva el orden relativo original (stable sort).
  List<ParticipantScore> call(List<ParticipantScore> scores) {
    final sorted = List<ParticipantScore>.from(scores);
    sorted.sort(_compare);
    return sorted;
  }

  /// Comparador multi-criterio para ordenamiento descendente.
  ///
  /// Retorna negativo si [a] debe ir antes que [b] (mayor ranking).
  int _compare(ParticipantScore a, ParticipantScore b) {
    // Primary: totalPoints (descending)
    final pointsComparison = b.totalPoints.compareTo(a.totalPoints);
    if (pointsComparison != 0) return pointsComparison;

    // Secondary tiebreaker: exactFinalResults (descending)
    final finalResultsComparison =
        b.exactFinalResults.compareTo(a.exactFinalResults);
    if (finalResultsComparison != 0) return finalResultsComparison;

    // Tertiary tiebreaker: exactFirstHalfResults (descending)
    return b.exactFirstHalfResults.compareTo(a.exactFirstHalfResults);
  }
}

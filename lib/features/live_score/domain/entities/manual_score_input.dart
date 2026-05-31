import 'package:equatable/equatable.dart';

import 'package:app_polla/features/match/domain/entities/match.dart';

/// Representa un marcador ingresado manualmente por el administrador de la polla.
///
/// Se utiliza cuando el modo de ingreso de marcadores es [ScoreInputMode.manual].
/// El administrador ingresa los datos del partido incluyendo marcadores por tiempo,
/// tarjetas y penales opcionales (Requirements 6.1, 6.4, 6.9).
class ManualScoreInput extends Equatable {
  /// Identificador del partido al que corresponde este marcador.
  final String matchId;

  /// Identificador del administrador que ingresa el marcador.
  final String adminId;

  /// Goles del equipo local en el primer tiempo.
  final int homeFirstHalf;

  /// Goles del equipo visitante en el primer tiempo.
  final int awayFirstHalf;

  /// Goles del equipo local en el segundo tiempo.
  final int homeSecondHalf;

  /// Goles del equipo visitante en el segundo tiempo.
  final int awaySecondHalf;

  /// Número total de tarjetas amarillas en el partido.
  final int yellowCards;

  /// Número total de tarjetas rojas en el partido.
  final int redCards;

  /// Resultado de la tanda de penales, si aplica.
  final PenaltyResult? penalties;

  /// Indica si este marcador corresponde al resultado final del partido.
  final bool isFinalResult;

  /// Momento en que el administrador envió este marcador.
  final DateTime submittedAt;

  const ManualScoreInput({
    required this.matchId,
    required this.adminId,
    required this.homeFirstHalf,
    required this.awayFirstHalf,
    required this.homeSecondHalf,
    required this.awaySecondHalf,
    required this.yellowCards,
    required this.redCards,
    this.penalties,
    required this.isFinalResult,
    required this.submittedAt,
  });

  @override
  List<Object?> get props => [
        matchId,
        adminId,
        homeFirstHalf,
        awayFirstHalf,
        homeSecondHalf,
        awaySecondHalf,
        yellowCards,
        redCards,
        penalties,
        isFinalResult,
        submittedAt,
      ];
}

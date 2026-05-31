import 'package:equatable/equatable.dart';

/// Estados de bloqueo de una predicción.
///
/// Representa el ciclo de vida del bloqueo de una predicción
/// desde que está desbloqueada hasta el bloqueo definitivo.
/// Las transiciones son monotónicas excepto el desbloqueo de entretiempo
/// (Requirements 7.1, 7.2, 7.3).
enum LockStatus { unlocked, lockedFirstHalf, unlockedHalfTime, lockedDefinitive }

/// Datos de una predicción para un partido específico.
///
/// Contiene los valores predichos por el participante para cada
/// criterio de puntuación. Todos los campos son opcionales ya que
/// el participante puede llenar parcialmente la predicción
/// (Requirements 4.1, 4.2-4.8).
class PredictionData extends Equatable {
  final int? homeFirstHalf;
  final int? awayFirstHalf;
  final int? homeSecondHalf;
  final int? awaySecondHalf;
  final int? homeFullTime;
  final int? awayFullTime;
  final int? totalGoals;
  final int? yellowCards;
  final int? redCards;
  final String? penaltyWinnerId;

  const PredictionData({
    this.homeFirstHalf,
    this.awayFirstHalf,
    this.homeSecondHalf,
    this.awaySecondHalf,
    this.homeFullTime,
    this.awayFullTime,
    this.totalGoals,
    this.yellowCards,
    this.redCards,
    this.penaltyWinnerId,
  });

  @override
  List<Object?> get props => [
        homeFirstHalf,
        awayFirstHalf,
        homeSecondHalf,
        awaySecondHalf,
        homeFullTime,
        awayFullTime,
        totalGoals,
        yellowCards,
        redCards,
        penaltyWinnerId,
      ];
}

/// Entidad de dominio que representa una predicción de un participante
/// para un partido dentro de una polla.
///
/// Una predicción pertenece a un participante, un partido y una polla
/// específica. Contiene los datos predichos y el estado de bloqueo
/// actual (Requirements 4.1, 7.1).
class Prediction extends Equatable {
  final String id;
  final String participantId;
  final String matchId;
  final String pollaId;
  final PredictionData data;
  final LockStatus lockStatus;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Prediction({
    required this.id,
    required this.participantId,
    required this.matchId,
    required this.pollaId,
    required this.data,
    required this.lockStatus,
    required this.createdAt,
    required this.updatedAt,
  });

  @override
  List<Object?> get props => [
        id,
        participantId,
        matchId,
        pollaId,
        data,
        lockStatus,
        createdAt,
        updatedAt,
      ];
}

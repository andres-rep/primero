import 'package:equatable/equatable.dart';

import 'package:app_polla/features/match/domain/entities/match.dart';

/// Representa una actualización en tiempo real del estado de un partido.
///
/// Se emite tanto en modo automático (desde API-Football) como en modo manual
/// (cuando el administrador ingresa un marcador). Contiene el estado actual
/// del partido, marcador parcial y minuto de juego (Requirements 6.1, 6.4, 6.9).
class MatchUpdate extends Equatable {
  /// Identificador del partido actualizado.
  final String matchId;

  /// Estado actual del partido (scheduled, live, halfTime, finished, postponed).
  final MatchStatus status;

  /// Marcador actual del equipo local (null si aún no hay datos).
  final int? homeScore;

  /// Marcador actual del equipo visitante (null si aún no hay datos).
  final int? awayScore;

  /// Minuto de juego actual (null si el partido no está en curso).
  final int? minute;

  /// Momento en que se recibió esta actualización.
  final DateTime updatedAt;

  const MatchUpdate({
    required this.matchId,
    required this.status,
    this.homeScore,
    this.awayScore,
    this.minute,
    required this.updatedAt,
  });

  @override
  List<Object?> get props => [
        matchId,
        status,
        homeScore,
        awayScore,
        minute,
        updatedAt,
      ];
}

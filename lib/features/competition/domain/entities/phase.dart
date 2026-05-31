import 'package:equatable/equatable.dart';

/// Tipos de fase dentro de una competición (Requirement 2.2).
///
/// Representan las etapas secuenciales de un torneo de fútbol:
/// fase de grupos → octavos → cuartos → semifinales → final.
enum PhaseType {
  groups,
  roundOf16,
  quarterFinals,
  semiFinals,
  final_,
}

/// Entidad de dominio que representa una fase dentro de una competición.
///
/// Cada fase tiene un orden secuencial y contiene una lista de partidos.
/// Las fases se muestran a los participantes solo si contienen al menos
/// un partido habilitado (Requirement 2.2, 2.4).
class Phase extends Equatable {
  final String id;
  final String name;
  final PhaseType type;
  final int order;

  const Phase({
    required this.id,
    required this.name,
    required this.type,
    required this.order,
  });

  @override
  List<Object?> get props => [id, name, type, order];
}

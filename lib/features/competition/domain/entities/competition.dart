import 'package:equatable/equatable.dart';

import 'phase.dart';

/// Tipos de competición soportados por la aplicación.
///
/// Incluye las competiciones oficiales requeridas (Requirement 1.1)
/// y un tipo `custom` para partidos personalizados.
enum CompetitionType {
  worldCup,
  championsLeague,
  europaLeague,
  copaSudamericana,
  copaLibertadores,
  custom,
}

/// Entidad de dominio que representa una competición deportiva.
///
/// Una competición agrupa fases (grupos, eliminatorias) y tiene un rango
/// de fechas definido. Soporta tanto competiciones oficiales como
/// personalizadas (Requirement 1.1, 1.3).
class Competition extends Equatable {
  final String id;
  final String name;
  final CompetitionType type;
  final List<Phase> phases;
  final DateTime startDate;
  final DateTime endDate;

  const Competition({
    required this.id,
    required this.name,
    required this.type,
    required this.phases,
    required this.startDate,
    required this.endDate,
  });

  @override
  List<Object?> get props => [id, name, type, phases, startDate, endDate];
}

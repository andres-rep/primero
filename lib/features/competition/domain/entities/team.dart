import 'package:equatable/equatable.dart';

/// Entidad de dominio que representa un equipo de fútbol.
///
/// Utilizado tanto en competiciones oficiales (con logoUrl y countryCode)
/// como en partidos personalizados donde solo se requiere el nombre
/// (Requirement 1.1, 1.2).
class Team extends Equatable {
  final String id;
  final String name;
  final String? logoUrl;
  final String? countryCode;

  const Team({
    required this.id,
    required this.name,
    this.logoUrl,
    this.countryCode,
  });

  @override
  List<Object?> get props => [id, name, logoUrl, countryCode];
}

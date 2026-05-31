import 'package:equatable/equatable.dart';

/// Represents a participant registered in a polla.
class Participant extends Equatable {
  final String id;
  final String pollaId;
  final String name;
  final DateTime joinedAt;

  const Participant({
    required this.id,
    required this.pollaId,
    required this.name,
    required this.joinedAt,
  });

  @override
  List<Object?> get props => [id, pollaId, name, joinedAt];
}

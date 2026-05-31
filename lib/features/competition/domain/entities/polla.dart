import 'package:equatable/equatable.dart';

import '../../../live_score/domain/entities/score_input_mode.dart';
import 'participant.dart';

/// Represents a betting pool (polla) associated with a competition.
class Polla extends Equatable {
  final String id;
  final String name;
  final String competitionId;
  final String adminId;
  final int maxParticipants;
  final ScoreInputMode scoreInputMode;
  final DateTime createdAt;
  final List<Participant> participants;

  const Polla({
    required this.id,
    required this.name,
    required this.competitionId,
    required this.adminId,
    required this.maxParticipants,
    required this.scoreInputMode,
    required this.createdAt,
    this.participants = const [],
  });

  @override
  List<Object?> get props => [
        id,
        name,
        competitionId,
        adminId,
        maxParticipants,
        scoreInputMode,
        createdAt,
        participants,
      ];
}

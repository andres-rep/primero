import 'package:hive/hive.dart';

import '../../domain/entities/score.dart';

/// Hive model for persisting [ParticipantScore] entities.
///
/// Uses a MANUAL type adapter with typeId: 3.
/// Stores the accumulated score data for ranking and display.
/// The matchScores list is stored as a nested list of MatchScoreModel.
class ScoreModel extends HiveObject {
  String participantId;
  String pollaId;
  int totalPoints;
  int exactFinalResults;
  int exactFirstHalfResults;
  List<MatchScoreModel> matchScores;

  ScoreModel({
    required this.participantId,
    required this.pollaId,
    required this.totalPoints,
    required this.exactFinalResults,
    required this.exactFirstHalfResults,
    required this.matchScores,
  });

  /// Converts this model to a domain [ParticipantScore] entity.
  ParticipantScore toEntity() => ParticipantScore(
        participantId: participantId,
        pollaId: pollaId,
        totalPoints: totalPoints,
        exactFinalResults: exactFinalResults,
        exactFirstHalfResults: exactFirstHalfResults,
        matchScores: matchScores.map((m) => m.toEntity()).toList(),
      );

  /// Creates a [ScoreModel] from a domain [ParticipantScore] entity.
  factory ScoreModel.fromEntity(ParticipantScore score) => ScoreModel(
        participantId: score.participantId,
        pollaId: score.pollaId,
        totalPoints: score.totalPoints,
        exactFinalResults: score.exactFinalResults,
        exactFirstHalfResults: score.exactFirstHalfResults,
        matchScores:
            score.matchScores.map((m) => MatchScoreModel.fromEntity(m)).toList(),
      );
}

/// Hive-compatible model for [MatchScore] entities.
///
/// Stored as part of [ScoreModel]'s matchScores list.
class MatchScoreModel {
  String matchId;
  int firstHalfPoints;
  int secondHalfPoints;
  int finalResultPoints;
  int totalGoalsPoints;
  int yellowCardPoints;
  int redCardPoints;
  int penaltyPoints;
  int total;

  MatchScoreModel({
    required this.matchId,
    required this.firstHalfPoints,
    required this.secondHalfPoints,
    required this.finalResultPoints,
    required this.totalGoalsPoints,
    required this.yellowCardPoints,
    required this.redCardPoints,
    required this.penaltyPoints,
    required this.total,
  });

  /// Converts this model to a domain [MatchScore] entity.
  MatchScore toEntity() => MatchScore(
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

  /// Creates a [MatchScoreModel] from a domain [MatchScore] entity.
  factory MatchScoreModel.fromEntity(MatchScore score) => MatchScoreModel(
        matchId: score.matchId,
        firstHalfPoints: score.firstHalfPoints,
        secondHalfPoints: score.secondHalfPoints,
        finalResultPoints: score.finalResultPoints,
        totalGoalsPoints: score.totalGoalsPoints,
        yellowCardPoints: score.yellowCardPoints,
        redCardPoints: score.redCardPoints,
        penaltyPoints: score.penaltyPoints,
        total: score.total,
      );
}

/// Manual Hive TypeAdapter for [MatchScoreModel].
///
/// TypeId: 10 (auxiliary adapter for nested data within ScoreModel).
class MatchScoreModelAdapter extends TypeAdapter<MatchScoreModel> {
  @override
  final int typeId = 10;

  @override
  MatchScoreModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{};
    for (int i = 0; i < numOfFields; i++) {
      fields[reader.readByte()] = reader.read();
    }
    return MatchScoreModel(
      matchId: fields[0] as String,
      firstHalfPoints: fields[1] as int,
      secondHalfPoints: fields[2] as int,
      finalResultPoints: fields[3] as int,
      totalGoalsPoints: fields[4] as int,
      yellowCardPoints: fields[5] as int,
      redCardPoints: fields[6] as int,
      penaltyPoints: fields[7] as int,
      total: fields[8] as int,
    );
  }

  @override
  void write(BinaryWriter writer, MatchScoreModel obj) {
    writer
      ..writeByte(9) // number of fields
      ..writeByte(0)
      ..write(obj.matchId)
      ..writeByte(1)
      ..write(obj.firstHalfPoints)
      ..writeByte(2)
      ..write(obj.secondHalfPoints)
      ..writeByte(3)
      ..write(obj.finalResultPoints)
      ..writeByte(4)
      ..write(obj.totalGoalsPoints)
      ..writeByte(5)
      ..write(obj.yellowCardPoints)
      ..writeByte(6)
      ..write(obj.redCardPoints)
      ..writeByte(7)
      ..write(obj.penaltyPoints)
      ..writeByte(8)
      ..write(obj.total);
  }
}

/// Manual Hive TypeAdapter for [ScoreModel].
///
/// TypeId: 3 (as defined in the design document).
class ScoreModelAdapter extends TypeAdapter<ScoreModel> {
  @override
  final int typeId = 3;

  @override
  ScoreModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{};
    for (int i = 0; i < numOfFields; i++) {
      fields[reader.readByte()] = reader.read();
    }
    return ScoreModel(
      participantId: fields[0] as String,
      pollaId: fields[1] as String,
      totalPoints: fields[2] as int,
      exactFinalResults: fields[3] as int,
      exactFirstHalfResults: fields[4] as int,
      matchScores: (fields[5] as List).cast<MatchScoreModel>(),
    );
  }

  @override
  void write(BinaryWriter writer, ScoreModel obj) {
    writer
      ..writeByte(6) // number of fields
      ..writeByte(0)
      ..write(obj.participantId)
      ..writeByte(1)
      ..write(obj.pollaId)
      ..writeByte(2)
      ..write(obj.totalPoints)
      ..writeByte(3)
      ..write(obj.exactFinalResults)
      ..writeByte(4)
      ..write(obj.exactFirstHalfResults)
      ..writeByte(5)
      ..write(obj.matchScores);
  }
}

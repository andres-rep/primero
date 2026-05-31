import 'package:hive/hive.dart';

import 'package:app_polla/features/live_score/domain/entities/manual_score_input.dart';
import 'package:app_polla/features/match/domain/entities/match.dart';

/// Hive model for persisting [ManualScoreInput] entities.
///
/// Uses a MANUAL type adapter with typeId: 9 (as defined in the design document).
/// Stored in the `manual_scores` Hive box.
class ManualScoreModel extends HiveObject {
  String matchId;
  String adminId;
  int homeFirstHalf;
  int awayFirstHalf;
  int homeSecondHalf;
  int awaySecondHalf;
  int yellowCards;
  int redCards;
  int? penaltyHomeScore;
  int? penaltyAwayScore;
  String? penaltyWinnerId;
  bool isFinalResult;
  DateTime submittedAt;

  ManualScoreModel({
    required this.matchId,
    required this.adminId,
    required this.homeFirstHalf,
    required this.awayFirstHalf,
    required this.homeSecondHalf,
    required this.awaySecondHalf,
    required this.yellowCards,
    required this.redCards,
    this.penaltyHomeScore,
    this.penaltyAwayScore,
    this.penaltyWinnerId,
    required this.isFinalResult,
    required this.submittedAt,
  });

  /// Converts this model to a domain [ManualScoreInput] entity.
  ManualScoreInput toEntity() => ManualScoreInput(
        matchId: matchId,
        adminId: adminId,
        homeFirstHalf: homeFirstHalf,
        awayFirstHalf: awayFirstHalf,
        homeSecondHalf: homeSecondHalf,
        awaySecondHalf: awaySecondHalf,
        yellowCards: yellowCards,
        redCards: redCards,
        penalties: penaltyWinnerId != null
            ? PenaltyResult(
                homeScore: penaltyHomeScore ?? 0,
                awayScore: penaltyAwayScore ?? 0,
                winnerId: penaltyWinnerId!,
              )
            : null,
        isFinalResult: isFinalResult,
        submittedAt: submittedAt,
      );

  /// Creates a [ManualScoreModel] from a domain [ManualScoreInput] entity.
  factory ManualScoreModel.fromEntity(ManualScoreInput input) =>
      ManualScoreModel(
        matchId: input.matchId,
        adminId: input.adminId,
        homeFirstHalf: input.homeFirstHalf,
        awayFirstHalf: input.awayFirstHalf,
        homeSecondHalf: input.homeSecondHalf,
        awaySecondHalf: input.awaySecondHalf,
        yellowCards: input.yellowCards,
        redCards: input.redCards,
        penaltyHomeScore: input.penalties?.homeScore,
        penaltyAwayScore: input.penalties?.awayScore,
        penaltyWinnerId: input.penalties?.winnerId,
        isFinalResult: input.isFinalResult,
        submittedAt: input.submittedAt,
      );
}

/// Manual Hive TypeAdapter for [ManualScoreModel].
///
/// TypeId: 9 (as defined in the design document for `manual_scores` box).
class ManualScoreModelAdapter extends TypeAdapter<ManualScoreModel> {
  @override
  final int typeId = 9;

  @override
  ManualScoreModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{};
    for (int i = 0; i < numOfFields; i++) {
      fields[reader.readByte()] = reader.read();
    }
    return ManualScoreModel(
      matchId: fields[0] as String,
      adminId: fields[1] as String,
      homeFirstHalf: fields[2] as int,
      awayFirstHalf: fields[3] as int,
      homeSecondHalf: fields[4] as int,
      awaySecondHalf: fields[5] as int,
      yellowCards: fields[6] as int,
      redCards: fields[7] as int,
      penaltyHomeScore: fields[8] as int?,
      penaltyAwayScore: fields[9] as int?,
      penaltyWinnerId: fields[10] as String?,
      isFinalResult: fields[11] as bool,
      submittedAt: fields[12] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, ManualScoreModel obj) {
    writer
      ..writeByte(13) // number of fields
      ..writeByte(0)
      ..write(obj.matchId)
      ..writeByte(1)
      ..write(obj.adminId)
      ..writeByte(2)
      ..write(obj.homeFirstHalf)
      ..writeByte(3)
      ..write(obj.awayFirstHalf)
      ..writeByte(4)
      ..write(obj.homeSecondHalf)
      ..writeByte(5)
      ..write(obj.awaySecondHalf)
      ..writeByte(6)
      ..write(obj.yellowCards)
      ..writeByte(7)
      ..write(obj.redCards)
      ..writeByte(8)
      ..write(obj.penaltyHomeScore)
      ..writeByte(9)
      ..write(obj.penaltyAwayScore)
      ..writeByte(10)
      ..write(obj.penaltyWinnerId)
      ..writeByte(11)
      ..write(obj.isFinalResult)
      ..writeByte(12)
      ..write(obj.submittedAt);
  }
}

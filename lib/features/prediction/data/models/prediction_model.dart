import 'package:hive/hive.dart';

import '../../domain/entities/prediction.dart';

/// Hive model for persisting [Prediction] entities.
///
/// Uses a MANUAL type adapter with typeId: 1.
/// Maps all fields from [PredictionData] plus [LockStatus] and timestamps.
///
/// Requirement 4.1: Stores all prediction categories.
/// Requirement 10.1: Persisted in encrypted Hive box (AES-256).
class PredictionModel extends HiveObject {
  String id;
  String participantId;
  String matchId;
  String pollaId;
  int? homeFirstHalf;
  int? awayFirstHalf;
  int? homeSecondHalf;
  int? awaySecondHalf;
  int? homeFullTime;
  int? awayFullTime;
  int? totalGoals;
  int? yellowCards;
  int? redCards;
  String? penaltyWinnerId;
  String lockStatus;
  DateTime createdAt;
  DateTime updatedAt;

  PredictionModel({
    required this.id,
    required this.participantId,
    required this.matchId,
    required this.pollaId,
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
    required this.lockStatus,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Converts this model to a domain [Prediction] entity.
  Prediction toEntity() => Prediction(
        id: id,
        participantId: participantId,
        matchId: matchId,
        pollaId: pollaId,
        data: PredictionData(
          homeFirstHalf: homeFirstHalf,
          awayFirstHalf: awayFirstHalf,
          homeSecondHalf: homeSecondHalf,
          awaySecondHalf: awaySecondHalf,
          homeFullTime: homeFullTime,
          awayFullTime: awayFullTime,
          totalGoals: totalGoals,
          yellowCards: yellowCards,
          redCards: redCards,
          penaltyWinnerId: penaltyWinnerId,
        ),
        lockStatus: _parseLockStatus(lockStatus),
        createdAt: createdAt,
        updatedAt: updatedAt,
      );

  /// Creates a [PredictionModel] from a domain [Prediction] entity.
  factory PredictionModel.fromEntity(Prediction prediction) => PredictionModel(
        id: prediction.id,
        participantId: prediction.participantId,
        matchId: prediction.matchId,
        pollaId: prediction.pollaId,
        homeFirstHalf: prediction.data.homeFirstHalf,
        awayFirstHalf: prediction.data.awayFirstHalf,
        homeSecondHalf: prediction.data.homeSecondHalf,
        awaySecondHalf: prediction.data.awaySecondHalf,
        homeFullTime: prediction.data.homeFullTime,
        awayFullTime: prediction.data.awayFullTime,
        totalGoals: prediction.data.totalGoals,
        yellowCards: prediction.data.yellowCards,
        redCards: prediction.data.redCards,
        penaltyWinnerId: prediction.data.penaltyWinnerId,
        lockStatus: _lockStatusToString(prediction.lockStatus),
        createdAt: prediction.createdAt,
        updatedAt: prediction.updatedAt,
      );

  static LockStatus _parseLockStatus(String value) {
    switch (value) {
      case 'unlocked':
        return LockStatus.unlocked;
      case 'lockedFirstHalf':
        return LockStatus.lockedFirstHalf;
      case 'unlockedHalfTime':
        return LockStatus.unlockedHalfTime;
      case 'lockedDefinitive':
        return LockStatus.lockedDefinitive;
      default:
        return LockStatus.unlocked;
    }
  }

  static String _lockStatusToString(LockStatus status) {
    switch (status) {
      case LockStatus.unlocked:
        return 'unlocked';
      case LockStatus.lockedFirstHalf:
        return 'lockedFirstHalf';
      case LockStatus.unlockedHalfTime:
        return 'unlockedHalfTime';
      case LockStatus.lockedDefinitive:
        return 'lockedDefinitive';
    }
  }
}

/// Manual Hive TypeAdapter for [PredictionModel].
///
/// TypeId: 1 (as defined in the design document — `predictions` box).
class PredictionModelAdapter extends TypeAdapter<PredictionModel> {
  @override
  final int typeId = 1;

  @override
  PredictionModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{};
    for (int i = 0; i < numOfFields; i++) {
      fields[reader.readByte()] = reader.read();
    }
    return PredictionModel(
      id: fields[0] as String,
      participantId: fields[1] as String,
      matchId: fields[2] as String,
      pollaId: fields[3] as String,
      homeFirstHalf: fields[4] as int?,
      awayFirstHalf: fields[5] as int?,
      homeSecondHalf: fields[6] as int?,
      awaySecondHalf: fields[7] as int?,
      homeFullTime: fields[8] as int?,
      awayFullTime: fields[9] as int?,
      totalGoals: fields[10] as int?,
      yellowCards: fields[11] as int?,
      redCards: fields[12] as int?,
      penaltyWinnerId: fields[13] as String?,
      lockStatus: fields[14] as String,
      createdAt: fields[15] as DateTime,
      updatedAt: fields[16] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, PredictionModel obj) {
    writer
      ..writeByte(17) // number of fields
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.participantId)
      ..writeByte(2)
      ..write(obj.matchId)
      ..writeByte(3)
      ..write(obj.pollaId)
      ..writeByte(4)
      ..write(obj.homeFirstHalf)
      ..writeByte(5)
      ..write(obj.awayFirstHalf)
      ..writeByte(6)
      ..write(obj.homeSecondHalf)
      ..writeByte(7)
      ..write(obj.awaySecondHalf)
      ..writeByte(8)
      ..write(obj.homeFullTime)
      ..writeByte(9)
      ..write(obj.awayFullTime)
      ..writeByte(10)
      ..write(obj.totalGoals)
      ..writeByte(11)
      ..write(obj.yellowCards)
      ..writeByte(12)
      ..write(obj.redCards)
      ..writeByte(13)
      ..write(obj.penaltyWinnerId)
      ..writeByte(14)
      ..write(obj.lockStatus)
      ..writeByte(15)
      ..write(obj.createdAt)
      ..writeByte(16)
      ..write(obj.updatedAt);
  }
}

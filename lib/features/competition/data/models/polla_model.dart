import 'package:hive/hive.dart';

import '../../domain/entities/polla.dart';
import '../../../live_score/domain/entities/score_input_mode.dart';

/// Hive model for persisting [Polla] entities.
///
/// Uses a MANUAL type adapter with typeId: 0.
/// Stores scoreInputMode as a string ('automatic' | 'manual').
class PollaModel extends HiveObject {
  String id;
  String name;
  String competitionId;
  String adminId;
  int maxParticipants;
  DateTime createdAt;
  String scoreInputMode;

  PollaModel({
    required this.id,
    required this.name,
    required this.competitionId,
    required this.adminId,
    required this.maxParticipants,
    required this.createdAt,
    required this.scoreInputMode,
  });

  /// Converts this model to a domain [Polla] entity.
  Polla toEntity() => Polla(
        id: id,
        name: name,
        competitionId: competitionId,
        adminId: adminId,
        maxParticipants: maxParticipants,
        scoreInputMode: scoreInputMode == 'automatic'
            ? ScoreInputMode.automatic
            : ScoreInputMode.manual,
        createdAt: createdAt,
      );

  /// Creates a [PollaModel] from a domain [Polla] entity.
  factory PollaModel.fromEntity(Polla polla) => PollaModel(
        id: polla.id,
        name: polla.name,
        competitionId: polla.competitionId,
        adminId: polla.adminId,
        maxParticipants: polla.maxParticipants,
        scoreInputMode: polla.scoreInputMode == ScoreInputMode.automatic
            ? 'automatic'
            : 'manual',
        createdAt: polla.createdAt,
      );
}

/// Manual Hive TypeAdapter for [PollaModel].
///
/// TypeId: 0 (as defined in the design document).
class PollaModelAdapter extends TypeAdapter<PollaModel> {
  @override
  final int typeId = 0;

  @override
  PollaModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{};
    for (int i = 0; i < numOfFields; i++) {
      fields[reader.readByte()] = reader.read();
    }
    return PollaModel(
      id: fields[0] as String,
      name: fields[1] as String,
      competitionId: fields[2] as String,
      adminId: fields[3] as String,
      maxParticipants: fields[4] as int,
      createdAt: fields[5] as DateTime,
      scoreInputMode: fields[6] as String,
    );
  }

  @override
  void write(BinaryWriter writer, PollaModel obj) {
    writer
      ..writeByte(7) // number of fields
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.competitionId)
      ..writeByte(3)
      ..write(obj.adminId)
      ..writeByte(4)
      ..write(obj.maxParticipants)
      ..writeByte(5)
      ..write(obj.createdAt)
      ..writeByte(6)
      ..write(obj.scoreInputMode);
  }
}

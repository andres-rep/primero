import 'package:hive/hive.dart';

import '../../domain/entities/participant.dart';

/// Hive model for persisting [Participant] entities.
///
/// Uses a MANUAL type adapter with typeId: 10.
class ParticipantModel extends HiveObject {
  String id;
  String pollaId;
  String name;
  DateTime joinedAt;

  ParticipantModel({
    required this.id,
    required this.pollaId,
    required this.name,
    required this.joinedAt,
  });

  /// Converts this model to a domain [Participant] entity.
  Participant toEntity() => Participant(
        id: id,
        pollaId: pollaId,
        name: name,
        joinedAt: joinedAt,
      );

  /// Creates a [ParticipantModel] from a domain [Participant] entity.
  factory ParticipantModel.fromEntity(Participant participant) =>
      ParticipantModel(
        id: participant.id,
        pollaId: participant.pollaId,
        name: participant.name,
        joinedAt: participant.joinedAt,
      );
}

/// Manual Hive TypeAdapter for [ParticipantModel].
///
/// TypeId: 10 (as defined in the task specification).
class ParticipantModelAdapter extends TypeAdapter<ParticipantModel> {
  @override
  final int typeId = 10;

  @override
  ParticipantModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{};
    for (int i = 0; i < numOfFields; i++) {
      fields[reader.readByte()] = reader.read();
    }
    return ParticipantModel(
      id: fields[0] as String,
      pollaId: fields[1] as String,
      name: fields[2] as String,
      joinedAt: fields[3] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, ParticipantModel obj) {
    writer
      ..writeByte(4) // number of fields
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.pollaId)
      ..writeByte(2)
      ..write(obj.name)
      ..writeByte(3)
      ..write(obj.joinedAt);
  }
}

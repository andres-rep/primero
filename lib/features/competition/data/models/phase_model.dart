import 'package:hive/hive.dart';

import '../../domain/entities/phase.dart';

/// Hive model for persisting [Phase] entities.
///
/// Uses a MANUAL type adapter with typeId: 11.
/// Stores PhaseType as a string for forward compatibility.
class PhaseModel extends HiveObject {
  String id;
  String name;
  String type;
  int order;
  String competitionId;

  PhaseModel({
    required this.id,
    required this.name,
    required this.type,
    required this.order,
    required this.competitionId,
  });

  /// Converts this model to a domain [Phase] entity.
  Phase toEntity() => Phase(
        id: id,
        name: name,
        type: _parsePhaseType(type),
        order: order,
      );

  /// Creates a [PhaseModel] from a domain [Phase] entity.
  factory PhaseModel.fromEntity(Phase phase, {required String competitionId}) =>
      PhaseModel(
        id: phase.id,
        name: phase.name,
        type: _phaseTypeToString(phase.type),
        order: phase.order,
        competitionId: competitionId,
      );

  static PhaseType _parsePhaseType(String value) {
    switch (value) {
      case 'groups':
        return PhaseType.groups;
      case 'roundOf16':
        return PhaseType.roundOf16;
      case 'quarterFinals':
        return PhaseType.quarterFinals;
      case 'semiFinals':
        return PhaseType.semiFinals;
      case 'final_':
        return PhaseType.final_;
      default:
        return PhaseType.groups;
    }
  }

  static String _phaseTypeToString(PhaseType type) {
    switch (type) {
      case PhaseType.groups:
        return 'groups';
      case PhaseType.roundOf16:
        return 'roundOf16';
      case PhaseType.quarterFinals:
        return 'quarterFinals';
      case PhaseType.semiFinals:
        return 'semiFinals';
      case PhaseType.final_:
        return 'final_';
    }
  }
}

/// Manual Hive TypeAdapter for [PhaseModel].
///
/// TypeId: 11 (as defined in the task specification).
class PhaseModelAdapter extends TypeAdapter<PhaseModel> {
  @override
  final int typeId = 11;

  @override
  PhaseModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{};
    for (int i = 0; i < numOfFields; i++) {
      fields[reader.readByte()] = reader.read();
    }
    return PhaseModel(
      id: fields[0] as String,
      name: fields[1] as String,
      type: fields[2] as String,
      order: fields[3] as int,
      competitionId: fields[4] as String,
    );
  }

  @override
  void write(BinaryWriter writer, PhaseModel obj) {
    writer
      ..writeByte(5) // number of fields
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.type)
      ..writeByte(3)
      ..write(obj.order)
      ..writeByte(4)
      ..write(obj.competitionId);
  }
}

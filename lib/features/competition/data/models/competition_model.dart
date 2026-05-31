import 'package:hive/hive.dart';

import '../../domain/entities/competition.dart';
import '../../domain/entities/phase.dart';

/// Hive model for persisting [Competition] entities.
///
/// Uses a MANUAL type adapter with typeId: 6.
/// Stores CompetitionType as a string for forward compatibility.
class CompetitionModel extends HiveObject {
  String id;
  String name;
  String type;
  DateTime startDate;
  DateTime endDate;

  CompetitionModel({
    required this.id,
    required this.name,
    required this.type,
    required this.startDate,
    required this.endDate,
  });

  /// Converts this model to a domain [Competition] entity.
  ///
  /// Phases are loaded separately and passed in via [phases] parameter.
  Competition toEntity({List<Phase> phases = const []}) => Competition(
        id: id,
        name: name,
        type: _parseCompetitionType(type),
        phases: phases,
        startDate: startDate,
        endDate: endDate,
      );

  /// Creates a [CompetitionModel] from a domain [Competition] entity.
  factory CompetitionModel.fromEntity(Competition competition) =>
      CompetitionModel(
        id: competition.id,
        name: competition.name,
        type: _competitionTypeToString(competition.type),
        startDate: competition.startDate,
        endDate: competition.endDate,
      );

  static CompetitionType _parseCompetitionType(String value) {
    switch (value) {
      case 'worldCup':
        return CompetitionType.worldCup;
      case 'championsLeague':
        return CompetitionType.championsLeague;
      case 'europaLeague':
        return CompetitionType.europaLeague;
      case 'copaSudamericana':
        return CompetitionType.copaSudamericana;
      case 'copaLibertadores':
        return CompetitionType.copaLibertadores;
      case 'custom':
        return CompetitionType.custom;
      default:
        return CompetitionType.custom;
    }
  }

  static String _competitionTypeToString(CompetitionType type) {
    switch (type) {
      case CompetitionType.worldCup:
        return 'worldCup';
      case CompetitionType.championsLeague:
        return 'championsLeague';
      case CompetitionType.europaLeague:
        return 'europaLeague';
      case CompetitionType.copaSudamericana:
        return 'copaSudamericana';
      case CompetitionType.copaLibertadores:
        return 'copaLibertadores';
      case CompetitionType.custom:
        return 'custom';
    }
  }
}

/// Manual Hive TypeAdapter for [CompetitionModel].
///
/// TypeId: 6 (as defined in the design document — `competitions` box).
class CompetitionModelAdapter extends TypeAdapter<CompetitionModel> {
  @override
  final int typeId = 6;

  @override
  CompetitionModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{};
    for (int i = 0; i < numOfFields; i++) {
      fields[reader.readByte()] = reader.read();
    }
    return CompetitionModel(
      id: fields[0] as String,
      name: fields[1] as String,
      type: fields[2] as String,
      startDate: fields[3] as DateTime,
      endDate: fields[4] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, CompetitionModel obj) {
    writer
      ..writeByte(5) // number of fields
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.type)
      ..writeByte(3)
      ..write(obj.startDate)
      ..writeByte(4)
      ..write(obj.endDate);
  }
}

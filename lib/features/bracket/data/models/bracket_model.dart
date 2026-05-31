import 'package:hive/hive.dart';

import 'package:app_polla/features/bracket/domain/entities/bracket.dart';
import 'package:app_polla/features/competition/domain/entities/phase.dart';

/// Hive model for persisting [BracketMatch] entities.
class BracketMatchModel {
  String id;
  String? homeTeamId;
  String? awayTeamId;
  String sourceMatchHomeId;
  String sourceMatchAwayId;
  String status; // 'pending' | 'scheduled' | 'finished'

  BracketMatchModel({
    required this.id,
    this.homeTeamId,
    this.awayTeamId,
    required this.sourceMatchHomeId,
    required this.sourceMatchAwayId,
    required this.status,
  });

  /// Converts this model to a domain [BracketMatch] entity.
  BracketMatch toEntity() => BracketMatch(
        id: id,
        homeTeamId: homeTeamId,
        awayTeamId: awayTeamId,
        sourceMatchHomeId: sourceMatchHomeId,
        sourceMatchAwayId: sourceMatchAwayId,
        status: BracketMatchStatus.values.firstWhere(
          (s) => s.name == status,
          orElse: () => BracketMatchStatus.pending,
        ),
      );

  /// Creates a [BracketMatchModel] from a domain [BracketMatch] entity.
  factory BracketMatchModel.fromEntity(BracketMatch match) =>
      BracketMatchModel(
        id: match.id,
        homeTeamId: match.homeTeamId,
        awayTeamId: match.awayTeamId,
        sourceMatchHomeId: match.sourceMatchHomeId,
        sourceMatchAwayId: match.sourceMatchAwayId,
        status: match.status.name,
      );
}

/// Hive model for persisting [Bracket] entities.
///
/// Uses a MANUAL type adapter with typeId: 7.
/// Stored in the 'brackets' encrypted box.
class BracketModel extends HiveObject {
  String id;
  String competitionId;
  String targetPhase; // PhaseType name
  List<BracketMatchModel> matches;
  String status; // BracketStatus name

  BracketModel({
    required this.id,
    required this.competitionId,
    required this.targetPhase,
    required this.matches,
    required this.status,
  });

  /// Converts this model to a domain [Bracket] entity.
  Bracket toEntity() => Bracket(
        id: id,
        competitionId: competitionId,
        targetPhase: PhaseType.values.firstWhere(
          (t) => t.name == targetPhase,
          orElse: () => PhaseType.groups,
        ),
        matches: matches.map((m) => m.toEntity()).toList(),
        status: BracketStatus.values.firstWhere(
          (s) => s.name == status,
          orElse: () => BracketStatus.pending,
        ),
      );

  /// Creates a [BracketModel] from a domain [Bracket] entity.
  factory BracketModel.fromEntity(Bracket bracket) => BracketModel(
        id: bracket.id,
        competitionId: bracket.competitionId,
        targetPhase: bracket.targetPhase.name,
        matches: bracket.matches
            .map((m) => BracketMatchModel.fromEntity(m))
            .toList(),
        status: bracket.status.name,
      );
}

/// Manual Hive TypeAdapter for [BracketModel].
///
/// TypeId: 7 (as defined in the design document).
///
/// Field layout:
/// - 0: id (String)
/// - 1: competitionId (String)
/// - 2: targetPhase (String)
/// - 3: status (String)
/// - 4: matches count (int)
/// - 5+: matches (each BracketMatchModel serialized inline)
class BracketModelAdapter extends TypeAdapter<BracketModel> {
  @override
  final int typeId = 7;

  @override
  BracketModel read(BinaryReader reader) {
    final id = reader.readString();
    final competitionId = reader.readString();
    final targetPhase = reader.readString();
    final status = reader.readString();
    final matchCount = reader.readInt32();

    final matches = <BracketMatchModel>[];
    for (int i = 0; i < matchCount; i++) {
      matches.add(_readBracketMatch(reader));
    }

    return BracketModel(
      id: id,
      competitionId: competitionId,
      targetPhase: targetPhase,
      status: status,
      matches: matches,
    );
  }

  @override
  void write(BinaryWriter writer, BracketModel obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.competitionId);
    writer.writeString(obj.targetPhase);
    writer.writeString(obj.status);
    writer.writeInt32(obj.matches.length);

    for (final match in obj.matches) {
      _writeBracketMatch(writer, match);
    }
  }

  BracketMatchModel _readBracketMatch(BinaryReader reader) {
    final id = reader.readString();
    final hasHome = reader.readBool();
    final homeTeamId = hasHome ? reader.readString() : null;
    final hasAway = reader.readBool();
    final awayTeamId = hasAway ? reader.readString() : null;
    final sourceMatchHomeId = reader.readString();
    final sourceMatchAwayId = reader.readString();
    final status = reader.readString();

    return BracketMatchModel(
      id: id,
      homeTeamId: homeTeamId,
      awayTeamId: awayTeamId,
      sourceMatchHomeId: sourceMatchHomeId,
      sourceMatchAwayId: sourceMatchAwayId,
      status: status,
    );
  }

  void _writeBracketMatch(BinaryWriter writer, BracketMatchModel match) {
    writer.writeString(match.id);
    writer.writeBool(match.homeTeamId != null);
    if (match.homeTeamId != null) {
      writer.writeString(match.homeTeamId!);
    }
    writer.writeBool(match.awayTeamId != null);
    if (match.awayTeamId != null) {
      writer.writeString(match.awayTeamId!);
    }
    writer.writeString(match.sourceMatchHomeId);
    writer.writeString(match.sourceMatchAwayId);
    writer.writeString(match.status);
  }
}

import 'package:hive/hive.dart';

import 'package:app_polla/features/competition/domain/entities/team.dart';
import 'package:app_polla/features/match/domain/entities/match.dart';

/// Hive model for persisting match data with encrypted storage.
///
/// Uses manual type adapter (typeId: 2) as specified in the design document.
/// Includes conversion methods to/from the domain entity.
class MatchModel {
  final String id;
  final String competitionId;
  final String phaseId;
  final String homeTeamId;
  final String homeTeamName;
  final String? homeTeamLogoUrl;
  final String? homeTeamCountryCode;
  final String awayTeamId;
  final String awayTeamName;
  final String? awayTeamLogoUrl;
  final String? awayTeamCountryCode;
  final DateTime scheduledAt;
  final String status;
  final bool isEnabled;

  // Result fields (nullable — only present when match is finished)
  final int? homeFirstHalf;
  final int? awayFirstHalf;
  final int? homeSecondHalf;
  final int? awaySecondHalf;
  final int? homeFullTime;
  final int? awayFullTime;
  final int? yellowCards;
  final int? redCards;
  final int? penaltyHomeScore;
  final int? penaltyAwayScore;
  final String? penaltyWinnerId;

  const MatchModel({
    required this.id,
    required this.competitionId,
    required this.phaseId,
    required this.homeTeamId,
    required this.homeTeamName,
    this.homeTeamLogoUrl,
    this.homeTeamCountryCode,
    required this.awayTeamId,
    required this.awayTeamName,
    this.awayTeamLogoUrl,
    this.awayTeamCountryCode,
    required this.scheduledAt,
    required this.status,
    required this.isEnabled,
    this.homeFirstHalf,
    this.awayFirstHalf,
    this.homeSecondHalf,
    this.awaySecondHalf,
    this.homeFullTime,
    this.awayFullTime,
    this.yellowCards,
    this.redCards,
    this.penaltyHomeScore,
    this.penaltyAwayScore,
    this.penaltyWinnerId,
  });

  /// Converts this model to a domain [Match] entity.
  Match toEntity() {
    PenaltyResult? penalties;
    if (penaltyHomeScore != null &&
        penaltyAwayScore != null &&
        penaltyWinnerId != null) {
      penalties = PenaltyResult(
        homeScore: penaltyHomeScore!,
        awayScore: penaltyAwayScore!,
        winnerId: penaltyWinnerId!,
      );
    }

    MatchResult? result;
    if (homeFirstHalf != null &&
        awayFirstHalf != null &&
        homeSecondHalf != null &&
        awaySecondHalf != null &&
        homeFullTime != null &&
        awayFullTime != null &&
        yellowCards != null &&
        redCards != null) {
      result = MatchResult(
        homeFirstHalf: homeFirstHalf!,
        awayFirstHalf: awayFirstHalf!,
        homeSecondHalf: homeSecondHalf!,
        awaySecondHalf: awaySecondHalf!,
        homeFullTime: homeFullTime!,
        awayFullTime: awayFullTime!,
        yellowCards: yellowCards!,
        redCards: redCards!,
        penalties: penalties,
      );
    }

    return Match(
      id: id,
      competitionId: competitionId,
      phaseId: phaseId,
      homeTeam: Team(
        id: homeTeamId,
        name: homeTeamName,
        logoUrl: homeTeamLogoUrl,
        countryCode: homeTeamCountryCode,
      ),
      awayTeam: Team(
        id: awayTeamId,
        name: awayTeamName,
        logoUrl: awayTeamLogoUrl,
        countryCode: awayTeamCountryCode,
      ),
      scheduledAt: scheduledAt,
      status: _parseStatus(status),
      result: result,
      isEnabled: isEnabled,
    );
  }

  /// Creates a [MatchModel] from a domain [Match] entity.
  factory MatchModel.fromEntity(Match match) {
    return MatchModel(
      id: match.id,
      competitionId: match.competitionId,
      phaseId: match.phaseId,
      homeTeamId: match.homeTeam.id,
      homeTeamName: match.homeTeam.name,
      homeTeamLogoUrl: match.homeTeam.logoUrl,
      homeTeamCountryCode: match.homeTeam.countryCode,
      awayTeamId: match.awayTeam.id,
      awayTeamName: match.awayTeam.name,
      awayTeamLogoUrl: match.awayTeam.logoUrl,
      awayTeamCountryCode: match.awayTeam.countryCode,
      scheduledAt: match.scheduledAt,
      status: match.status.name,
      isEnabled: match.isEnabled,
      homeFirstHalf: match.result?.homeFirstHalf,
      awayFirstHalf: match.result?.awayFirstHalf,
      homeSecondHalf: match.result?.homeSecondHalf,
      awaySecondHalf: match.result?.awaySecondHalf,
      homeFullTime: match.result?.homeFullTime,
      awayFullTime: match.result?.awayFullTime,
      yellowCards: match.result?.yellowCards,
      redCards: match.result?.redCards,
      penaltyHomeScore: match.result?.penalties?.homeScore,
      penaltyAwayScore: match.result?.penalties?.awayScore,
      penaltyWinnerId: match.result?.penalties?.winnerId,
    );
  }

  static MatchStatus _parseStatus(String status) {
    switch (status) {
      case 'scheduled':
        return MatchStatus.scheduled;
      case 'live':
        return MatchStatus.live;
      case 'halfTime':
        return MatchStatus.halfTime;
      case 'finished':
        return MatchStatus.finished;
      case 'postponed':
        return MatchStatus.postponed;
      default:
        return MatchStatus.scheduled;
    }
  }
}

/// Manual Hive TypeAdapter for [MatchModel] (typeId: 2).
///
/// Written manually because hive_generator is incompatible with
/// injectable_generator and glados due to analyzer version conflicts.
class MatchModelAdapter extends TypeAdapter<MatchModel> {
  @override
  final int typeId = 2;

  @override
  MatchModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{};
    for (int i = 0; i < numOfFields; i++) {
      fields[reader.readByte()] = reader.read();
    }
    return MatchModel(
      id: fields[0] as String,
      competitionId: fields[1] as String,
      phaseId: fields[2] as String,
      homeTeamId: fields[3] as String,
      homeTeamName: fields[4] as String,
      homeTeamLogoUrl: fields[5] as String?,
      homeTeamCountryCode: fields[6] as String?,
      awayTeamId: fields[7] as String,
      awayTeamName: fields[8] as String,
      awayTeamLogoUrl: fields[9] as String?,
      awayTeamCountryCode: fields[10] as String?,
      scheduledAt: DateTime.fromMillisecondsSinceEpoch(fields[11] as int),
      status: fields[12] as String,
      isEnabled: fields[13] as bool,
      homeFirstHalf: fields[14] as int?,
      awayFirstHalf: fields[15] as int?,
      homeSecondHalf: fields[16] as int?,
      awaySecondHalf: fields[17] as int?,
      homeFullTime: fields[18] as int?,
      awayFullTime: fields[19] as int?,
      yellowCards: fields[20] as int?,
      redCards: fields[21] as int?,
      penaltyHomeScore: fields[22] as int?,
      penaltyAwayScore: fields[23] as int?,
      penaltyWinnerId: fields[24] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, MatchModel obj) {
    writer.writeByte(25); // number of fields
    writer
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.competitionId)
      ..writeByte(2)
      ..write(obj.phaseId)
      ..writeByte(3)
      ..write(obj.homeTeamId)
      ..writeByte(4)
      ..write(obj.homeTeamName)
      ..writeByte(5)
      ..write(obj.homeTeamLogoUrl)
      ..writeByte(6)
      ..write(obj.homeTeamCountryCode)
      ..writeByte(7)
      ..write(obj.awayTeamId)
      ..writeByte(8)
      ..write(obj.awayTeamName)
      ..writeByte(9)
      ..write(obj.awayTeamLogoUrl)
      ..writeByte(10)
      ..write(obj.awayTeamCountryCode)
      ..writeByte(11)
      ..write(obj.scheduledAt.millisecondsSinceEpoch)
      ..writeByte(12)
      ..write(obj.status)
      ..writeByte(13)
      ..write(obj.isEnabled)
      ..writeByte(14)
      ..write(obj.homeFirstHalf)
      ..writeByte(15)
      ..write(obj.awayFirstHalf)
      ..writeByte(16)
      ..write(obj.homeSecondHalf)
      ..writeByte(17)
      ..write(obj.awaySecondHalf)
      ..writeByte(18)
      ..write(obj.homeFullTime)
      ..writeByte(19)
      ..write(obj.awayFullTime)
      ..writeByte(20)
      ..write(obj.yellowCards)
      ..writeByte(21)
      ..write(obj.redCards)
      ..writeByte(22)
      ..write(obj.penaltyHomeScore)
      ..writeByte(23)
      ..write(obj.penaltyAwayScore)
      ..writeByte(24)
      ..write(obj.penaltyWinnerId);
  }
}

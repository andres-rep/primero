import 'package:dio/dio.dart';

import 'package:app_polla/core/network/http_client.dart';
import 'package:app_polla/features/live_score/data/datasources/score_datasource.dart';
import 'package:app_polla/features/live_score/domain/entities/match_update.dart';
import 'package:app_polla/features/match/domain/entities/match.dart';

/// Data source that fetches live scores from API-Football (RapidAPI).
///
/// Configured with:
/// - Polling interval: 60 seconds
/// - Request timeout: 10 seconds (configured in [AppHttpClient])
/// - Max retries: 3 (handled by [AppHttpClient] retry logic)
///
/// Requirements: 6.2, 6.5, 6.7
class ApiScoreDataSource implements ScoreDataSource {
  ApiScoreDataSource({required AppHttpClient httpClient})
      : _httpClient = httpClient;

  final AppHttpClient _httpClient;

  /// Polling interval between score fetches.
  static const Duration pollingInterval = Duration(seconds: 60);

  /// Request timeout per API call.
  static const Duration requestTimeout = Duration(seconds: 10);

  /// Maximum number of retry attempts for failed requests.
  static const int maxRetries = 3;

  /// Fetches the current match score from API-Football.
  ///
  /// Parses the API response into a [MatchUpdate]. If the response contains
  /// incomplete or invalid data, throws a [FormatException] so the repository
  /// can discard the update and retry on the next cycle (Requirement 6.7).
  @override
  Future<MatchUpdate> fetchScore(String matchId) async {
    try {
      final response = await _httpClient.get<Map<String, dynamic>>(
        '/fixtures',
        queryParameters: {'id': matchId},
        enableRetry: true,
      );

      final data = response.data;
      if (data == null) {
        throw const FormatException('Empty response from API');
      }

      return _parseMatchUpdate(matchId, data);
    } on DioException catch (e) {
      throw Exception(
        'Failed to fetch score for match $matchId: ${e.message}',
      );
    }
  }

  /// Parses the API-Football response into a [MatchUpdate].
  ///
  /// Expected response structure follows API-Football v3 format.
  /// Throws [FormatException] if required fields are missing or invalid.
  MatchUpdate _parseMatchUpdate(
    String matchId,
    Map<String, dynamic> data,
  ) {
    try {
      final responseList = data['response'] as List<dynamic>?;
      if (responseList == null || responseList.isEmpty) {
        throw const FormatException('No match data in response');
      }

      final fixture = responseList[0] as Map<String, dynamic>;
      final fixtureInfo = fixture['fixture'] as Map<String, dynamic>?;
      final goals = fixture['goals'] as Map<String, dynamic>?;

      if (fixtureInfo == null || goals == null) {
        throw const FormatException('Incomplete match data');
      }

      final statusInfo = fixtureInfo['status'] as Map<String, dynamic>?;
      final statusShort = statusInfo?['short'] as String? ?? '';
      final elapsed = statusInfo?['elapsed'] as int?;

      final homeScore = goals['home'] as int?;
      final awayScore = goals['away'] as int?;

      return MatchUpdate(
        matchId: matchId,
        status: _mapApiStatus(statusShort),
        homeScore: homeScore,
        awayScore: awayScore,
        minute: elapsed,
        updatedAt: DateTime.now(),
      );
    } catch (e) {
      if (e is FormatException) rethrow;
      throw FormatException('Failed to parse match update: $e');
    }
  }

  /// Maps API-Football status codes to [MatchStatus].
  MatchStatus _mapApiStatus(String apiStatus) {
    switch (apiStatus) {
      case '1H':
      case '2H':
      case 'ET':
        return MatchStatus.live;
      case 'HT':
        return MatchStatus.halfTime;
      case 'FT':
      case 'AET':
      case 'PEN':
        return MatchStatus.finished;
      case 'PST':
      case 'CANC':
      case 'ABD':
        return MatchStatus.postponed;
      case 'NS':
      case 'TBD':
      default:
        return MatchStatus.scheduled;
    }
  }
}

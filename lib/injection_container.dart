import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

import 'core/crypto/encryption_service.dart';
import 'core/crypto/hive_encryption_service.dart';
import 'core/network/http_client.dart';
import 'core/network/websocket_manager.dart';
import 'core/router/app_router.dart';

// Competition module
import 'features/competition/data/datasources/competition_local_datasource.dart';
import 'features/competition/data/datasources/polla_local_datasource.dart';
import 'features/competition/data/models/competition_model.dart';
import 'features/competition/data/models/participant_model.dart';
import 'features/competition/data/models/phase_model.dart';
import 'features/competition/data/models/polla_model.dart';
import 'features/competition/data/repositories/competition_repository_impl.dart';
import 'features/competition/data/repositories/polla_repository_impl.dart';
import 'features/competition/domain/repositories/competition_repository.dart';
import 'features/competition/domain/repositories/polla_repository.dart';
import 'features/competition/domain/usecases/create_polla.dart';
import 'features/competition/domain/usecases/get_available_competitions.dart';
import 'features/competition/domain/usecases/get_competition_details.dart';
import 'features/competition/domain/usecases/register_participant.dart';
import 'features/competition/domain/usecases/sync_competition_catalog.dart';

// Match module
import 'features/match/data/datasources/match_local_datasource.dart';
import 'features/match/data/models/match_model.dart';
import 'features/match/data/repositories/match_repository_impl.dart';
import 'features/match/domain/repositories/match_repository.dart';
import 'features/match/domain/usecases/create_custom_match.dart';
import 'features/match/domain/usecases/disable_match.dart';
import 'features/match/domain/usecases/enable_match.dart';
import 'features/match/domain/usecases/get_match_by_id.dart';
import 'features/match/domain/usecases/get_matches_by_phase.dart';

// Prediction module
import 'features/prediction/data/datasources/prediction_local_datasource.dart';
import 'features/prediction/data/models/prediction_model.dart';
import 'features/prediction/data/repositories/prediction_repository_impl.dart';
import 'features/prediction/domain/repositories/prediction_repository.dart';

// Scoring module
import 'features/scoring/domain/usecases/calculate_ranking.dart';
import 'features/scoring/domain/usecases/scoring_engine.dart';

// Lock module
import 'features/lock/domain/usecases/manage_prediction_lock.dart';

// Live Score module
import 'features/live_score/data/datasources/api_score_datasource.dart';
import 'features/live_score/data/datasources/manual_score_datasource.dart';
import 'features/live_score/data/models/manual_score_model.dart';
import 'features/live_score/data/repositories/live_score_repository_impl.dart';
import 'features/live_score/domain/repositories/live_score_repository.dart';
import 'features/live_score/domain/usecases/submit_manual_score.dart';

// Invitation module
import 'features/invitation/data/datasources/invitation_local_datasource.dart';
import 'features/invitation/data/models/invitation_model.dart';
import 'features/invitation/data/repositories/invitation_repository_impl.dart';
import 'features/invitation/domain/repositories/invitation_repository.dart';
import 'features/invitation/domain/usecases/accept_invitation.dart';
import 'features/invitation/domain/usecases/generate_invitation.dart';

// Chat module
import 'features/chat/data/datasources/chat_local_datasource.dart';
import 'features/chat/data/models/chat_message_model.dart';
import 'features/chat/data/repositories/chat_repository_impl.dart';
import 'features/chat/domain/repositories/chat_repository.dart';

// Bracket module
import 'features/bracket/data/datasources/bracket_local_datasource.dart';
import 'features/bracket/data/models/bracket_model.dart';
import 'features/bracket/data/repositories/bracket_repository_impl.dart';
import 'features/bracket/domain/repositories/bracket_repository.dart';
import 'features/bracket/domain/usecases/generate_bracket.dart';

/// Global service locator instance.
final sl = GetIt.instance;

/// Configures all dependency injection bindings.
///
/// Must be called before [runApp] in `main.dart` to ensure all
/// services are available when the app starts.
///
/// NOTE: Hive boxes must be opened in main.dart initialization BEFORE
/// calling this function. The datasource registrations depend on
/// already-opened Hive boxes being available via `Hive.box<T>('boxName')`.
///
/// Registration strategy:
/// - Singletons: Services that maintain state or are expensive to create
/// - Lazy singletons: Created on first access, shared across the app
/// - Factories: Created fresh each time they are requested
Future<void> configureDependencies() async {
  // ──────────────────────────────────────────────
  // Core Services
  // ──────────────────────────────────────────────

  // EncryptionService — singleton.
  // Uses FlutterSecureStorage for key management (Keychain on iOS,
  // EncryptedSharedPreferences on Android).
  sl.registerSingleton<EncryptionService>(
    HiveEncryptionService(
      secureStorage: const FlutterSecureStorage(),
    ),
  );

  // Uuid — lazy singleton.
  // Shared UUID generator for all modules.
  sl.registerLazySingleton<Uuid>(() => const Uuid());

  // WebSocketManager — lazy singleton.
  // Created on first access; manages WebSocket connections with automatic
  // reconnection (3 attempts, 10s intervals).
  sl.registerLazySingleton<WebSocketManager>(
    () => WebSocketManager(),
  );

  // AppHttpClient — lazy singleton.
  // Wraps Dio with 10s timeout and automatic retry logic (max 3 retries).
  sl.registerLazySingleton<AppHttpClient>(
    () => AppHttpClient(),
  );

  // ──────────────────────────────────────────────
  // Router
  // ──────────────────────────────────────────────

  // AppRouter — lazy singleton.
  // Configures go_router with deep linking for invitations.
  sl.registerLazySingleton<AppRouter>(
    () => AppRouter(),
  );

  // ──────────────────────────────────────────────
  // Competition Module
  // ──────────────────────────────────────────────

  // Data Sources
  sl.registerLazySingleton<CompetitionLocalDataSource>(
    () => CompetitionLocalDataSourceImpl(
      competitionBox: Hive.box<CompetitionModel>('competitions'),
      phaseBox: Hive.box<PhaseModel>('phases'),
    ),
  );

  sl.registerLazySingleton<PollaLocalDataSource>(
    () => PollaLocalDataSourceImpl(
      pollaBox: Hive.box<PollaModel>('pollas'),
      participantBox: Hive.box<ParticipantModel>('participants'),
    ),
  );

  // Repositories
  sl.registerLazySingleton<CompetitionRepository>(
    () => CompetitionRepositoryImpl(
      localDataSource: sl<CompetitionLocalDataSource>(),
    ),
  );

  sl.registerLazySingleton<PollaRepository>(
    () => PollaRepositoryImpl(
      localDataSource: sl<PollaLocalDataSource>(),
      uuid: sl<Uuid>(),
    ),
  );

  // Use Cases
  sl.registerLazySingleton<GetAvailableCompetitions>(
    () => GetAvailableCompetitions(sl<CompetitionRepository>()),
  );

  sl.registerLazySingleton<GetCompetitionDetails>(
    () => GetCompetitionDetails(sl<CompetitionRepository>()),
  );

  sl.registerLazySingleton<SyncCompetitionCatalog>(
    () => SyncCompetitionCatalog(sl<CompetitionRepository>()),
  );

  sl.registerLazySingleton<CreatePolla>(
    () => CreatePolla(sl<PollaRepository>()),
  );

  sl.registerLazySingleton<RegisterParticipant>(
    () => RegisterParticipant(sl<PollaRepository>()),
  );

  // ──────────────────────────────────────────────
  // Match Module
  // ──────────────────────────────────────────────

  // Data Sources
  sl.registerLazySingleton<MatchLocalDataSource>(
    () => MatchLocalDataSourceImpl(
      matchBox: Hive.box<MatchModel>('matches'),
    ),
  );

  // Repositories
  sl.registerLazySingleton<MatchRepository>(
    () => MatchRepositoryImpl(
      localDataSource: sl<MatchLocalDataSource>(),
      uuid: sl<Uuid>(),
    ),
  );

  // Use Cases
  sl.registerLazySingleton<CreateCustomMatch>(
    () => CreateCustomMatch(sl<MatchRepository>()),
  );

  sl.registerLazySingleton<EnableMatch>(
    () => EnableMatch(sl<MatchRepository>()),
  );

  sl.registerLazySingleton<DisableMatch>(
    () => DisableMatch(sl<MatchRepository>()),
  );

  sl.registerLazySingleton<GetMatchesByPhase>(
    () => GetMatchesByPhase(sl<MatchRepository>()),
  );

  sl.registerLazySingleton<GetMatchById>(
    () => GetMatchById(sl<MatchRepository>()),
  );

  // ──────────────────────────────────────────────
  // Prediction Module
  // ──────────────────────────────────────────────

  // Data Sources
  sl.registerLazySingleton<PredictionLocalDataSource>(
    () => PredictionLocalDataSourceImpl(
      predictionBox: Hive.box<PredictionModel>('predictions'),
    ),
  );

  // Repository
  sl.registerLazySingleton<PredictionRepository>(
    () => PredictionRepositoryImpl(
      localDataSource: sl<PredictionLocalDataSource>(),
    ),
  );

  // ──────────────────────────────────────────────
  // Scoring Module
  // ──────────────────────────────────────────────

  // ScoringEngine — lazy singleton.
  // Pure scoring logic, no dependencies.
  sl.registerLazySingleton<ScoringEngine>(
    () => ScoringEngine(),
  );

  // CalculateRanking — lazy singleton.
  // Pure ranking logic with multi-criteria tiebreaker.
  sl.registerLazySingleton<CalculateRanking>(
    () => CalculateRanking(),
  );

  // ──────────────────────────────────────────────
  // Lock Module
  // ──────────────────────────────────────────────

  // ManagePredictionLock — lazy singleton.
  // Pure state machine logic for prediction lock management.
  sl.registerLazySingleton<ManagePredictionLock>(
    () => ManagePredictionLock(),
  );

  // ──────────────────────────────────────────────
  // Live Score Module
  // ──────────────────────────────────────────────

  // Data Sources
  sl.registerLazySingleton<ApiScoreDataSource>(
    () => ApiScoreDataSource(httpClient: sl<AppHttpClient>()),
  );

  sl.registerLazySingleton<ManualScoreDataSource>(
    () => ManualScoreDataSource(
      scoreBox: Hive.box<ManualScoreModel>('manual_scores'),
    ),
  );

  // Repository
  sl.registerLazySingleton<LiveScoreRepository>(
    () => LiveScoreRepositoryImpl(
      apiDataSource: sl<ApiScoreDataSource>(),
      manualDataSource: sl<ManualScoreDataSource>(),
      configBox: Hive.box<PollaModel>('pollas'),
    ),
  );

  // Use Cases
  sl.registerLazySingleton<SubmitManualScore>(
    () => SubmitManualScore(
      liveScoreRepository: sl<LiveScoreRepository>(),
      pollaRepository: sl<PollaRepository>(),
    ),
  );

  // ──────────────────────────────────────────────
  // Invitation Module
  // ──────────────────────────────────────────────

  // Data Sources
  sl.registerLazySingleton<InvitationLocalDataSource>(
    () => InvitationLocalDataSourceImpl(
      invitationBox: Hive.box<InvitationModel>('invitations'),
    ),
  );

  // Repository
  sl.registerLazySingleton<InvitationRepository>(
    () => InvitationRepositoryImpl(
      localDataSource: sl<InvitationLocalDataSource>(),
      pollaRepository: sl<PollaRepository>(),
      uuid: sl<Uuid>(),
    ),
  );

  // Use Cases
  sl.registerLazySingleton<GenerateInvitation>(
    () => GenerateInvitation(sl<InvitationRepository>()),
  );

  sl.registerLazySingleton<AcceptInvitation>(
    () => AcceptInvitation(sl<InvitationRepository>()),
  );

  // ──────────────────────────────────────────────
  // Chat Module
  // ──────────────────────────────────────────────

  // Data Sources
  sl.registerLazySingleton<ChatLocalDataSource>(
    () => ChatLocalDataSourceImpl(
      chatBox: Hive.box<ChatMessageModel>('chat_messages'),
    ),
  );

  // Repository
  // Note: ChatRepositoryImpl requires currentUserId and currentUserName
  // which will be provided after user authentication. Registered as a
  // factory that will be re-registered when user context is available.
  sl.registerLazySingleton<ChatRepository>(
    () => ChatRepositoryImpl(
      localDataSource: sl<ChatLocalDataSource>(),
      webSocketManager: sl<WebSocketManager>(),
      uuid: sl<Uuid>(),
      currentUserId: '', // Will be updated after authentication
      currentUserName: '', // Will be updated after authentication
    ),
  );

  // ──────────────────────────────────────────────
  // Bracket Module
  // ──────────────────────────────────────────────

  // Data Sources
  sl.registerLazySingleton<BracketLocalDataSource>(
    () => BracketLocalDataSourceImpl(
      bracketBox: Hive.box<BracketModel>('brackets'),
    ),
  );

  // Repository
  sl.registerLazySingleton<BracketRepository>(
    () => BracketRepositoryImpl(
      localDataSource: sl<BracketLocalDataSource>(),
      matchRepository: sl<MatchRepository>(),
      uuid: sl<Uuid>(),
    ),
  );

  // Use Cases
  sl.registerLazySingleton<GenerateBracket>(
    () => GenerateBracket(repository: sl<BracketRepository>()),
  );
}

/// Resets all registered services.
///
/// Useful for testing to ensure a clean state between test runs.
Future<void> resetDependencies() async {
  await sl.reset();
}

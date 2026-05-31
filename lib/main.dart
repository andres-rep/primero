import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'core/crypto/hive_encryption_service.dart';
import 'core/router/app_router.dart';
import 'features/bracket/data/models/bracket_model.dart';
import 'features/chat/data/models/chat_message_model.dart';
import 'features/competition/data/models/competition_model.dart';
import 'features/competition/data/models/participant_model.dart';
import 'features/competition/data/models/phase_model.dart';
import 'features/competition/data/models/polla_model.dart';
import 'features/competition/presentation/bloc/competition_bloc.dart';
import 'features/competition/presentation/bloc/polla_bloc.dart';
import 'features/invitation/data/models/invitation_model.dart';
import 'features/live_score/data/models/manual_score_model.dart';
import 'features/match/data/models/match_model.dart';
import 'features/prediction/data/models/prediction_model.dart';
import 'features/scoring/data/models/score_model.dart';
import 'injection_container.dart';

void main() {
  runApp(const AppPollaRoot());
}

/// Root widget that handles async initialization before showing the app.
///
/// Shows a splash screen while:
/// 1. Initializing Hive with Flutter path provider
/// 2. Registering all Hive type adapters
/// 3. Opening encrypted Hive boxes
/// 4. Configuring dependency injection
/// 5. Validating data integrity (max 3 seconds per Req 10.5)
///
/// Requirements: 10.5, 10.6, 10.7
class AppPollaRoot extends StatefulWidget {
  const AppPollaRoot({super.key});

  @override
  State<AppPollaRoot> createState() => _AppPollaRootState();
}

class _AppPollaRootState extends State<AppPollaRoot> {
  late Future<_InitResult> _initFuture;

  @override
  void initState() {
    super.initState();
    _initFuture = _initializeApp();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_InitResult>(
      future: _initFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const _SplashScreen();
        }

        if (snapshot.hasError || (snapshot.data?.hasError ?? false)) {
          final errorMessage = snapshot.data?.errorMessage ??
              snapshot.error?.toString() ??
              'Error desconocido durante la inicialización';
          return _ErrorScreen(
            message: errorMessage,
            onRetry: () {
              setState(() {
                _initFuture = _initializeApp();
              });
            },
          );
        }

        final result = snapshot.data!;
        return AppPollaApp(
          showIntegrityWarning: result.integrityRestored,
          integrityMessage: result.integrityMessage,
        );
      },
    );
  }
}

/// Result of the app initialization process.
class _InitResult {
  final bool hasError;
  final String? errorMessage;
  final bool integrityRestored;
  final String? integrityMessage;

  const _InitResult({
    this.hasError = false,
    this.errorMessage,
    this.integrityRestored = false,
    this.integrityMessage,
  });
}

/// Performs the full app initialization sequence.
///
/// Steps:
/// 1. Initialize Flutter bindings
/// 2. Initialize Hive with path provider
/// 3. Register all Hive type adapters
/// 4. Get encryption key from HiveEncryptionService
/// 5. Open all encrypted Hive boxes
/// 6. Configure dependency injection
/// 7. Initialize EncryptionService (validate integrity)
Future<_InitResult> _initializeApp() async {
  try {
    // 1. Ensure Flutter bindings are initialized
    WidgetsFlutterBinding.ensureInitialized();

    // 2. Initialize Hive with Flutter path provider
    await Hive.initFlutter();

    // 3. Register all Hive type adapters
    _registerHiveAdapters();

    // 4. Get encryption key
    final encryptionService = HiveEncryptionService();
    final encryptionKey = await encryptionService.getEncryptionKey();
    final encryptionCipher = HiveAesCipher(encryptionKey);

    // 5. Open all encrypted Hive boxes
    await _openEncryptedBoxes(encryptionCipher);

    // 6. Configure dependency injection
    await configureDependencies();

    // 7. Initialize EncryptionService — validates integrity (max 3s per Req 10.5)
    bool integrityRestored = false;
    String? integrityMessage;

    final isValid = await encryptionService.validateIntegrity();

    if (!isValid) {
      // Attempt to restore from backup (Req 10.6)
      final restored = await encryptionService.restoreFromBackup();

      if (restored) {
        integrityRestored = true;
        integrityMessage =
            'Se detectó una alteración de datos. Los datos fueron restaurados desde la última copia válida.';
      } else {
        // No backup available — data was reset (Req 10.7)
        integrityRestored = true;
        integrityMessage =
            'Se detectó una alteración de datos y no existe copia de respaldo. La aplicación fue restablecida a su estado inicial.';
      }
    }

    return _InitResult(
      integrityRestored: integrityRestored,
      integrityMessage: integrityMessage,
    );
  } catch (e) {
    return _InitResult(
      hasError: true,
      errorMessage: 'Error al inicializar la aplicación: $e',
    );
  }
}

/// Registers all Hive type adapters for the application models.
///
/// Each adapter is registered only if not already registered to support
/// hot restart during development.
void _registerHiveAdapters() {
  // TypeId 0: PollaModel
  if (!Hive.isAdapterRegistered(0)) {
    Hive.registerAdapter(PollaModelAdapter());
  }

  // TypeId 1: PredictionModel
  if (!Hive.isAdapterRegistered(1)) {
    Hive.registerAdapter(PredictionModelAdapter());
  }

  // TypeId 2: MatchModel
  if (!Hive.isAdapterRegistered(2)) {
    Hive.registerAdapter(MatchModelAdapter());
  }

  // TypeId 3: ScoreModel
  if (!Hive.isAdapterRegistered(3)) {
    Hive.registerAdapter(ScoreModelAdapter());
  }

  // TypeId 4: InvitationModel
  if (!Hive.isAdapterRegistered(4)) {
    Hive.registerAdapter(InvitationModelAdapter());
  }

  // TypeId 5: ChatMessageModel
  if (!Hive.isAdapterRegistered(5)) {
    Hive.registerAdapter(ChatMessageModelAdapter());
  }

  // TypeId 6: CompetitionModel
  if (!Hive.isAdapterRegistered(6)) {
    Hive.registerAdapter(CompetitionModelAdapter());
  }

  // TypeId 7: BracketModel
  if (!Hive.isAdapterRegistered(7)) {
    Hive.registerAdapter(BracketModelAdapter());
  }

  // TypeId 9: ManualScoreModel
  if (!Hive.isAdapterRegistered(9)) {
    Hive.registerAdapter(ManualScoreModelAdapter());
  }

  // TypeId 10: ParticipantModel & MatchScoreModel (auxiliary)
  if (!Hive.isAdapterRegistered(10)) {
    Hive.registerAdapter(ParticipantModelAdapter());
  }

  // TypeId 11: PhaseModel
  if (!Hive.isAdapterRegistered(11)) {
    Hive.registerAdapter(PhaseModelAdapter());
  }
}

/// Opens all encrypted Hive boxes used by the application.
///
/// Box names match the design document schema:
/// - pollas, predictions, matches, scores, invitations,
///   chat_messages, competitions, brackets, integrity, manual_scores
Future<void> _openEncryptedBoxes(HiveAesCipher cipher) async {
  await Future.wait([
    Hive.openBox<PollaModel>('pollas', encryptionCipher: cipher),
    Hive.openBox<PredictionModel>('predictions', encryptionCipher: cipher),
    Hive.openBox<MatchModel>('matches', encryptionCipher: cipher),
    Hive.openBox<ScoreModel>('scores', encryptionCipher: cipher),
    Hive.openBox<InvitationModel>('invitations', encryptionCipher: cipher),
    Hive.openBox<ChatMessageModel>('chat_messages', encryptionCipher: cipher),
    Hive.openBox<CompetitionModel>('competitions', encryptionCipher: cipher),
    Hive.openBox<BracketModel>('brackets', encryptionCipher: cipher),
    Hive.openBox('integrity', encryptionCipher: cipher),
    Hive.openBox<ManualScoreModel>('manual_scores', encryptionCipher: cipher),
    Hive.openBox<PhaseModel>('phases', encryptionCipher: cipher),
    Hive.openBox<ParticipantModel>('participants', encryptionCipher: cipher),
  ]);
}

/// Main application widget with go_router navigation.
///
/// Receives integrity status from initialization to optionally show
/// a warning snackbar on first frame.
class AppPollaApp extends StatefulWidget {
  const AppPollaApp({
    super.key,
    this.showIntegrityWarning = false,
    this.integrityMessage,
  });

  final bool showIntegrityWarning;
  final String? integrityMessage;

  @override
  State<AppPollaApp> createState() => _AppPollaAppState();
}

class _AppPollaAppState extends State<AppPollaApp> {
  late final AppRouter _appRouter;

  @override
  void initState() {
    super.initState();
    _appRouter = sl<AppRouter>();

    if (widget.showIntegrityWarning && widget.integrityMessage != null) {
      // Show integrity warning after first frame
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showIntegrityMessage(widget.integrityMessage!);
      });
    }
  }

  void _showIntegrityMessage(String message) {
    final context = _appRouter.router.routerDelegate.navigatorKey.currentContext;
    if (context != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 6),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<CompetitionBloc>(
          create: (_) => sl<CompetitionBloc>(),
        ),
        BlocProvider<PollaBloc>(
          create: (_) => sl<PollaBloc>(),
        ),
      ],
      child: MaterialApp.router(
        title: 'App Polla',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
          useMaterial3: true,
        ),
        routerConfig: _appRouter.router,
      ),
    );
  }
}

/// Splash screen shown during app initialization.
///
/// Displays the app logo/name and a loading indicator while
/// Hive, encryption, and integrity validation complete.
class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Colors.green.shade700,
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.sports_soccer,
                size: 80,
                color: Colors.white,
              ),
              SizedBox(height: 24),
              Text(
                'App Polla',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Pollas deportivas entre amigos',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.white70,
                ),
              ),
              SizedBox(height: 48),
              CircularProgressIndicator(
                color: Colors.white,
              ),
              SizedBox(height: 16),
              Text(
                'Inicializando...',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white60,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Error screen shown when initialization fails.
///
/// Provides a retry button to attempt initialization again.
class _ErrorScreen extends StatelessWidget {
  const _ErrorScreen({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 64,
                  color: Colors.red,
                ),
                const SizedBox(height: 24),
                const Text(
                  'Error de Inicialización',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14, color: Colors.grey),
                ),
                const SizedBox(height: 32),
                ElevatedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

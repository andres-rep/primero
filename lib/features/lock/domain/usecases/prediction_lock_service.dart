import 'dart:async';

import 'package:equatable/equatable.dart';

import 'package:app_polla/features/live_score/domain/entities/match_update.dart';
import 'package:app_polla/features/live_score/domain/repositories/live_score_repository.dart';
import 'package:app_polla/features/lock/domain/usecases/manage_prediction_lock.dart';
import 'package:app_polla/features/match/domain/entities/match.dart';
import 'package:app_polla/features/match/domain/repositories/match_repository.dart';
import 'package:app_polla/features/prediction/domain/entities/prediction.dart';
import 'package:app_polla/features/prediction/domain/repositories/prediction_repository.dart';

/// Evento emitido cuando ocurre una transición de estado de bloqueo.
///
/// Contiene información sobre el partido afectado, los estados previo y nuevo,
/// y si se descartaron cambios no guardados durante la transición.
/// (Requirements 7.1, 7.2, 7.3, 7.8)
class LockTransitionEvent extends Equatable {
  /// Identificador del partido cuyo bloqueo cambió.
  final String matchId;

  /// Estado de bloqueo anterior a la transición.
  final LockStatus previousStatus;

  /// Nuevo estado de bloqueo después de la transición.
  final LockStatus newStatus;

  /// Indica si se descartaron cambios no guardados durante la transición.
  final bool unsavedChangesDiscarded;

  const LockTransitionEvent({
    required this.matchId,
    required this.previousStatus,
    required this.newStatus,
    required this.unsavedChangesDiscarded,
  });

  @override
  List<Object?> get props => [
        matchId,
        previousStatus,
        newStatus,
        unsavedChangesDiscarded,
      ];
}

/// Servicio que orquesta las transiciones de bloqueo de predicciones.
///
/// Integra el mecanismo de bloqueo ([ManagePredictionLock]) con las
/// actualizaciones de marcadores en vivo ([LiveScoreRepository]) y el
/// repositorio de predicciones ([PredictionRepository]).
///
/// Funcionalidades:
/// 1. Escucha eventos [MatchUpdate] para detectar entretiempo (halfTime).
/// 2. Verifica periódicamente la hora actual contra las horas programadas
///    de los partidos para activar el bloqueo 5 minutos antes del inicio.
/// 3. Cuando ocurre una transición de bloqueo, evalúa si se deben descartar
///    cambios no guardados.
/// 4. Emite [LockTransitionEvent] para que los BLoCs reaccionen.
/// 5. Actualiza el [LockStatus] de las predicciones afectadas.
///
/// (Requirements 7.1, 7.2, 7.3, 7.8)
class PredictionLockService {
  final ManagePredictionLock _managePredictionLock;
  final LiveScoreRepository _liveScoreRepository;
  final MatchRepository _matchRepository;
  final PredictionRepository _predictionRepository;

  /// Intervalo de verificación periódica del tiempo (cada 30 segundos).
  static const Duration checkInterval = Duration(seconds: 30);

  /// Controlador del stream de eventos de transición de bloqueo.
  final StreamController<LockTransitionEvent> _transitionController =
      StreamController<LockTransitionEvent>.broadcast();

  /// Mapa de estados de bloqueo actuales por matchId.
  final Map<String, LockStatus> _currentLockStates = {};

  /// Subscripciones activas a streams de MatchUpdate por matchId.
  final Map<String, StreamSubscription<MatchUpdate>> _matchSubscriptions = {};

  /// Timer para verificación periódica del tiempo.
  Timer? _periodicTimer;

  /// IDs de partidos monitoreados activamente.
  final Set<String> _monitoredMatchIds = {};

  /// ID de la polla activa (para consultar predicciones).
  String? _activePollaId;

  PredictionLockService({
    required ManagePredictionLock managePredictionLock,
    required LiveScoreRepository liveScoreRepository,
    required MatchRepository matchRepository,
    required PredictionRepository predictionRepository,
  })  : _managePredictionLock = managePredictionLock,
        _liveScoreRepository = liveScoreRepository,
        _matchRepository = matchRepository,
        _predictionRepository = predictionRepository;

  /// Stream de eventos de transición de bloqueo.
  ///
  /// Los BLoCs pueden suscribirse a este stream para reaccionar a cambios
  /// de estado de bloqueo (por ejemplo, mostrar notificaciones al usuario
  /// o actualizar la UI).
  Stream<LockTransitionEvent> get lockTransitions =>
      _transitionController.stream;

  /// Inicia el monitoreo de bloqueo para un conjunto de partidos.
  ///
  /// [matchIds] - IDs de los partidos a monitorear.
  /// [pollaId] - ID de la polla activa (para consultar predicciones).
  ///
  /// Comienza a escuchar actualizaciones de marcador en vivo y activa
  /// la verificación periódica del tiempo.
  void startMonitoring({
    required List<String> matchIds,
    required String pollaId,
  }) {
    _activePollaId = pollaId;
    _monitoredMatchIds.addAll(matchIds);

    // Suscribirse a actualizaciones de marcador para cada partido
    for (final matchId in matchIds) {
      _subscribeToMatchUpdates(matchId);
    }

    // Iniciar verificación periódica del tiempo
    _startPeriodicCheck();
  }

  /// Detiene el monitoreo de bloqueo para un partido específico.
  ///
  /// [matchId] - ID del partido a dejar de monitorear.
  void stopMonitoringMatch(String matchId) {
    _matchSubscriptions[matchId]?.cancel();
    _matchSubscriptions.remove(matchId);
    _monitoredMatchIds.remove(matchId);
    _currentLockStates.remove(matchId);

    // Si no quedan partidos monitoreados, detener el timer
    if (_monitoredMatchIds.isEmpty) {
      _stopPeriodicCheck();
    }
  }

  /// Detiene todo el monitoreo y libera recursos.
  void dispose() {
    _stopPeriodicCheck();
    for (final subscription in _matchSubscriptions.values) {
      subscription.cancel();
    }
    _matchSubscriptions.clear();
    _monitoredMatchIds.clear();
    _currentLockStates.clear();
    _transitionController.close();
  }

  /// Suscribe al stream de actualizaciones de un partido.
  void _subscribeToMatchUpdates(String matchId) {
    // Cancelar suscripción previa si existe
    _matchSubscriptions[matchId]?.cancel();

    final subscription = _liveScoreRepository.watchMatch(matchId).listen(
      (update) => _handleMatchUpdate(update),
      onError: (_) {
        // Errores en el stream no interrumpen el monitoreo;
        // la verificación periódica sigue activa como fallback.
      },
    );

    _matchSubscriptions[matchId] = subscription;
  }

  /// Maneja una actualización de marcador en vivo.
  ///
  /// Detecta transiciones de estado (especialmente halfTime) y evalúa
  /// si el estado de bloqueo debe cambiar.
  Future<void> _handleMatchUpdate(MatchUpdate update) async {
    final matchResult = await _matchRepository.getMatchById(update.matchId);

    matchResult.fold(
      (_) {
        // No se pudo obtener el partido; se reintentará en el próximo ciclo.
      },
      (match) {
        // Crear un Match actualizado con el status del MatchUpdate
        final updatedMatch = Match(
          id: match.id,
          competitionId: match.competitionId,
          phaseId: match.phaseId,
          homeTeam: match.homeTeam,
          awayTeam: match.awayTeam,
          scheduledAt: match.scheduledAt,
          status: update.status,
          result: match.result,
          isEnabled: match.isEnabled,
        );

        _evaluateLockTransition(updatedMatch, DateTime.now());
      },
    );
  }

  /// Inicia la verificación periódica del tiempo.
  void _startPeriodicCheck() {
    _periodicTimer?.cancel();
    _periodicTimer = Timer.periodic(checkInterval, (_) {
      _checkAllMatches();
    });

    // Ejecutar una verificación inmediata al iniciar
    _checkAllMatches();
  }

  /// Detiene la verificación periódica.
  void _stopPeriodicCheck() {
    _periodicTimer?.cancel();
    _periodicTimer = null;
  }

  /// Verifica el estado de bloqueo de todos los partidos monitoreados.
  Future<void> _checkAllMatches() async {
    final now = DateTime.now();

    for (final matchId in _monitoredMatchIds.toList()) {
      final matchResult = await _matchRepository.getMatchById(matchId);

      matchResult.fold(
        (_) {
          // No se pudo obtener el partido; se reintentará en el próximo ciclo.
        },
        (match) {
          _evaluateLockTransition(match, now);
        },
      );
    }
  }

  /// Evalúa si debe ocurrir una transición de bloqueo para un partido.
  ///
  /// Compara el estado de bloqueo calculado con el estado actual almacenado.
  /// Si hay una transición, emite un [LockTransitionEvent] y actualiza
  /// las predicciones afectadas.
  void _evaluateLockTransition(Match match, DateTime now) {
    final newStatus = _managePredictionLock.calculateLockStatus(match, now);
    final previousStatus =
        _currentLockStates[match.id] ?? LockStatus.unlocked;

    // Solo procesar si hay un cambio de estado
    if (newStatus == previousStatus) return;

    // Determinar si se deben descartar cambios no guardados
    final shouldDiscard = _managePredictionLock.shouldDiscardUnsavedChanges(
      previousStatus,
      newStatus,
    );

    // Actualizar el estado almacenado
    _currentLockStates[match.id] = newStatus;

    // Emitir evento de transición
    final event = LockTransitionEvent(
      matchId: match.id,
      previousStatus: previousStatus,
      newStatus: newStatus,
      unsavedChangesDiscarded: shouldDiscard,
    );
    _transitionController.add(event);

    // Actualizar predicciones afectadas en el repositorio
    _updatePredictionLockStatus(match.id, newStatus);
  }

  /// Actualiza el lockStatus de todas las predicciones de un partido.
  Future<void> _updatePredictionLockStatus(
    String matchId,
    LockStatus newStatus,
  ) async {
    final pollaId = _activePollaId;
    if (pollaId == null) return;

    final predictionsResult = await _predictionRepository.getPredictionsByMatch(
      matchId: matchId,
      pollaId: pollaId,
    );

    predictionsResult.fold(
      (_) {
        // No se pudieron obtener las predicciones; se reintentará.
      },
      (predictions) async {
        for (final prediction in predictions) {
          if (prediction.lockStatus != newStatus) {
            final updatedPrediction = Prediction(
              id: prediction.id,
              participantId: prediction.participantId,
              matchId: prediction.matchId,
              pollaId: prediction.pollaId,
              data: prediction.data,
              lockStatus: newStatus,
              createdAt: prediction.createdAt,
              updatedAt: DateTime.now(),
            );
            await _predictionRepository.savePrediction(updatedPrediction);
          }
        }
      },
    );
  }

  /// Inicializa el estado de bloqueo actual para un partido.
  ///
  /// Útil para establecer el estado inicial al comenzar a monitorear
  /// un partido que ya puede estar en progreso.
  Future<void> initializeLockState(String matchId) async {
    final matchResult = await _matchRepository.getMatchById(matchId);

    matchResult.fold(
      (_) {
        // No se pudo obtener el partido.
      },
      (match) {
        final status =
            _managePredictionLock.calculateLockStatus(match, DateTime.now());
        _currentLockStates[matchId] = status;
      },
    );
  }
}

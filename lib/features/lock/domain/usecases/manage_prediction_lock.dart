import 'package:app_polla/features/match/domain/entities/match.dart';
import 'package:app_polla/features/prediction/domain/entities/prediction.dart';

/// Caso de uso que gestiona la máquina de estados de bloqueo de predicciones.
///
/// La máquina de estados sigue el flujo:
///   unlocked → lockedFirstHalf → unlockedHalfTime → lockedDefinitive
///
/// Las transiciones son monotónicas excepto el desbloqueo de entretiempo.
/// (Requirements 7.1, 7.2, 7.3, 7.5, 7.6, 7.7, 7.8)
class ManagePredictionLock {
  /// Tiempo antes del inicio del partido en que se activa el bloqueo.
  static const Duration lockBeforeStart = Duration(minutes: 5);

  /// Tiempo de gracia para el desbloqueo de entretiempo (30 segundos).
  static const Duration unlockTimeout = Duration(seconds: 30);

  /// Calcula el estado de bloqueo actual basado en el partido y la hora actual.
  ///
  /// Estado de la máquina:
  /// - `unlocked`: tiempo actual < matchStart - 5min
  /// - `lockedFirstHalf`: tiempo actual >= matchStart - 5min AND partido no
  ///   está en entretiempo AND no está en segundo tiempo
  /// - `unlockedHalfTime`: partido está en entretiempo (halfTime)
  /// - `lockedDefinitive`: partido está en segundo tiempo (live después de
  ///   halfTime) O partido está finalizado
  LockStatus calculateLockStatus(Match match, DateTime now) {
    final matchStart = match.scheduledAt;
    final lockTime = matchStart.subtract(lockBeforeStart);

    // Si el partido ya terminó o fue pospuesto, bloqueo definitivo
    if (match.status == MatchStatus.finished ||
        match.status == MatchStatus.postponed) {
      return LockStatus.lockedDefinitive;
    }

    // Si estamos antes del tiempo de bloqueo, desbloqueado
    if (now.isBefore(lockTime)) {
      return LockStatus.unlocked;
    }

    // Si el partido está en entretiempo, desbloqueo temporal
    if (match.status == MatchStatus.halfTime) {
      return LockStatus.unlockedHalfTime;
    }

    // Si el partido está en vivo (y no en entretiempo), es segundo tiempo
    // → bloqueo definitivo
    if (match.status == MatchStatus.live) {
      return LockStatus.lockedDefinitive;
    }

    // Caso por defecto: tiempo >= lockTime pero partido aún no inicia
    // (status == scheduled) → bloqueo de primer tiempo
    return LockStatus.lockedFirstHalf;
  }

  /// Determina si se deben descartar los cambios no guardados al
  /// transicionar entre estados de bloqueo.
  ///
  /// Retorna `true` cuando se transiciona de un estado desbloqueado
  /// (unlocked o unlockedHalfTime) a un estado bloqueado
  /// (lockedFirstHalf o lockedDefinitive).
  /// (Requirement 7.8)
  bool shouldDiscardUnsavedChanges(
    LockStatus previousStatus,
    LockStatus newStatus,
  ) {
    final wasUnlocked = previousStatus == LockStatus.unlocked ||
        previousStatus == LockStatus.unlockedHalfTime;
    final isNowLocked = newStatus == LockStatus.lockedFirstHalf ||
        newStatus == LockStatus.lockedDefinitive;

    return wasUnlocked && isNowLocked;
  }

  /// Calcula el tiempo restante hasta el próximo desbloqueo.
  ///
  /// Retorna `null` si no hay un próximo desbloqueo (bloqueo definitivo
  /// o ya está desbloqueado).
  ///
  /// - Si está en `lockedFirstHalf`: retorna null (no se puede predecir
  ///   cuándo será el entretiempo exactamente, depende del partido en vivo)
  /// - Si está en `unlocked`: retorna null (ya está desbloqueado)
  /// - Si está en `unlockedHalfTime`: retorna null (ya está desbloqueado)
  /// - Si está en `lockedDefinitive`: retorna null (no hay desbloqueo)
  ///
  /// Nota: Para el caso de `lockedFirstHalf`, el próximo desbloqueo depende
  /// de cuándo el partido entre en entretiempo, lo cual es un evento externo.
  /// Por lo tanto retornamos null indicando que no se puede calcular un
  /// tiempo exacto. La UI puede mostrar "Se desbloqueará en el entretiempo"
  /// como mensaje informativo (Requirement 7.6).
  Duration? getTimeUntilNextUnlock(Match match, DateTime now) {
    final currentStatus = calculateLockStatus(match, now);

    switch (currentStatus) {
      case LockStatus.unlocked:
        // Ya está desbloqueado, no hay "próximo" desbloqueo
        return null;
      case LockStatus.lockedFirstHalf:
        // El próximo desbloqueo es el entretiempo, pero no podemos
        // calcular cuándo exactamente (depende del evento en vivo).
        // Retornamos null; la UI debe mostrar mensaje informativo.
        return null;
      case LockStatus.unlockedHalfTime:
        // Ya está desbloqueado (entretiempo), no hay "próximo" desbloqueo
        return null;
      case LockStatus.lockedDefinitive:
        // No hay próximo desbloqueo
        return null;
    }
  }
}

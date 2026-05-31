import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/prediction.dart';

/// Interfaz abstracta del repositorio de predicciones.
///
/// Define las operaciones disponibles para persistir y recuperar
/// predicciones de los participantes en una polla.
///
/// Requirement 4.1: Evaluar predicciones en múltiples categorías.
/// Requirement 10.1: Almacenamiento cifrado AES-256.
/// Requirement 10.2: Datos almacenados exclusivamente en el dispositivo.
abstract class PredictionRepository {
  /// Guarda o actualiza una predicción en el almacenamiento local cifrado.
  ///
  /// Si ya existe una predicción con el mismo [Prediction.id], se actualiza.
  /// Si no existe, se crea una nueva entrada.
  ///
  /// Retorna la predicción guardada en caso de éxito, o un [Failure]
  /// si la operación de almacenamiento falla.
  Future<Either<Failure, Prediction>> savePrediction(Prediction prediction);

  /// Obtiene todas las predicciones de un participante en una polla.
  ///
  /// [participantId] - Identificador del participante.
  /// [pollaId] - Identificador de la polla.
  ///
  /// Retorna la lista de predicciones del participante en la polla,
  /// o un [Failure] si la operación falla.
  Future<Either<Failure, List<Prediction>>> getPredictions({
    required String participantId,
    required String pollaId,
  });

  /// Obtiene todas las predicciones registradas para un partido específico
  /// dentro de una polla.
  ///
  /// [matchId] - Identificador del partido.
  /// [pollaId] - Identificador de la polla.
  ///
  /// Retorna la lista de predicciones para el partido en la polla,
  /// o un [Failure] si la operación falla.
  Future<Either<Failure, List<Prediction>>> getPredictionsByMatch({
    required String matchId,
    required String pollaId,
  });
}

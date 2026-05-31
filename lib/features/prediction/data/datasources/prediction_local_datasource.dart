import 'package:hive/hive.dart';

import '../../../../core/error/exceptions.dart';
import '../models/prediction_model.dart';

/// Abstract interface for the prediction local datasource.
///
/// Defines operations for persisting and retrieving prediction data
/// from the encrypted Hive box.
///
/// Requirement 10.1: All data encrypted with AES-256.
/// Requirement 10.2: Data stored exclusively on device.
abstract class PredictionLocalDataSource {
  /// Saves or updates a prediction in the encrypted box.
  ///
  /// Uses the prediction's [PredictionModel.id] as the key.
  /// Throws [StorageException] if the operation fails.
  Future<void> savePrediction(PredictionModel prediction);

  /// Retrieves all predictions for a participant in a specific polla.
  ///
  /// Throws [StorageException] if the operation fails.
  Future<List<PredictionModel>> getPredictions({
    required String participantId,
    required String pollaId,
  });

  /// Retrieves all predictions for a specific match within a polla.
  ///
  /// Throws [StorageException] if the operation fails.
  Future<List<PredictionModel>> getPredictionsByMatch({
    required String matchId,
    required String pollaId,
  });

  /// Retrieves a single prediction by its ID.
  ///
  /// Returns null if not found.
  /// Throws [StorageException] if the operation fails.
  Future<PredictionModel?> getPredictionById(String predictionId);
}

/// Implementation of [PredictionLocalDataSource] using an encrypted Hive box.
///
/// The box is opened with AES-256 encryption via [HiveAesCipher].
/// TypeId: 1 (as defined in the design document — `predictions` box).
class PredictionLocalDataSourceImpl implements PredictionLocalDataSource {
  final Box<PredictionModel> predictionBox;

  const PredictionLocalDataSourceImpl({
    required this.predictionBox,
  });

  @override
  Future<void> savePrediction(PredictionModel prediction) async {
    try {
      await predictionBox.put(prediction.id, prediction);
    } catch (e) {
      throw StorageException(
        'Error al guardar la predicción: ${e.toString()}',
      );
    }
  }

  @override
  Future<List<PredictionModel>> getPredictions({
    required String participantId,
    required String pollaId,
  }) async {
    try {
      return predictionBox.values
          .where(
            (p) => p.participantId == participantId && p.pollaId == pollaId,
          )
          .toList();
    } catch (e) {
      throw StorageException(
        'Error al obtener las predicciones: ${e.toString()}',
      );
    }
  }

  @override
  Future<List<PredictionModel>> getPredictionsByMatch({
    required String matchId,
    required String pollaId,
  }) async {
    try {
      return predictionBox.values
          .where(
            (p) => p.matchId == matchId && p.pollaId == pollaId,
          )
          .toList();
    } catch (e) {
      throw StorageException(
        'Error al obtener las predicciones del partido: ${e.toString()}',
      );
    }
  }

  @override
  Future<PredictionModel?> getPredictionById(String predictionId) async {
    try {
      return predictionBox.get(predictionId);
    } catch (e) {
      throw StorageException(
        'Error al obtener la predicción: ${e.toString()}',
      );
    }
  }
}

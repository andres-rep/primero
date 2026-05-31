import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../../../../features/competition/domain/repositories/polla_repository.dart';
import '../entities/manual_score_input.dart';
import '../entities/score_input_mode.dart';
import '../repositories/live_score_repository.dart';
import 'manual_score_validator.dart';

/// Parameters required by [SubmitManualScore] use case.
class SubmitManualScoreParams extends Equatable {
  /// The polla where the score is being submitted.
  final String pollaId;

  /// The ID of the user attempting to submit the score.
  final String userId;

  /// The manual score input data to submit.
  final ManualScoreInput input;

  const SubmitManualScoreParams({
    required this.pollaId,
    required this.userId,
    required this.input,
  });

  @override
  List<Object?> get props => [pollaId, userId, input];
}

/// Use case for submitting a manually entered match score.
///
/// Verifies that:
/// 1. The user is the admin of the polla (Requirement 6.10).
/// 2. The polla is configured in manual mode (Requirement 6.10).
/// 3. The input data contains valid non-negative integers (Requirement 6.11).
/// 4. Delegates to the repository for persistence.
///
/// The scoring engine uses the same calculation logic regardless of whether
/// the score was entered manually or obtained from the API (Requirement 6.13).
class SubmitManualScore implements UseCase<void, SubmitManualScoreParams> {
  final LiveScoreRepository liveScoreRepository;
  final PollaRepository pollaRepository;

  const SubmitManualScore({
    required this.liveScoreRepository,
    required this.pollaRepository,
  });

  @override
  Future<Either<Failure, void>> call(SubmitManualScoreParams params) async {
    // 1. Verify the user is the admin of the polla
    final pollaResult = await pollaRepository.getPolla(params.pollaId);

    return pollaResult.fold(
      Left.new,
      (polla) async {
        if (polla.adminId != params.userId) {
          return const Left(
            ManualScoreFailure(
              'Solo el administrador de la polla puede ingresar marcadores',
              type: ManualScoreFailureType.notAdmin,
            ),
          );
        }

        // 2. Verify the polla is in manual mode
        if (polla.scoreInputMode != ScoreInputMode.manual) {
          return const Left(
            ManualScoreFailure(
              'La polla está configurada en modo automático',
              type: ManualScoreFailureType.wrongMode,
            ),
          );
        }

        // 3. Validate input data (non-negative integers)
        final validationResult = ManualScoreValidator.validate(params.input);

        return validationResult.fold(
          (validationFailure) => Left(
            ManualScoreFailure(
              validationFailure.message,
              type: ManualScoreFailureType.invalidValues,
              fieldErrors: validationFailure.fieldErrors,
            ),
          ),
          // 4. Delegate to repository for persistence
          (_) => liveScoreRepository.submitManualScore(params.input),
        );
      },
    );
  }
}

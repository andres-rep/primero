import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/manual_score_input.dart';

/// Validates manual score input data ensuring all numeric fields are non-negative integers.
///
/// Used by [SubmitManualScore] to verify that the administrator's input
/// contains valid values before persisting the score.
///
/// Requirement 6.11: Reject non-numeric or negative values with specific error messages.
class ManualScoreValidator {
  /// Validates all numeric fields in [input] are >= 0.
  ///
  /// Returns [Right] with the validated [ManualScoreInput] if all fields are valid.
  /// Returns [Left] with a [ValidationFailure] containing field-specific error messages
  /// if any field has a negative value.
  static Either<ValidationFailure, ManualScoreInput> validate(
    ManualScoreInput input,
  ) {
    final errors = <String, String>{};

    if (input.homeFirstHalf < 0) {
      errors['homeFirstHalf'] = 'Debe ser >= 0';
    }
    if (input.awayFirstHalf < 0) {
      errors['awayFirstHalf'] = 'Debe ser >= 0';
    }
    if (input.homeSecondHalf < 0) {
      errors['homeSecondHalf'] = 'Debe ser >= 0';
    }
    if (input.awaySecondHalf < 0) {
      errors['awaySecondHalf'] = 'Debe ser >= 0';
    }
    if (input.yellowCards < 0) {
      errors['yellowCards'] = 'Debe ser >= 0';
    }
    if (input.redCards < 0) {
      errors['redCards'] = 'Debe ser >= 0';
    }

    if (errors.isNotEmpty) {
      return Left(
        ValidationFailure(
          'Los valores deben ser números enteros no negativos',
          fieldErrors: errors,
        ),
      );
    }

    return Right(input);
  }
}

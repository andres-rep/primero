import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../error/failures.dart';

/// Generic abstract class for all use cases in the application.
///
/// [Type] is the return type on success.
/// [Params] is the parameter type required by the use case.
///
/// Each use case encapsulates a single piece of business logic
/// and returns an [Either] with a [Failure] on the left side
/// or the success value on the right side.
// ignore: avoid_types_as_parameter_names
abstract class UseCase<Type, Params> {
  Future<Either<Failure, Type>> call(Params params);
}

/// Use this class when a use case does not require any parameters.
class NoParams extends Equatable {
  const NoParams();

  @override
  List<Object?> get props => [];
}

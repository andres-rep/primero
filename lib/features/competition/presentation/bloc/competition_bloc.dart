import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/usecases/usecase.dart';
import '../../domain/entities/competition.dart';
import '../../domain/usecases/get_available_competitions.dart';
import '../../domain/usecases/get_competition_details.dart';

// ──────────────────────────────────────────────
// Events
// ──────────────────────────────────────────────

/// Base class for all competition events.
abstract class CompetitionEvent extends Equatable {
  const CompetitionEvent();

  @override
  List<Object?> get props => [];
}

/// Event to load the list of available competitions.
///
/// Requirement 1.1: Selección de competiciones oficiales.
class LoadCompetitions extends CompetitionEvent {
  const LoadCompetitions();
}

/// Event to select a specific competition and load its details.
///
/// Requirement 1.3: Mostrar fases disponibles de una competición.
class SelectCompetition extends CompetitionEvent {
  final String competitionId;

  const SelectCompetition(this.competitionId);

  @override
  List<Object?> get props => [competitionId];
}

// ──────────────────────────────────────────────
// States
// ──────────────────────────────────────────────

/// Base class for all competition states.
abstract class CompetitionState extends Equatable {
  const CompetitionState();

  @override
  List<Object?> get props => [];
}

/// Initial state before any data is loaded.
class CompetitionInitial extends CompetitionState {
  const CompetitionInitial();
}

/// State while competitions are being loaded.
class CompetitionLoading extends CompetitionState {
  const CompetitionLoading();
}

/// State when the list of available competitions has been loaded.
class CompetitionsLoaded extends CompetitionState {
  final List<Competition> competitions;

  const CompetitionsLoaded(this.competitions);

  @override
  List<Object?> get props => [competitions];
}

/// State when a specific competition's details have been loaded.
class CompetitionDetailLoaded extends CompetitionState {
  final Competition competition;

  const CompetitionDetailLoaded(this.competition);

  @override
  List<Object?> get props => [competition];
}

/// State when an error occurs during competition operations.
class CompetitionError extends CompetitionState {
  final String message;

  const CompetitionError(this.message);

  @override
  List<Object?> get props => [message];
}

// ──────────────────────────────────────────────
// BLoC
// ──────────────────────────────────────────────

/// BLoC that manages competition state.
///
/// Handles loading the list of available competitions and
/// fetching details for a selected competition.
///
/// Requirements: 1.1, 1.3
class CompetitionBloc extends Bloc<CompetitionEvent, CompetitionState> {
  final GetAvailableCompetitions getAvailableCompetitions;
  final GetCompetitionDetails getCompetitionDetails;

  CompetitionBloc({
    required this.getAvailableCompetitions,
    required this.getCompetitionDetails,
  }) : super(const CompetitionInitial()) {
    on<LoadCompetitions>(_onLoadCompetitions);
    on<SelectCompetition>(_onSelectCompetition);
  }

  Future<void> _onLoadCompetitions(
    LoadCompetitions event,
    Emitter<CompetitionState> emit,
  ) async {
    emit(const CompetitionLoading());

    final result = await getAvailableCompetitions(const NoParams());

    result.fold(
      (failure) => emit(CompetitionError(failure.message)),
      (competitions) => emit(CompetitionsLoaded(competitions)),
    );
  }

  Future<void> _onSelectCompetition(
    SelectCompetition event,
    Emitter<CompetitionState> emit,
  ) async {
    emit(const CompetitionLoading());

    final result = await getCompetitionDetails(event.competitionId);

    result.fold(
      (failure) => emit(CompetitionError(failure.message)),
      (competition) => emit(CompetitionDetailLoaded(competition)),
    );
  }
}

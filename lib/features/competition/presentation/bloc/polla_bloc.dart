import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/participant.dart';
import '../../domain/entities/polla.dart';
import '../../domain/usecases/create_polla.dart';
import '../../domain/usecases/register_participant.dart';
import '../../domain/repositories/polla_repository.dart';

// --- Events ---

/// Base class for all polla-related events.
abstract class PollaEvent extends Equatable {
  const PollaEvent();

  @override
  List<Object?> get props => [];
}

/// Event to create a new polla.
class CreatePollaEvent extends PollaEvent {
  final String name;
  final String competitionId;
  final String adminId;
  final int maxParticipants;
  final String scoreInputMode;

  const CreatePollaEvent({
    required this.name,
    required this.competitionId,
    required this.adminId,
    required this.maxParticipants,
    this.scoreInputMode = 'manual',
  });

  @override
  List<Object?> get props => [
        name,
        competitionId,
        adminId,
        maxParticipants,
        scoreInputMode,
      ];
}

/// Event to join an existing polla.
class JoinPollaEvent extends PollaEvent {
  final String pollaId;
  final String participantName;

  const JoinPollaEvent({
    required this.pollaId,
    required this.participantName,
  });

  @override
  List<Object?> get props => [pollaId, participantName];
}

/// Event to load participants of a polla.
class LoadParticipantsEvent extends PollaEvent {
  final String pollaId;

  const LoadParticipantsEvent({required this.pollaId});

  @override
  List<Object?> get props => [pollaId];
}

// --- States ---

/// Base class for all polla-related states.
abstract class PollaState extends Equatable {
  const PollaState();

  @override
  List<Object?> get props => [];
}

/// Initial state before any action is taken.
class PollaInitial extends PollaState {
  const PollaInitial();
}

/// Loading state while an operation is in progress.
class PollaLoading extends PollaState {
  const PollaLoading();
}

/// State emitted when a polla is successfully created.
class PollaCreated extends PollaState {
  final Polla polla;

  const PollaCreated(this.polla);

  @override
  List<Object?> get props => [polla];
}

/// State emitted when a participant successfully joins a polla.
class PollaJoined extends PollaState {
  final Participant participant;

  const PollaJoined(this.participant);

  @override
  List<Object?> get props => [participant];
}

/// State emitted when participants are loaded successfully.
class ParticipantsLoaded extends PollaState {
  final List<Participant> participants;

  const ParticipantsLoaded(this.participants);

  @override
  List<Object?> get props => [participants];
}

/// State emitted when an error occurs.
class PollaError extends PollaState {
  final String message;

  const PollaError(this.message);

  @override
  List<Object?> get props => [message];
}

// --- BLoC ---

/// BLoC that manages polla creation, participant registration,
/// and participant listing.
///
/// Requirements: 3.1, 3.5, 6.1
class PollaBloc extends Bloc<PollaEvent, PollaState> {
  final CreatePolla createPolla;
  final RegisterParticipant registerParticipant;
  final PollaRepository pollaRepository;

  PollaBloc({
    required this.createPolla,
    required this.registerParticipant,
    required this.pollaRepository,
  }) : super(const PollaInitial()) {
    on<CreatePollaEvent>(_onCreatePolla);
    on<JoinPollaEvent>(_onJoinPolla);
    on<LoadParticipantsEvent>(_onLoadParticipants);
  }

  Future<void> _onCreatePolla(
    CreatePollaEvent event,
    Emitter<PollaState> emit,
  ) async {
    emit(const PollaLoading());

    final result = await createPolla(
      CreatePollaParams(
        name: event.name,
        competitionId: event.competitionId,
        adminId: event.adminId,
        maxParticipants: event.maxParticipants,
        scoreInputMode: event.scoreInputMode,
      ),
    );

    result.fold(
      (failure) => emit(PollaError(failure.message)),
      (polla) => emit(PollaCreated(polla)),
    );
  }

  Future<void> _onJoinPolla(
    JoinPollaEvent event,
    Emitter<PollaState> emit,
  ) async {
    emit(const PollaLoading());

    final result = await registerParticipant(
      RegisterParticipantParams(
        pollaId: event.pollaId,
        participantName: event.participantName,
      ),
    );

    result.fold(
      (failure) => emit(PollaError(failure.message)),
      (participant) => emit(PollaJoined(participant)),
    );
  }

  Future<void> _onLoadParticipants(
    LoadParticipantsEvent event,
    Emitter<PollaState> emit,
  ) async {
    emit(const PollaLoading());

    final result = await pollaRepository.getParticipants(event.pollaId);

    result.fold(
      (failure) => emit(PollaError(failure.message)),
      (participants) => emit(ParticipantsLoaded(participants)),
    );
  }
}

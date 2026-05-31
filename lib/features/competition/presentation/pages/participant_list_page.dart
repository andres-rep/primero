import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/participant.dart';
import '../bloc/polla_bloc.dart';

/// Page that displays the list of registered participants in a polla.
///
/// Shows each participant's name and join date.
///
/// Requirements: 3.5
class ParticipantListPage extends StatelessWidget {
  /// The ID of the polla whose participants to display.
  final String pollaId;

  /// The name of the polla (for display in the app bar).
  final String pollaName;

  const ParticipantListPage({
    super.key,
    required this.pollaId,
    required this.pollaName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Participantes - $pollaName'),
      ),
      body: BlocBuilder<PollaBloc, PollaState>(
        builder: (context, state) {
          if (state is PollaLoading) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (state is PollaError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 48,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    state.message,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 16),
                  FilledButton.tonal(
                    onPressed: () {
                      context
                          .read<PollaBloc>()
                          .add(LoadParticipantsEvent(pollaId: pollaId));
                    },
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            );
          }

          if (state is ParticipantsLoaded) {
            final participants = state.participants;

            if (participants.isEmpty) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.group_off,
                      size: 48,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'No hay participantes registrados',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16.0),
              itemCount: participants.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final participant = participants[index];
                return _ParticipantTile(
                  participant: participant,
                  index: index + 1,
                );
              },
            );
          }

          // Initial state — trigger load
          return const Center(
            child: CircularProgressIndicator(),
          );
        },
      ),
    );
  }
}

class _ParticipantTile extends StatelessWidget {
  final Participant participant;
  final int index;

  const _ParticipantTile({
    required this.participant,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        child: Text('$index'),
      ),
      title: Text(participant.name),
      subtitle: Text(
        'Registrado: ${_formatDate(participant.joinedAt)}',
      ),
    );
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year;
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$day/$month/$year $hour:$minute';
  }
}

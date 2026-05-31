import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/competition.dart';
import '../bloc/competition_bloc.dart';

/// Page that displays the list of available competitions.
///
/// Shows competitions as Material 3 cards with icons representing
/// each competition type (World Cup, Champions League, etc.).
///
/// Requirement 1.1: Selección de competiciones oficiales.
class CompetitionListPage extends StatelessWidget {
  const CompetitionListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Competiciones'),
        centerTitle: true,
      ),
      body: BlocBuilder<CompetitionBloc, CompetitionState>(
        builder: (context, state) {
          if (state is CompetitionInitial) {
            // Trigger load on first build.
            context.read<CompetitionBloc>().add(const LoadCompetitions());
            return const Center(child: CircularProgressIndicator());
          }

          if (state is CompetitionLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is CompetitionError) {
            return _ErrorView(
              message: state.message,
              onRetry: () {
                context.read<CompetitionBloc>().add(const LoadCompetitions());
              },
            );
          }

          if (state is CompetitionsLoaded) {
            if (state.competitions.isEmpty) {
              return const _EmptyView();
            }
            return _CompetitionGrid(competitions: state.competitions);
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }
}

/// Grid of competition cards.
class _CompetitionGrid extends StatelessWidget {
  const _CompetitionGrid({required this.competitions});

  final List<Competition> competitions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: ListView.separated(
        itemCount: competitions.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          return _CompetitionCard(competition: competitions[index]);
        },
      ),
    );
  }
}

/// Card widget representing a single competition.
class _CompetitionCard extends StatelessWidget {
  const _CompetitionCard({required this.competition});

  final Competition competition;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          context.push('/competitions/${competition.id}');
        },
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              // Competition icon
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: _getCompetitionColor(competition.type)
                      .withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _getCompetitionIcon(competition.type),
                  size: 32,
                  color: _getCompetitionColor(competition.type),
                ),
              ),
              const SizedBox(width: 16),
              // Competition info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      competition.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _getCompetitionSubtitle(competition),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              // Arrow
              Icon(
                Icons.chevron_right,
                color: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Returns the icon for a given competition type.
  IconData _getCompetitionIcon(CompetitionType type) {
    switch (type) {
      case CompetitionType.worldCup:
        return Icons.public;
      case CompetitionType.championsLeague:
        return Icons.star;
      case CompetitionType.europaLeague:
        return Icons.emoji_events;
      case CompetitionType.copaSudamericana:
        return Icons.sports_soccer;
      case CompetitionType.copaLibertadores:
        return Icons.military_tech;
      case CompetitionType.custom:
        return Icons.edit_calendar;
    }
  }

  /// Returns the accent color for a given competition type.
  Color _getCompetitionColor(CompetitionType type) {
    switch (type) {
      case CompetitionType.worldCup:
        return const Color(0xFF1565C0); // Blue
      case CompetitionType.championsLeague:
        return const Color(0xFF1A237E); // Dark Blue
      case CompetitionType.europaLeague:
        return const Color(0xFFFF6F00); // Orange
      case CompetitionType.copaSudamericana:
        return const Color(0xFFD32F2F); // Red
      case CompetitionType.copaLibertadores:
        return const Color(0xFF2E7D32); // Green
      case CompetitionType.custom:
        return const Color(0xFF6A1B9A); // Purple
    }
  }

  /// Returns a subtitle string for the competition card.
  String _getCompetitionSubtitle(Competition competition) {
    final phaseCount = competition.phases.length;
    if (phaseCount == 0) {
      return _getCompetitionTypeName(competition.type);
    }
    return '${_getCompetitionTypeName(competition.type)} · $phaseCount fases';
  }

  /// Returns a human-readable name for the competition type.
  String _getCompetitionTypeName(CompetitionType type) {
    switch (type) {
      case CompetitionType.worldCup:
        return 'Copa del Mundo';
      case CompetitionType.championsLeague:
        return 'Champions League';
      case CompetitionType.europaLeague:
        return 'Europa League';
      case CompetitionType.copaSudamericana:
        return 'Copa Sudamericana';
      case CompetitionType.copaLibertadores:
        return 'Copa Libertadores';
      case CompetitionType.custom:
        return 'Personalizado';
    }
  }
}

/// View shown when there are no competitions available.
class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.sports_soccer_outlined,
            size: 64,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 16),
          Text(
            'No hay competiciones disponibles',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }
}

/// View shown when an error occurs loading competitions.
class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}

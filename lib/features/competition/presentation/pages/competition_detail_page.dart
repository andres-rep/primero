import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/competition.dart';
import '../../domain/entities/phase.dart';
import '../bloc/competition_bloc.dart';

/// Page that displays the details of a selected competition.
///
/// Shows the competition name, type, date range, and a list of
/// its phases (groups, round of 16, quarter finals, etc.).
///
/// Requirement 1.3: Mostrar fases disponibles de una competición.
class CompetitionDetailPage extends StatelessWidget {
  const CompetitionDetailPage({
    super.key,
    required this.competitionId,
    this.pollaId,
  });

  final String competitionId;
  final String? pollaId;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CompetitionBloc, CompetitionState>(
      builder: (context, state) {
        // If we arrive here without the detail loaded, trigger the load.
        if (state is! CompetitionDetailLoaded &&
            state is! CompetitionLoading &&
            state is! CompetitionError) {
          context
              .read<CompetitionBloc>()
              .add(SelectCompetition(competitionId));
        }

        if (state is CompetitionLoading) {
          return Scaffold(
            appBar: AppBar(title: const Text('Competición')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        if (state is CompetitionError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Competición')),
            body: _DetailErrorView(
              message: state.message,
              onRetry: () {
                context
                    .read<CompetitionBloc>()
                    .add(SelectCompetition(competitionId));
              },
            ),
          );
        }

        if (state is CompetitionDetailLoaded) {
          return _CompetitionDetailContent(
            competition: state.competition,
            pollaId: pollaId,
          );
        }

        return Scaffold(
          appBar: AppBar(title: const Text('Competición')),
          body: const Center(child: CircularProgressIndicator()),
        );
      },
    );
  }
}

/// Main content of the competition detail page.
class _CompetitionDetailContent extends StatelessWidget {
  const _CompetitionDetailContent({required this.competition, this.pollaId});

  final Competition competition;
  final String? pollaId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(competition.name),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // Header card with competition info
          _CompetitionHeaderCard(competition: competition),
          const SizedBox(height: 24),
          // Phases section
          Text(
            'Fases del Torneo',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          if (competition.phases.isEmpty)
            _NoPhasesView()
          else
            ...competition.phases.map(
              (phase) => Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: _PhaseCard(
                  phase: phase,
                  pollaId: pollaId,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Header card showing competition overview information.
class _CompetitionHeaderCard extends StatelessWidget {
  const _CompetitionHeaderCard({required this.competition});

  final Competition competition;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      elevation: 0,
      color: colorScheme.primaryContainer.withValues(alpha: 0.3),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            Icon(
              _getCompetitionIcon(competition.type),
              size: 48,
              color: colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              competition.name,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              _formatDateRange(competition.startDate, competition.endDate),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Chip(
              label: Text(_getCompetitionTypeName(competition.type)),
              backgroundColor: colorScheme.secondaryContainer,
              side: BorderSide.none,
            ),
          ],
        ),
      ),
    );
  }

  String _formatDateRange(DateTime start, DateTime end) {
    final startStr = '${start.day}/${start.month}/${start.year}';
    final endStr = '${end.day}/${end.month}/${end.year}';
    return '$startStr - $endStr';
  }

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

/// Card widget representing a single phase of the competition.
class _PhaseCard extends StatelessWidget {
  const _PhaseCard({required this.phase, this.pollaId});

  final Phase phase;
  final String? pollaId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        onTap: () {
          var target = '/matches/${phase.id}';
          if (pollaId != null && pollaId!.isNotEmpty) {
            target = '$target?pollaId=$pollaId';
          }
          context.go(target);
        },
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: colorScheme.tertiaryContainer,
          child: Text(
            '${phase.order}',
            style: TextStyle(
              color: colorScheme.onTertiaryContainer,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          phase.name,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
        subtitle: Text(
          _getPhaseTypeName(phase.type),
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        trailing: Icon(
          _getPhaseIcon(phase.type),
          color: colorScheme.primary,
        ),
      ),
    );
  }

  /// Returns a human-readable name for the phase type.
  String _getPhaseTypeName(PhaseType type) {
    switch (type) {
      case PhaseType.groups:
        return 'Fase de Grupos';
      case PhaseType.roundOf16:
        return 'Octavos de Final';
      case PhaseType.quarterFinals:
        return 'Cuartos de Final';
      case PhaseType.semiFinals:
        return 'Semifinales';
      case PhaseType.final_:
        return 'Final';
    }
  }

  /// Returns an icon for the phase type.
  IconData _getPhaseIcon(PhaseType type) {
    switch (type) {
      case PhaseType.groups:
        return Icons.grid_view;
      case PhaseType.roundOf16:
        return Icons.account_tree;
      case PhaseType.quarterFinals:
        return Icons.account_tree;
      case PhaseType.semiFinals:
        return Icons.account_tree;
      case PhaseType.final_:
        return Icons.emoji_events;
    }
  }
}

/// View shown when the competition has no phases.
class _NoPhasesView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            Icon(
              Icons.info_outline,
              size: 40,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              'No hay fases configuradas para esta competición',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Error view for the detail page.
class _DetailErrorView extends StatelessWidget {
  const _DetailErrorView({required this.message, required this.onRetry});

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

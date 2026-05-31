import 'package:app_polla/injection_container.dart';
import 'package:app_polla/features/match/domain/entities/match.dart' as match_entity;
import 'package:app_polla/features/match/domain/usecases/get_matches_by_phase.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Page that lists matches for a specific phase.
///
/// Uses the [GetMatchesByPhase] use case to load matches from the repository.
class MatchListPage extends StatefulWidget {
  const MatchListPage({super.key, required this.phaseId, this.pollaId});

  final String phaseId;
  final String? pollaId;

  @override
  State<MatchListPage> createState() => _MatchListPageState();
}

class _MatchListPageState extends State<MatchListPage> {
  bool _isLoading = true;
  String? _error;
  List<match_entity.Match> _matches = [];

  @override
  void initState() {
    super.initState();
    _loadMatches();
  }

  Future<void> _loadMatches() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final result = await sl<GetMatchesByPhase>()(
      GetMatchesByPhaseParams(phaseId: widget.phaseId),
    );

    result.fold(
      (failure) {
        setState(() {
          _error = failure.message;
          _isLoading = false;
        });
      },
      (matches) {
        setState(() {
          _matches = matches;
          _isLoading = false;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Partidos - Fase ${widget.phaseId}'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? _ErrorView(message: _error!, onRetry: _loadMatches)
                : _matches.isEmpty
                    ? const _EmptyState()
                    : ListView.separated(
                        itemCount: _matches.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final match = _matches[index];
                          return _MatchCard(
                            match: match,
                            phaseId: widget.phaseId,
                            pollaId: widget.pollaId,
                          );
                        },
                      ),
      ),
    );
  }
}

class _MatchCard extends StatelessWidget {
  const _MatchCard({required this.match, required this.phaseId, this.pollaId});

  final match_entity.Match match;
  final String phaseId;
  final String? pollaId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        title: Text(
          '${match.homeTeam.name} vs ${match.awayTeam.name}',
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            Text('Fecha: ${_formatDateTime(match.scheduledAt)}'),
            const SizedBox(height: 4),
            Text('Estado: ${_statusLabel(match.status)}'),
            const SizedBox(height: 4),
            Text(match.isEnabled ? 'Visible' : 'Deshabilitado'),
          ],
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 18),
        onTap: () {
          var target = '/matches/$phaseId/match/${match.id}';
          if (pollaId != null && pollaId!.isNotEmpty) {
            target = '$target?pollaId=$pollaId';
          }
          context.go(target);
        },
      ),
    );
  }

  String _formatDateTime(DateTime value) {
    final day = value.day.toString().padLeft(2, '0');
    final month = value.month.toString().padLeft(2, '0');
    final year = value.year.toString();
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');
    return '$day/$month/$year • $hour:$minute';
  }

  String _statusLabel(match_entity.MatchStatus status) {
    switch (status) {
      case match_entity.MatchStatus.scheduled:
        return 'Programado';
      case match_entity.MatchStatus.live:
        return 'En vivo';
      case match_entity.MatchStatus.halfTime:
        return 'Medio tiempo';
      case match_entity.MatchStatus.finished:
        return 'Finalizado';
      case match_entity.MatchStatus.postponed:
        return 'Postergado';
    }
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.sports_soccer, size: 64, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 16),
          const Text(
            'No hay partidos para esta fase todavía.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 8),
          const Text(
            'Puedes crear partidos o habilitar los existentes desde el panel de administración.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: onRetry,
            child: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }
}

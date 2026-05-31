import 'package:app_polla/injection_container.dart';
import 'package:app_polla/features/match/domain/entities/match.dart' as match_entity;
import 'package:app_polla/features/match/domain/usecases/get_match_by_id.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Page that shows detailed information for a single match.
class MatchDetailPage extends StatefulWidget {
  const MatchDetailPage({super.key, required this.matchId, this.pollaId});

  final String matchId;
  final String? pollaId;

  @override
  State<MatchDetailPage> createState() => _MatchDetailPageState();
}

class _MatchDetailPageState extends State<MatchDetailPage> {
  bool _isLoading = true;
  String? _error;
  match_entity.Match? _match;

  @override
  void initState() {
    super.initState();
    _loadMatch();
  }

  Future<void> _loadMatch() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final result = await sl<GetMatchById>()(
      GetMatchByIdParams(matchId: widget.matchId),
    );

    result.fold(
      (failure) {
        setState(() {
          _error = failure.message;
          _isLoading = false;
        });
      },
      (match) {
        setState(() {
          _match = match;
          _isLoading = false;
        });
      },
    );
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

  Widget _buildMatchInfo() {
    final match = _match!;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${match.homeTeam.name} vs ${match.awayTeam.name}',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Chip(label: Text(_statusLabel(match.status))),
              Chip(label: Text(match.isEnabled ? 'Visible' : 'Oculto')),
            ],
          ),
          const SizedBox(height: 16),
          _InfoItem(label: 'Fecha y hora', value: _formatDateTime(match.scheduledAt)),
          const SizedBox(height: 8),
          _InfoItem(label: 'Competición', value: match.competitionId),
          const SizedBox(height: 16),
          const Text(
            'Resultado previsto',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (match.result == null)
            const Text('Aún no se ha registrado un resultado final.')
          else
            _ResultTile(match: match),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              context.goNamed(
                'predictionForm',
                pathParameters: {
                  'pollaId': widget.pollaId ?? 'guest-polla',
                  'matchId': match.id,
                },
              );
            },
            icon: const Icon(Icons.sports_soccer),
            label: const Text('Ir a predicción'),
          ),
          if (widget.pollaId == null) ...[
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => context.go('/create-polla'),
              child: const Text('Crear una polla para hacer predicciones'),
            ),
          ],
        ],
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle del Partido'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _loadMatch,
                          child: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  ),
                )
              : _buildMatchInfo(),
    );
  }
}

class _InfoItem extends StatelessWidget {
  const _InfoItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        Text(value),
      ],
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.match});

  final match_entity.Match match;

  @override
  Widget build(BuildContext context) {
    final result = match.result!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Marcador final: ${result.homeFullTime} - ${result.awayFullTime}'),
        const SizedBox(height: 4),
        Text('Primer tiempo: ${result.homeFirstHalf} - ${result.awayFirstHalf}'),
        const SizedBox(height: 4),
        Text('Segundo tiempo: ${result.homeSecondHalf} - ${result.awaySecondHalf}'),
        const SizedBox(height: 4),
        Text('Tarjetas: amarillas ${result.yellowCards}, rojas ${result.redCards}'),
        if (result.penalties != null) ...[
          const SizedBox(height: 4),
          Text('Penales: ${result.penalties!.homeScore} - ${result.penalties!.awayScore}'),
          Text('Ganador penales: ${result.penalties!.winnerId}'),
        ],
      ],
    );
  }
}

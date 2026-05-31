import 'package:app_polla/injection_container.dart';
import 'package:app_polla/features/match/domain/entities/match.dart' as match_entity;
import 'package:app_polla/features/match/domain/usecases/get_match_by_id.dart';
import 'package:app_polla/features/prediction/domain/entities/prediction.dart';
import 'package:app_polla/features/prediction/domain/repositories/prediction_repository.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

/// Page for making predictions on matches.
///
/// Allows users to predict match results (1x2 format or custom scoring).
/// Shows match details, deadline, and current prediction status.
///
/// Requirements: 5.1, 5.2
class PredictionFormPage extends StatefulWidget {
  /// The ID of the polla
  final String pollaId;
  
  /// The ID of the match to predict
  final String matchId;

  const PredictionFormPage({
    super.key,
    required this.pollaId,
    required this.matchId,
  });

  @override
  State<PredictionFormPage> createState() => _PredictionFormPageState();
}

class _PredictionFormPageState extends State<PredictionFormPage> {
  String? _prediction;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _existingPredictionId;
  DateTime? _existingCreatedAt;
  String? _matchError;
  match_entity.Match? _match;
  final List<String> _predictions = ['1', 'X', '2'];
  final String _participantId = 'guest-participant';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _matchError = null;
    });

    await _loadMatch();
    await _loadExistingPrediction();

    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _loadMatch() async {
    final result = await sl<GetMatchById>()(
      GetMatchByIdParams(matchId: widget.matchId),
    );

    result.fold(
      (failure) {
        setState(() {
          _matchError = failure.message;
        });
      },
      (match) {
        setState(() {
          _match = match;
        });
      },
    );
  }

  Future<void> _loadExistingPrediction() async {
    try {
      final result = await sl<PredictionRepository>().getPredictions(
        participantId: _participantId,
        pollaId: widget.pollaId,
      );
      result.fold(
        (failure) {
          // Ignore load failure for now; the user can still make a prediction.
        },
        (predictions) {
          Prediction? existing;
          for (final prediction in predictions) {
            if (prediction.matchId == widget.matchId) {
              existing = prediction;
              break;
            }
          }
          if (existing != null) {
            final existingPrediction = existing;
            setState(() {
              _existingPredictionId = existingPrediction.id;
              _existingCreatedAt = existingPrediction.createdAt;
              _prediction = _choiceFromPredictionData(existingPrediction.data);
            });
          }
        },
      );
    } catch (_) {
      // Fallback: continue without loaded prediction.
    }
  }

  String? _choiceFromPredictionData(PredictionData data) {
    if (data.homeFullTime == 1 && data.awayFullTime == 0) {
      return '1';
    }
    if (data.homeFullTime == 1 && data.awayFullTime == 1) {
      return 'X';
    }
    if (data.homeFullTime == 0 && data.awayFullTime == 1) {
      return '2';
    }
    return null;
  }

  PredictionData _predictionDataFromChoice(String choice) {
    switch (choice) {
      case '1':
        return const PredictionData(homeFullTime: 1, awayFullTime: 0);
      case 'X':
        return const PredictionData(homeFullTime: 1, awayFullTime: 1);
      case '2':
        return const PredictionData(homeFullTime: 0, awayFullTime: 1);
      default:
        return const PredictionData();
    }
  }

  Future<void> _savePrediction() async {
    if (_prediction == null) return;

    setState(() {
      _isSaving = true;
    });

    final now = DateTime.now();
    final prediction = Prediction(
      id: _existingPredictionId ?? const Uuid().v4(),
      participantId: _participantId,
      matchId: widget.matchId,
      pollaId: widget.pollaId,
      data: _predictionDataFromChoice(_prediction!),
      lockStatus: LockStatus.unlocked,
      createdAt: _existingCreatedAt ?? now,
      updatedAt: now,
    );

    final result = await sl<PredictionRepository>().savePrediction(prediction);
    result.fold(
      (failure) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al guardar la predicción: ${failure.message}'),
          ),
        );
      },
      (savedPrediction) {
        setState(() {
          _existingPredictionId = savedPrediction.id;
          _existingCreatedAt = savedPrediction.createdAt;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Predicción guardada correctamente'),
          ),
        );
      },
    );

    setState(() {
      _isSaving = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Hacer Predicción')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_matchError != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Hacer Predicción')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_matchError!, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _loadData,
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hacer Predicción'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Match info card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _match != null
                          ? '${_match!.homeTeam.name} vs ${_match!.awayTeam.name}'
                          : 'Partido ${widget.matchId}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 16),
                    if (_match != null) ...[
                      Text(
                        '${_match!.homeTeam.name} - ${_match!.awayTeam.name}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Fecha del partido: ${_formatDateTime(_match!.scheduledAt)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Estado: ${_statusLabel(_match!.status)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ] else ...[
                      const SizedBox(height: 8),
                      const Text('Cargando información del partido...'),
                    ],
                    const SizedBox(height: 16),
                    Text(
                      'Polla: ${widget.pollaId}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.grey,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Fecha límite: 2 horas',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.orange,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Prediction options
            Text(
              'Tu predicción',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),

            // 1x2 prediction buttons
            Row(
              children: _predictions.map((prediction) {
                final isSelected = _prediction == prediction;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4.0),
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() => _prediction = prediction);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isSelected
                            ? Theme.of(context).colorScheme.primary
                            : Colors.grey[300],
                        foregroundColor: isSelected ? Colors.white : Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: Text(
                        prediction == '1'
                            ? 'Local'
                            : prediction == 'X'
                                ? 'Empate'
                                : 'Visitante',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 32),

            // Submit button
            ElevatedButton.icon(
              onPressed: _prediction != null && !_isSaving
                  ? _savePrediction
                  : null,
              icon: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check),
              label: Text(_isSaving ? 'Guardando...' : 'Guardar Predicción'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ],
        ),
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

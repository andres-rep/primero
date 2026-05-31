import 'package:app_polla/injection_container.dart';
import 'package:app_polla/features/competition/domain/entities/polla.dart';
import 'package:app_polla/features/competition/domain/repositories/polla_repository.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Page that displays a polla's details and participants.
class PollaDetailPage extends StatefulWidget {
  const PollaDetailPage({super.key, required this.pollaId});

  final String pollaId;

  @override
  State<PollaDetailPage> createState() => _PollaDetailPageState();
}

class _PollaDetailPageState extends State<PollaDetailPage> {
  bool _isLoading = true;
  String? _error;
  Polla? _polla;

  @override
  void initState() {
    super.initState();
    _loadPolla();
  }

  Future<void> _loadPolla() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final result = await sl<PollaRepository>().getPolla(widget.pollaId);
    result.fold(
      (failure) {
        setState(() {
          _error = failure.message;
          _isLoading = false;
        });
      },
      (polla) {
        setState(() {
          _polla = polla;
          _isLoading = false;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle de Polla'),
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
                          onPressed: _loadPolla,
                          child: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  ),
                )
              : _buildContent(),
    );
  }

  Widget _buildContent() {
    final polla = _polla!;
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  polla.name,
                  style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Text('ID: ${polla.id}'),
                const SizedBox(height: 8),
                Text('Competición: ${polla.competitionId}'),
                const SizedBox(height: 8),
                Text('Administrador: ${polla.adminId}'),
                const SizedBox(height: 8),
                Text('Participantes: ${polla.participants.length}/${polla.maxParticipants}'),
                const SizedBox(height: 8),
                Text('Modo de puntaje: ${polla.scoreInputMode.name}'),
                const SizedBox(height: 8),
                Text('Creada el: ${_formatDateTime(polla.createdAt)}'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () {
            context.go('/competitions/${polla.competitionId}?pollaId=${polla.id}');
          },
          icon: const Icon(Icons.sports_soccer),
          label: const Text('Ver competición'),
        ),
        const SizedBox(height: 16),
        Text(
          'Participantes',
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        if (polla.participants.isEmpty)
          const Text('No hay participantes registrados aún.')
        else
          ...polla.participants.map(
            (participant) => Card(
              child: ListTile(
                title: Text(participant.name),
                subtitle: Text('Unido el ${_formatDateTime(participant.joinedAt)}'),
              ),
            ),
          ),
      ],
    );
  }

  String _formatDateTime(DateTime dateTime) {
    final day = dateTime.day.toString().padLeft(2, '0');
    final month = dateTime.month.toString().padLeft(2, '0');
    final year = dateTime.year.toString();
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '$day/$month/$year • $hour:$minute';
  }
}

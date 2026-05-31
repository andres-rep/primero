import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../competition/domain/entities/competition.dart';
import '../bloc/polla_bloc.dart';

/// Page for creating a new polla with form validation.
///
/// Includes fields for polla name, competition selection,
/// max participants (2-100), and score input mode (manual/automatic).
///
/// Requirements: 3.1, 6.1
class CreatePollaPage extends StatefulWidget {
  /// The ID of the admin creating the polla.
  final String adminId;

  /// Available competitions to select from.
  final List<Competition> competitions;

  const CreatePollaPage({
    super.key,
    required this.adminId,
    required this.competitions,
  });

  @override
  State<CreatePollaPage> createState() => _CreatePollaPageState();
}

class _CreatePollaPageState extends State<CreatePollaPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _maxParticipantsController = TextEditingController();

  String? _selectedCompetitionId;
  String _scoreInputMode = 'manual';

  @override
  void dispose() {
    _nameController.dispose();
    _maxParticipantsController.dispose();
    super.dispose();
  }

  void _onSubmit() {
    if (_formKey.currentState?.validate() ?? false) {
      context.read<PollaBloc>().add(
            CreatePollaEvent(
              name: _nameController.text.trim(),
              competitionId: _selectedCompetitionId!,
              adminId: widget.adminId,
              maxParticipants: int.parse(_maxParticipantsController.text),
              scoreInputMode: _scoreInputMode,
            ),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Crear Polla'),
      ),
      body: BlocListener<PollaBloc, PollaState>(
        listener: (context, state) {
          if (state is PollaCreated) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Polla "${state.polla.name}" creada con éxito'),
              ),
            );
            context.goNamed(
              'pollaDetail',
              pathParameters: {'pollaId': state.polla.id},
            );
          } else if (state is PollaError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
            );
          }
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Polla name field
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nombre de la polla',
                    hintText: 'Ej: Polla Mundial 2026',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.sports_soccer),
                  ),
                  textCapitalization: TextCapitalization.sentences,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'El nombre de la polla es obligatorio';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Competition dropdown
                DropdownButtonFormField<String>(
                  initialValue: _selectedCompetitionId,
                  decoration: const InputDecoration(
                    labelText: 'Competición',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.emoji_events),
                  ),
                  items: widget.competitions
                      .map(
                        (competition) => DropdownMenuItem<String>(
                          value: competition.id,
                          child: Text(competition.name),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedCompetitionId = value;
                    });
                  },
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Selecciona una competición';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Max participants field
                TextFormField(
                  controller: _maxParticipantsController,
                  decoration: const InputDecoration(
                    labelText: 'Máximo de participantes',
                    hintText: '2 - 100',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.group),
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'El número de participantes es obligatorio';
                    }
                    final number = int.tryParse(value);
                    if (number == null) {
                      return 'Debe ser un número entero';
                    }
                    if (number < 2 || number > 100) {
                      return 'Debe ser un número entero entre 2 y 100';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Score input mode selector
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Modo de ingreso de marcadores',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.scoreboard),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _scoreInputMode,
                      isExpanded: true,
                      items: const [
                        DropdownMenuItem(
                          value: 'manual',
                          child: Text('Manual (administrador ingresa marcadores)'),
                        ),
                        DropdownMenuItem(
                          value: 'automatic',
                          child: Text('Automático (API externa)'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _scoreInputMode = value;
                          });
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Create button
                BlocBuilder<PollaBloc, PollaState>(
                  builder: (context, state) {
                    final isLoading = state is PollaLoading;
                    return FilledButton.icon(
                      onPressed: isLoading ? null : _onSubmit,
                      icon: isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.add),
                      label: Text(
                        isLoading ? 'Creando...' : 'Crear Polla',
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

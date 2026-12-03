import 'package:flutter/material.dart';

import '../data/database/wizard_repository.dart';
import '../data/models/wizard_data.dart';
import '../widgets/base_screen.dart';
import 'wizard_form_screen.dart';

class WizardsScreen extends StatefulWidget {
  const WizardsScreen({super.key, this.repository});

  final WizardRepository? repository;

  @override
  State<WizardsScreen> createState() => _WizardsScreenState();
}

class _WizardsScreenState extends State<WizardsScreen> {
  late final WizardRepository _repository;
  List<WizardProfile> _wizards = [];
  bool _isLoading = true;
  Object? _loadError;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? WizardRepository();
    _loadWizards();
  }

  Future<void> _loadWizards() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final wizards = await _repository.getWizards();
      if (!mounted) return;
      setState(() {
        _wizards = wizards;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error;
        _isLoading = false;
      });
    }
  }

  Future<void> _openForm({WizardProfile? wizard}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            WizardFormScreen(repository: _repository, wizard: wizard),
      ),
    );
    if (saved == true) await _loadWizards();
  }

  Future<void> _confirmDelete(WizardProfile wizard) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('¿Borrar a ${wizard.name}?'),
        content: const Text('Esta acción eliminará la ficha del mago.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Conservar mago'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Borrar mago'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _repository.deleteWizard(wizard.id);
      await _loadWizards();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo borrar el mago: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BaseScreen(
      title: 'Magos',
      child: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'No se pudieron cargar los magos: $_loadError',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                OutlinedButton(
                  onPressed: _loadWizards,
                  child: const Text('Reintentar'),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_wizards.isEmpty)
                  Text(
                    'No hay magos guardados',
                    style: Theme.of(context).textTheme.titleLarge,
                  )
                else
                  for (final wizard in _wizards)
                    _WizardCard(
                      key: Key('wizard-card-${wizard.id}'),
                      wizard: wizard,
                      onEdit: () => _openForm(wizard: wizard),
                      onDelete: () => _confirmDelete(wizard),
                    ),
                if (_wizards.isEmpty) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'Crea un mago para gestionar sus conocimientos y conjuros.',
                  ),
                ],
                const SizedBox(height: 20),
                FilledButton.icon(
                  key: const Key('create-wizard'),
                  onPressed: () => _openForm(),
                  icon: const Icon(Icons.add),
                  label: const Text('Crear mago'),
                ),
              ],
            ),
    );
  }
}

class _WizardCard extends StatelessWidget {
  const _WizardCard({
    super.key,
    required this.wizard,
    required this.onEdit,
    required this.onDelete,
  });

  final WizardProfile wizard;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final loreNames = wizard.knowledges
        .map((knowledge) => knowledge.lore.nameEs)
        .join(', ');
    final spellNames = wizard.knowledges
        .expand((knowledge) => knowledge.selectedSpells)
        .map((spell) => spell.nameEs ?? spell.nameEn)
        .join(', ');

    return Card(
      key: key,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(wizard.name, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text('${wizard.faction.nameEs} · Nivel ${wizard.level}'),
            if (loreNames.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('Conocimientos: $loreNames'),
            ],
            if (spellNames.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('Conjuros: $spellNames'),
            ],
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  key: Key('edit-wizard-${wizard.id}'),
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Modificar'),
                ),
                TextButton.icon(
                  key: Key('delete-wizard-${wizard.id}'),
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Borrar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

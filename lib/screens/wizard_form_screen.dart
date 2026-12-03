import 'package:flutter/material.dart';

import '../data/database/wizard_repository.dart';
import '../data/models/wizard_data.dart';
import '../widgets/base_screen.dart';

class WizardFormScreen extends StatefulWidget {
  const WizardFormScreen({super.key, required this.repository, this.wizard});

  final WizardRepository repository;
  final WizardProfile? wizard;

  @override
  State<WizardFormScreen> createState() => _WizardFormScreenState();
}

class _WizardFormScreenState extends State<WizardFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late String? _factionId;
  late int _level;

  List<WizardFaction> _factions = [];
  List<WizardLore> _availableLores = [];
  final Set<String> _selectedLoreIds = {};
  final Map<String, List<WizardSpell>> _spellsByLore = {};
  final Map<String, Set<String>> _selectedSpellIdsByLore = {};
  final Set<String> _loadingLoreIds = {};
  final Map<String, Object> _loreErrors = {};
  bool _isLoading = true;
  Object? _loadError;
  Object? _saveError;

  @override
  void initState() {
    super.initState();
    final wizard = widget.wizard;
    _nameController = TextEditingController(text: wizard?.name ?? '');
    _factionId = wizard?.faction.id;
    _level = wizard?.level ?? 1;
    if (wizard != null) {
      for (final knowledge in wizard.knowledges) {
        _selectedLoreIds.add(knowledge.lore.id);
        _selectedSpellIdsByLore[knowledge.lore.id] = knowledge.selectedSpells
            .map((spell) => spell.id)
            .toSet();
      }
    }
    _loadEditorData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadEditorData() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final factions = await widget.repository.getFactions();
      final factionId = _factionId;
      final factionExists =
          factionId != null &&
          factions.any((faction) => faction.id == factionId);
      final selectedFactionId = factionExists ? factionId : null;
      final lores = selectedFactionId == null
          ? <WizardLore>[]
          : await widget.repository.getLoresForFaction(selectedFactionId);
      final availableLoreIds = lores.map((lore) => lore.id).toSet();
      final selectedLoreIds = _selectedLoreIds
          .intersection(availableLoreIds)
          .toSet();
      final loadedSpells = <String, List<WizardSpell>>{};
      final selectedSpellIds = <String, Set<String>>{};
      for (final loreId in selectedLoreIds) {
        final spells = await widget.repository.getSpellsForLore(loreId);
        loadedSpells[loreId] = spells;
        selectedSpellIds[loreId] =
            _selectedSpellIdsByLore[loreId]?.intersection(
              spells.map((spell) => spell.id).toSet(),
            ) ??
            {};
      }
      if (!mounted) return;
      setState(() {
        _factions = factions;
        _factionId = selectedFactionId;
        _availableLores = lores;
        _selectedLoreIds
          ..clear()
          ..addAll(selectedLoreIds);
        _spellsByLore
          ..clear()
          ..addAll(loadedSpells);
        _selectedSpellIdsByLore
          ..clear()
          ..addAll(selectedSpellIds);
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

  Future<void> _changeFaction(String? factionId) async {
    if (factionId == null) return;
    setState(() {
      _factionId = factionId;
      _availableLores = [];
      _selectedLoreIds.clear();
      _spellsByLore.clear();
      _selectedSpellIdsByLore.clear();
      _loreErrors.clear();
      _isLoading = true;
      _loadError = null;
      _saveError = null;
    });
    try {
      final lores = await widget.repository.getLoresForFaction(factionId);
      if (!mounted) return;
      setState(() {
        _availableLores = lores;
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

  Future<void> _toggleLore(WizardLore lore, bool selected) async {
    if (!selected) {
      setState(() {
        _selectedLoreIds.remove(lore.id);
        _spellsByLore.remove(lore.id);
        _selectedSpellIdsByLore.remove(lore.id);
        _loadingLoreIds.remove(lore.id);
        _loreErrors.remove(lore.id);
      });
      return;
    }

    setState(() {
      _selectedLoreIds.add(lore.id);
      _selectedSpellIdsByLore.putIfAbsent(lore.id, () => {});
      _loadingLoreIds.add(lore.id);
      _loreErrors.remove(lore.id);
      _saveError = null;
    });
    try {
      final spells = await widget.repository.getSpellsForLore(lore.id);
      if (!mounted || !_selectedLoreIds.contains(lore.id)) return;
      setState(() {
        _spellsByLore[lore.id] = spells;
        _loadingLoreIds.remove(lore.id);
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingLoreIds.remove(lore.id);
        _loreErrors[lore.id] = error;
      });
    }
  }

  Future<void> _retryLoreSpells(WizardLore lore) async {
    setState(() {
      _loadingLoreIds.add(lore.id);
      _loreErrors.remove(lore.id);
    });
    try {
      final spells = await widget.repository.getSpellsForLore(lore.id);
      if (!mounted || !_selectedLoreIds.contains(lore.id)) return;
      setState(() {
        _spellsByLore[lore.id] = spells;
        _loadingLoreIds.remove(lore.id);
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingLoreIds.remove(lore.id);
        _loreErrors[lore.id] = error;
      });
    }
  }

  Future<void> _saveWizard() async {
    if (!_formKey.currentState!.validate()) return;
    final factionId = _factionId;
    if (factionId == null) return;
    if (_selectedLoreIds.isEmpty) {
      setState(() => _saveError = 'Selecciona al menos un saber.');
      return;
    }

    setState(() {
      _saveError = null;
      _isLoading = true;
    });
    try {
      await widget.repository.saveWizard(
        id: widget.wizard?.id,
        name: _nameController.text,
        factionId: factionId,
        level: _level,
        selectedSpellIdsByLore: {
          for (final loreId in _selectedLoreIds)
            loreId: _selectedSpellIdsByLore[loreId]?.toList() ?? [],
        },
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saveError = error;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final wizard = widget.wizard;
    return BaseScreen(
      title: wizard == null ? 'Nuevo mago' : 'Modificar mago',
      child: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
          ? _LoadError(
              message: 'No se pudieron cargar los datos: $_loadError',
              onRetry: _loadEditorData,
            )
          : Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    key: const Key('wizard-name'),
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Nombre'),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Introduce un nombre.'
                        : null,
                    onChanged: (_) => setState(() => _saveError = null),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    key: const Key('wizard-faction'),
                    initialValue: _factionId,
                    decoration: const InputDecoration(labelText: 'Facción'),
                    items: [
                      for (final faction in _factions)
                        DropdownMenuItem(
                          value: faction.id,
                          child: Text(faction.nameEs),
                        ),
                    ],
                    validator: (value) =>
                        value == null ? 'Selecciona una facción.' : null,
                    onChanged: _changeFaction,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    key: const Key('wizard-level'),
                    initialValue: _level,
                    decoration: const InputDecoration(labelText: 'Nivel'),
                    items: [
                      for (var level = 1; level <= 4; level++)
                        DropdownMenuItem(
                          value: level,
                          child: Text('Nivel $level'),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _level = value);
                    },
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Conocimientos',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  if (_availableLores.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text('Esta facción no tiene saberes disponibles.'),
                    )
                  else ...[
                    _buildLoreGroup(
                      title: 'Saberes básicos',
                      lores: _availableLores
                          .where((lore) => lore.isBasic)
                          .toList(),
                    ),
                    _buildLoreGroup(
                      title: 'Saberes específicos',
                      lores: _availableLores
                          .where((lore) => !lore.isBasic)
                          .toList(),
                    ),
                  ],
                  for (final lore in _availableLores)
                    if (_selectedLoreIds.contains(lore.id))
                      _buildSpellSection(lore),
                  if (_saveError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'No se pudo guardar el mago: $_saveError',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    key: const Key('save-wizard'),
                    onPressed: _saveWizard,
                    child: const Text('Guardar mago'),
                  ),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: const Text('Cancelar'),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildLoreGroup({
    required String title,
    required List<WizardLore> lores,
  }) {
    if (lores.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        for (final lore in lores)
          CheckboxListTile(
            key: Key('lore-${lore.id}'),
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(lore.nameEs),
            value: _selectedLoreIds.contains(lore.id),
            onChanged: (value) => _toggleLore(lore, value == true),
          ),
      ],
    );
  }

  Widget _buildSpellSection(WizardLore lore) {
    final error = _loreErrors[lore.id];
    final spells = _spellsByLore[lore.id];
    return Card(
      key: Key('spells-${lore.id}'),
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(lore.nameEs, style: Theme.of(context).textTheme.titleMedium),
            if (_loadingLoreIds.contains(lore.id))
              const Center(child: CircularProgressIndicator())
            else if (error != null)
              _LoadError(
                message: 'No se pudieron cargar los conjuros: $error',
                onRetry: () => _retryLoreSpells(lore),
              )
            else if (spells != null)
              for (final spell in spells)
                CheckboxListTile(
                  key: Key('spell-${spell.id}'),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(spell.nameEs ?? spell.nameEn),
                  subtitle: spell.isSignature
                      ? const Text('Conjuro identificativo')
                      : null,
                  value:
                      _selectedSpellIdsByLore[lore.id]?.contains(spell.id) ??
                      false,
                  onChanged: (selected) {
                    setState(() {
                      final selectedIds = _selectedSpellIdsByLore[lore.id]!;
                      if (selected == true) {
                        selectedIds.add(spell.id);
                      } else {
                        selectedIds.remove(spell.id);
                      }
                      _saveError = null;
                    });
                  },
                ),
          ],
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          message,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
        OutlinedButton(onPressed: onRetry, child: const Text('Reintentar')),
      ],
    );
  }
}

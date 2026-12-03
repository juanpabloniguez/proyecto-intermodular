import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:old_world_companion/data/database/wizard_repository.dart';
import 'package:old_world_companion/data/models/wizard_data.dart';
import 'package:old_world_companion/screens/wizards_screen.dart';

const _faction = WizardFaction(id: 'empire', nameEs: 'Imperio');
const _lore = WizardLore(
  id: 'battle_magic',
  nameEn: 'Battle Magic',
  nameEs: 'Magia de Batalla',
  isBasic: true,
);
const _signatureSpell = WizardSpell(
  id: 'hammerhand',
  loreId: 'battle_magic',
  position: 0,
  nameEn: 'Hammerhand',
  nameEs: null,
  isSignature: true,
);
const _otherSpell = WizardSpell(
  id: 'fireball',
  loreId: 'battle_magic',
  position: 1,
  nameEn: 'Fireball',
  nameEs: 'Bola de Fuego',
  isSignature: false,
);

void main() {
  testWidgets('crea y muestra un mago con sus conjuros seleccionados', (
    tester,
  ) async {
    final repository = _FakeWizardRepository();
    await tester.pumpWidget(
      MaterialApp(home: WizardsScreen(repository: repository)),
    );
    await tester.pumpAndSettle();

    expect(find.text('No hay magos guardados'), findsOneWidget);
    await tester.tap(find.byKey(const Key('create-wizard')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('wizard-name')), 'Hechicero');
    await tester.tap(find.byKey(const Key('wizard-faction')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Imperio').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('lore-battle_magic')));
    await tester.tap(find.byKey(const Key('lore-battle_magic')));
    await tester.pumpAndSettle();

    final signatureCheckbox = find.byKey(const Key('spell-hammerhand'));
    await tester.ensureVisible(signatureCheckbox);
    await tester.tap(signatureCheckbox);
    await tester.pump();

    final otherCheckbox = find.byKey(const Key('spell-fireball'));
    await tester.ensureVisible(otherCheckbox);
    await tester.tap(otherCheckbox);
    await tester.pump();

    await tester.ensureVisible(find.byKey(const Key('save-wizard')));
    await tester.tap(find.byKey(const Key('save-wizard')));
    await tester.pumpAndSettle();

    expect(repository.wizards, hasLength(1));
    expect(repository.wizards.single.name, 'Hechicero');
    expect(
      repository.wizards.single.knowledges.single.selectedSpells,
      containsAll([_signatureSpell, _otherSpell]),
    );
    expect(find.text('Hechicero'), findsOneWidget);
    expect(find.textContaining('Hammerhand'), findsOneWidget);
    expect(find.textContaining('Bola de Fuego'), findsOneWidget);
  });

  testWidgets('edita un mago y restaura el conjuro seleccionado', (
    tester,
  ) async {
    final repository = _FakeWizardRepository()
      ..wizards.add(
        WizardProfile(
          id: 1,
          name: 'Mago inicial',
          faction: _faction,
          level: 2,
          knowledges: [
            WizardKnowledge(lore: _lore, selectedSpells: [_signatureSpell]),
          ],
        ),
      );
    await tester.pumpWidget(
      MaterialApp(home: WizardsScreen(repository: repository)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('edit-wizard-1')));
    await tester.pumpAndSettle();

    final signatureCheckbox = find.byKey(const Key('spell-hammerhand'));
    expect(tester.widget<CheckboxListTile>(signatureCheckbox).value, isTrue);
    expect(
      tester
          .widget<CheckboxListTile>(find.byKey(const Key('spell-fireball')))
          .value,
      isFalse,
    );

    await tester.enterText(
      find.byKey(const Key('wizard-name')),
      'Mago editado',
    );
    await tester.ensureVisible(find.byKey(const Key('save-wizard')));
    await tester.tap(find.byKey(const Key('save-wizard')));
    await tester.pumpAndSettle();

    expect(repository.wizards.single.name, 'Mago editado');
    expect(find.text('Mago editado'), findsOneWidget);
  });

  testWidgets('confirma el borrado y muestra el estado vacío', (tester) async {
    final repository = _FakeWizardRepository()
      ..wizards.add(
        WizardProfile(
          id: 1,
          name: 'Mago para borrar',
          faction: _faction,
          level: 1,
          knowledges: const [],
        ),
      );
    await tester.pumpWidget(
      MaterialApp(home: WizardsScreen(repository: repository)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('delete-wizard-1')));
    await tester.pumpAndSettle();
    expect(find.text('Conservar mago'), findsOneWidget);
    await tester.tap(find.text('Borrar mago'));
    await tester.pumpAndSettle();

    expect(repository.wizards, isEmpty);
    expect(find.text('No hay magos guardados'), findsOneWidget);
  });
}

class _FakeWizardRepository extends WizardRepository {
  final List<WizardProfile> wizards = [];
  int _nextId = 1;

  @override
  Future<List<WizardFaction>> getFactions() async => [_faction];

  @override
  Future<List<WizardLore>> getLoresForFaction(String factionId) async =>
      factionId == _faction.id ? [_lore] : [];

  @override
  Future<List<WizardSpell>> getSpellsForLore(String loreId) async =>
      loreId == _lore.id ? [_signatureSpell, _otherSpell] : [];

  @override
  Future<List<WizardProfile>> getWizards() async => List.of(wizards);

  @override
  Future<int> saveWizard({
    int? id,
    required String name,
    required String factionId,
    required int level,
    required Map<String, List<String>> selectedSpellIdsByLore,
  }) async {
    final wizardId = id ?? _nextId++;
    final knowledges = [
      for (final entry in selectedSpellIdsByLore.entries)
        WizardKnowledge(
          lore: _lore,
          selectedSpells: [
            _signatureSpell,
            _otherSpell,
          ].where((spell) => entry.value.contains(spell.id)).toList(),
        ),
    ];
    final wizard = WizardProfile(
      id: wizardId,
      name: name.trim(),
      faction: _faction,
      level: level,
      knowledges: knowledges,
    );
    final existingIndex = wizards.indexWhere((item) => item.id == wizardId);
    if (existingIndex < 0) {
      wizards.add(wizard);
    } else {
      wizards[existingIndex] = wizard;
    }
    return wizardId;
  }

  @override
  Future<void> deleteWizard(int id) async {
    wizards.removeWhere((wizard) => wizard.id == id);
  }
}

import 'package:flutter_test/flutter_test.dart';
import 'package:old_world_companion/data/database/wizard_repository.dart';

void main() {
  final repository = WizardRepository();

  test('rechaza un nombre vacío antes de acceder a SQLite', () async {
    await expectLater(
      repository.saveWizard(
        name: '  ',
        factionId: 'empire',
        level: 1,
        selectedSpellIdsByLore: {'battle_magic': []},
      ),
      throwsArgumentError,
    );
  });

  test('rechaza niveles fuera del rango permitido', () async {
    await expectLater(
      repository.saveWizard(
        name: 'Mago',
        factionId: 'empire',
        level: 5,
        selectedSpellIdsByLore: {'battle_magic': []},
      ),
      throwsArgumentError,
    );
  });

  test('requiere al menos un saber conocido', () async {
    await expectLater(
      repository.saveWizard(
        name: 'Mago',
        factionId: 'empire',
        level: 1,
        selectedSpellIdsByLore: {},
      ),
      throwsArgumentError,
    );
  });
}

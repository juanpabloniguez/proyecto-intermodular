import 'package:flutter_test/flutter_test.dart';
import 'package:old_world_companion/data/database/wizard_catalog.dart';

void main() {
  test('el catálogo contiene las facciones y saberes acordados', () {
    expect(wizardFactions, hasLength(17));
    expect(
      wizardFactions.any((faction) => faction.nameEs == 'Enanos'),
      isFalse,
    );
    expect(wizardLores.where((lore) => lore.isBasic), hasLength(8));
    expect(wizardLores.where((lore) => !lore.isBasic), hasLength(15));

    final loreIds = wizardLores.map((lore) => lore.id).toSet();
    expect(loreIds, hasLength(wizardLores.length));

    final factionIds = wizardFactions.map((faction) => faction.id).toSet();
    expect(factionIds, hasLength(wizardFactions.length));
    expect(
      wizardFactionLores.every(
        (access) =>
            factionIds.contains(access.factionId) &&
            loreIds.contains(access.loreId),
      ),
      isTrue,
    );
  });

  test('los saberes básicos tienen firma y seis conjuros ordenados', () {
    for (final lore in wizardLores.where((lore) => lore.isBasic)) {
      final spells =
          wizardSpells.where((spell) => spell.loreId == lore.id).toList()..sort(
            (first, second) => first.position.compareTo(second.position),
          );

      expect(spells, hasLength(7), reason: lore.id);
      expect(spells.first.position, 0, reason: lore.id);
      expect(spells.first.isSignature, isTrue, reason: lore.id);
      expect(spells.skip(1).every((spell) => !spell.isSignature), isTrue);
      expect(spells.map((spell) => spell.position).toList(), [
        0,
        1,
        2,
        3,
        4,
        5,
        6,
      ]);
    }
  });

  test('los saberes específicos contienen tres o cuatro conjuros', () {
    for (final lore in wizardLores.where((lore) => !lore.isBasic)) {
      final spells = wizardSpells
          .where((spell) => spell.loreId == lore.id)
          .toList();
      expect(spells.length, anyOf(3, 4), reason: lore.id);
      expect(spells.every((spell) => !spell.isSignature), isTrue);
    }
  });

  test('Catay y Coronas Renegadas tienen sus accesos añadidos', () {
    final accesses = wizardFactionLores
        .map((access) => '${access.factionId}:${access.loreId}')
        .toSet();
    expect(
      accesses.containsAll([
        'grand_cathay:battle_magic',
        'grand_cathay:elementalism',
        'grand_cathay:illusion',
        'grand_cathay:high_magic',
        'renegade_crowns:battle_magic',
        'renegade_crowns:daemonology',
        'renegade_crowns:dark_magic',
        'renegade_crowns:elementalism',
        'renegade_crowns:illusion',
        'renegade_crowns:necromancy',
      ]),
      isTrue,
    );
  });

  test('los conjuros tienen IDs únicos y saberes existentes', () {
    final loreIds = wizardLores.map((lore) => lore.id).toSet();
    final spellIds = wizardSpells.map((spell) => spell.id).toSet();

    expect(spellIds, hasLength(wizardSpells.length));
    expect(
      wizardSpells.every((spell) => loreIds.contains(spell.loreId)),
      isTrue,
    );
  });
}

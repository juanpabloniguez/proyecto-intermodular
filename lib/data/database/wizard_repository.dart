import 'package:sqflite/sqflite.dart';

import '../models/wizard_data.dart';
import 'database_helper.dart';

class WizardRepository {
  WizardRepository({DatabaseHelper? databaseHelper})
    : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _databaseHelper;

  Future<List<WizardFaction>> getFactions() async {
    final database = await _databaseHelper.database;
    final rows = await database.query('factions', orderBy: 'name_es');
    return rows.map(WizardFaction.fromMap).toList(growable: false);
  }

  Future<List<WizardLore>> getLoresForFaction(String factionId) async {
    final database = await _databaseHelper.database;
    final rows = await database.rawQuery(
      '''
      SELECT lores.*
      FROM lores
      INNER JOIN faction_lores ON faction_lores.lore_id = lores.id
      WHERE faction_lores.faction_id = ?
      ORDER BY lores.is_basic DESC, lores.name_es
      ''',
      [factionId],
    );
    return rows.map(WizardLore.fromMap).toList(growable: false);
  }

  Future<List<WizardSpell>> getSpellsForLore(String loreId) async {
    final database = await _databaseHelper.database;
    final rows = await database.query(
      'spells',
      where: 'lore_id = ?',
      whereArgs: [loreId],
      orderBy: 'position',
    );
    return rows.map(WizardSpell.fromMap).toList(growable: false);
  }

  Future<List<WizardProfile>> getWizards() async {
    final database = await _databaseHelper.database;
    final rows = await database.query(
      'wizards',
      orderBy: 'name COLLATE NOCASE',
    );
    final wizards = <WizardProfile>[];
    for (final row in rows) {
      wizards.add(await _readWizard(database, row));
    }
    return wizards;
  }

  Future<WizardProfile?> getWizard(int id) async {
    final database = await _databaseHelper.database;
    final rows = await database.query(
      'wizards',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return _readWizard(database, rows.single);
  }

  Future<int> saveWizard({
    int? id,
    required String name,
    required String factionId,
    required int level,
    required Map<String, List<String>> selectedSpellIdsByLore,
  }) async {
    final normalizedName = name.trim();
    if (normalizedName.isEmpty) {
      throw ArgumentError.value(
        name,
        'name',
        'El nombre no puede estar vacío.',
      );
    }
    if (level < 1 || level > 4) {
      throw ArgumentError.value(
        level,
        'level',
        'El nivel debe estar entre 1 y 4.',
      );
    }
    if (selectedSpellIdsByLore.isEmpty) {
      throw ArgumentError.value(
        selectedSpellIdsByLore,
        'selectedSpellIdsByLore',
        'El mago debe conocer al menos un saber.',
      );
    }

    final database = await _databaseHelper.database;
    return database.transaction((transaction) async {
      final values = {
        'name': normalizedName,
        'faction_id': factionId,
        'level': level,
      };

      final wizardId = id == null
          ? await transaction.insert('wizards', values)
          : await _updateExistingWizard(transaction, id, values);

      for (final entry in selectedSpellIdsByLore.entries) {
        await transaction.insert('wizard_lores', {
          'wizard_id': wizardId,
          'faction_id': factionId,
          'lore_id': entry.key,
        });
        for (final spellId in entry.value.toSet()) {
          await transaction.insert('wizard_spells', {
            'wizard_id': wizardId,
            'lore_id': entry.key,
            'spell_id': spellId,
          });
        }
      }
      return wizardId;
    });
  }

  Future<int> _updateExistingWizard(
    Transaction transaction,
    int id,
    Map<String, Object?> values,
  ) async {
    final existing = await transaction.query(
      'wizards',
      columns: ['faction_id'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (existing.isEmpty) {
      throw StateError('No existe el mago con identificador $id.');
    }

    await transaction.delete(
      'wizard_lores',
      where: 'wizard_id = ?',
      whereArgs: [id],
    );
    await transaction.update(
      'wizards',
      values,
      where: 'id = ?',
      whereArgs: [id],
    );
    return id;
  }

  Future<void> deleteWizard(int id) async {
    final database = await _databaseHelper.database;
    await database.delete('wizards', where: 'id = ?', whereArgs: [id]);
  }

  Future<WizardProfile> _readWizard(
    DatabaseExecutor database,
    Map<String, Object?> row,
  ) async {
    final wizardId = row['id']! as int;
    final factionRows = await database.query(
      'factions',
      where: 'id = ?',
      whereArgs: [row['faction_id']],
      limit: 1,
    );
    final loreRows = await database.rawQuery(
      '''
      SELECT lores.*
      FROM lores
      INNER JOIN wizard_lores ON wizard_lores.lore_id = lores.id
      WHERE wizard_lores.wizard_id = ?
      ORDER BY lores.is_basic DESC, lores.name_es
      ''',
      [wizardId],
    );
    final knowledges = <WizardKnowledge>[];
    for (final loreRow in loreRows) {
      final lore = WizardLore.fromMap(loreRow);
      final spellRows = await database.rawQuery(
        '''
        SELECT spells.*
        FROM spells
        INNER JOIN wizard_spells
          ON wizard_spells.spell_id = spells.id
          AND wizard_spells.lore_id = spells.lore_id
        WHERE wizard_spells.wizard_id = ?
          AND wizard_spells.lore_id = ?
        ORDER BY spells.position
        ''',
        [wizardId, lore.id],
      );
      knowledges.add(
        WizardKnowledge(
          lore: lore,
          selectedSpells: spellRows.map(WizardSpell.fromMap).toList(),
        ),
      );
    }

    return WizardProfile(
      id: wizardId,
      name: row['name']! as String,
      faction: WizardFaction.fromMap(factionRows.single),
      level: row['level']! as int,
      knowledges: knowledges,
    );
  }
}

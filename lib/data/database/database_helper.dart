import 'package:sqflite/sqflite.dart';

import 'wizard_catalog.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();
  static const databaseVersion = 2;
  static const databaseName = 'old_world_companion.db';

  Database? _database;

  Future<Database> get database async {
    return _database ??= await _openDatabase();
  }

  Future<Database> _openDatabase() async {
    final databasesPath = await getDatabasesPath();
    return openDatabase(
      '$databasesPath/$databaseName',
      version: databaseVersion,
      onConfigure: (database) async {
        await database.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (database, version) async {
        await _createSchema(database);
        await _seedCatalog(database);
      },
      onUpgrade: (database, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createSchema(database);
          await _seedCatalog(database);
        }
      },
    );
  }

  Future<void> _createSchema(Database database) async {
    await database.execute('''
      CREATE TABLE factions (
        id TEXT PRIMARY KEY,
        name_es TEXT NOT NULL UNIQUE
      )
    ''');
    await database.execute('''
      CREATE TABLE lores (
        id TEXT PRIMARY KEY,
        name_en TEXT NOT NULL,
        name_es TEXT NOT NULL,
        is_basic INTEGER NOT NULL CHECK (is_basic IN (0, 1))
      )
    ''');
    await database.execute('''
      CREATE TABLE spells (
        id TEXT PRIMARY KEY,
        lore_id TEXT NOT NULL,
        position INTEGER NOT NULL CHECK (position >= 0),
        name_en TEXT NOT NULL,
        name_es TEXT,
        is_signature INTEGER NOT NULL CHECK (is_signature IN (0, 1)),
        UNIQUE (lore_id, position),
        UNIQUE (lore_id, id),
        FOREIGN KEY (lore_id) REFERENCES lores (id) ON DELETE CASCADE
      )
    ''');
    await database.execute('''
      CREATE TABLE faction_lores (
        faction_id TEXT NOT NULL,
        lore_id TEXT NOT NULL,
        PRIMARY KEY (faction_id, lore_id),
        FOREIGN KEY (faction_id) REFERENCES factions (id) ON DELETE CASCADE,
        FOREIGN KEY (lore_id) REFERENCES lores (id) ON DELETE CASCADE
      )
    ''');
    await database.execute('''
      CREATE TABLE wizards (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL CHECK (length(trim(name)) > 0),
        faction_id TEXT NOT NULL,
        level INTEGER NOT NULL CHECK (level BETWEEN 1 AND 4),
        UNIQUE (id, faction_id),
        FOREIGN KEY (faction_id) REFERENCES factions (id) ON DELETE RESTRICT
      )
    ''');
    await database.execute('''
      CREATE TABLE wizard_lores (
        wizard_id INTEGER NOT NULL,
        faction_id TEXT NOT NULL,
        lore_id TEXT NOT NULL,
        PRIMARY KEY (wizard_id, lore_id),
        FOREIGN KEY (wizard_id, faction_id)
          REFERENCES wizards (id, faction_id) ON DELETE CASCADE,
        FOREIGN KEY (faction_id, lore_id)
          REFERENCES faction_lores (faction_id, lore_id) ON DELETE RESTRICT
      )
    ''');
    await database.execute('''
      CREATE TABLE wizard_spells (
        wizard_id INTEGER NOT NULL,
        lore_id TEXT NOT NULL,
        spell_id TEXT NOT NULL,
        PRIMARY KEY (wizard_id, spell_id),
        FOREIGN KEY (wizard_id, lore_id)
          REFERENCES wizard_lores (wizard_id, lore_id) ON DELETE CASCADE,
        FOREIGN KEY (lore_id, spell_id)
          REFERENCES spells (lore_id, id) ON DELETE CASCADE
      )
    ''');
    await database.execute(
      'CREATE INDEX wizard_lores_by_wizard ON wizard_lores (wizard_id)',
    );
    await database.execute(
      'CREATE INDEX wizard_spells_by_wizard ON wizard_spells (wizard_id)',
    );
  }

  Future<void> _seedCatalog(Database database) async {
    final batch = database.batch();
    for (final faction in wizardFactions) {
      batch.insert('factions', {'id': faction.id, 'name_es': faction.nameEs});
    }
    for (final lore in wizardLores) {
      batch.insert('lores', {
        'id': lore.id,
        'name_en': lore.nameEn,
        'name_es': lore.nameEs,
        'is_basic': lore.isBasic ? 1 : 0,
      });
    }
    for (final spell in wizardSpells) {
      batch.insert('spells', {
        'id': spell.id,
        'lore_id': spell.loreId,
        'position': spell.position,
        'name_en': spell.nameEn,
        'name_es': spell.nameEs,
        'is_signature': spell.isSignature ? 1 : 0,
      });
    }
    for (final access in wizardFactionLores) {
      batch.insert('faction_lores', {
        'faction_id': access.factionId,
        'lore_id': access.loreId,
      });
    }
    await batch.commit(noResult: true);
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}

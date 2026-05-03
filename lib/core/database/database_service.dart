import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._();
  DatabaseService._();

  Database? _db;

  Future<Database> get database async => _db ??= await _init();

  Future<Database> _init() async {
    final dir = await getApplicationDocumentsDirectory();
    final appDir = Directory(p.join(dir.path, 'Repe'));
    await appDir.create(recursive: true);

    return databaseFactoryFfi.openDatabase(
      p.join(appDir.path, 'vocabulary.db'),
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _onCreate,
      ),
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE vocab_collections (
        id          TEXT PRIMARY KEY,
        name        TEXT NOT NULL,
        description TEXT,
        created_at  TEXT NOT NULL,
        updated_at  TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE vocab_lists (
        id            TEXT PRIMARY KEY,
        collection_id TEXT NOT NULL,
        name          TEXT NOT NULL,
        description   TEXT,
        created_at    TEXT NOT NULL,
        updated_at    TEXT NOT NULL,
        FOREIGN KEY (collection_id) REFERENCES vocab_collections(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE vocab_items (
        id         TEXT PRIMARY KEY,
        list_id    TEXT NOT NULL,
        key_word   TEXT NOT NULL,
        value_word TEXT NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (list_id) REFERENCES vocab_lists(id) ON DELETE CASCADE
      )
    ''');
  }
}

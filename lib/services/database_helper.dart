import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/collection.dart';
import '../models/vocab_list.dart';
import '../models/vocab_item.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('vocab.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future _createDB(Database db, int version) async {
    const textType = 'TEXT NOT NULL';

    await db.execute('''
CREATE TABLE collections (
  id $textType PRIMARY KEY,
  name $textType,
  createdAt $textType,
  updatedAt $textType
)
''');

    await db.execute('''
CREATE TABLE vocab_lists (
  id $textType PRIMARY KEY,
  collectionId $textType,
  name $textType,
  createdAt $textType,
  updatedAt $textType,
  FOREIGN KEY (collectionId) REFERENCES collections (id) ON DELETE CASCADE
)
''');

    await db.execute('''
CREATE TABLE vocab_items (
  id $textType PRIMARY KEY,
  listId $textType,
  keyText $textType,
  valueText $textType,
  createdAt $textType,
  updatedAt $textType,
  FOREIGN KEY (listId) REFERENCES vocab_lists (id) ON DELETE CASCADE
)
''');
  }

  // --- Collection CRUD ---
  Future<int> createCollection(Collection collection) async {
    final db = await instance.database;
    return await db.insert('collections', collection.toMap());
  }

  Future<List<Collection>> getCollections() async {
    final db = await instance.database;
    final maps = await db.query('collections', orderBy: 'updatedAt DESC');
    return maps.map((map) => Collection.fromMap(map)).toList();
  }

  Future<int> updateCollection(Collection collection) async {
    final db = await instance.database;
    return db.update(
      'collections',
      collection.toMap(),
      where: 'id = ?',
      whereArgs: [collection.id],
    );
  }

  Future<int> deleteCollection(String id) async {
    final db = await instance.database;
    return await db.delete(
      'collections',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // --- VocabList CRUD ---
  Future<int> createVocabList(VocabList vocabList) async {
    final db = await instance.database;
    return await db.insert('vocab_lists', vocabList.toMap());
  }

  Future<List<VocabList>> getVocabLists(String collectionId) async {
    final db = await instance.database;
    final maps = await db.query(
      'vocab_lists',
      where: 'collectionId = ?',
      whereArgs: [collectionId],
      orderBy: 'updatedAt DESC',
    );
    return maps.map((map) => VocabList.fromMap(map)).toList();
  }

  Future<int> updateVocabList(VocabList vocabList) async {
    final db = await instance.database;
    return db.update(
      'vocab_lists',
      vocabList.toMap(),
      where: 'id = ?',
      whereArgs: [vocabList.id],
    );
  }

  Future<int> deleteVocabList(String id) async {
    final db = await instance.database;
    return await db.delete(
      'vocab_lists',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // --- VocabItem CRUD ---
  Future<int> createVocabItem(VocabItem vocabItem) async {
    final db = await instance.database;
    return await db.insert('vocab_items', vocabItem.toMap());
  }

  Future<List<VocabItem>> getVocabItems(String listId) async {
    final db = await instance.database;
    final maps = await db.query(
      'vocab_items',
      where: 'listId = ?',
      whereArgs: [listId],
      orderBy: 'createdAt ASC',
    );
    return maps.map((map) => VocabItem.fromMap(map)).toList();
  }

  Future<int> updateVocabItem(VocabItem vocabItem) async {
    final db = await instance.database;
    return db.update(
      'vocab_items',
      vocabItem.toMap(),
      where: 'id = ?',
      whereArgs: [vocabItem.id],
    );
  }

  Future<int> deleteVocabItem(String id) async {
    final db = await instance.database;
    return await db.delete(
      'vocab_items',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future close() async {
    final db = await instance.database;
    db.close();
  }
}

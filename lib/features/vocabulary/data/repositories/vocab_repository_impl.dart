import '../../domain/entities/vocab_collection.dart';
import '../../domain/entities/vocab_item.dart';
import '../../domain/entities/vocab_list.dart';
import '../../domain/repositories/vocab_repository.dart';
import '../models/vocab_collection_model.dart';
import '../models/vocab_item_model.dart';
import '../models/vocab_list_model.dart';
import '../../../../core/database/database_service.dart';

class VocabRepositoryImpl implements VocabRepository {
  final DatabaseService _db;

  VocabRepositoryImpl(this._db);

  // ── Collections ──────────────────────────────────────────────────────────

  @override
  Future<List<VocabCollection>> getCollections() async {
    final db = await _db.database;
    final rows = await db.query('vocab_collections', orderBy: 'name ASC');
    return rows.map<VocabCollection>(VocabCollectionModel.fromMap).toList();
  }

  @override
  Future<void> insertCollection(VocabCollection c) async {
    final db = await _db.database;
    await db.insert(
      'vocab_collections',
      VocabCollectionModel(
        id: c.id,
        name: c.name,
        description: c.description,
        createdAt: c.createdAt,
        updatedAt: c.updatedAt,
      ).toMap(),
    );
  }

  @override
  Future<void> updateCollection(VocabCollection c) async {
    final db = await _db.database;
    await db.update(
      'vocab_collections',
      VocabCollectionModel(
        id: c.id,
        name: c.name,
        description: c.description,
        createdAt: c.createdAt,
        updatedAt: c.updatedAt,
      ).toMap(),
      where: 'id = ?',
      whereArgs: [c.id],
    );
  }

  @override
  Future<void> deleteCollection(String id) async {
    final db = await _db.database;
    await db.delete('vocab_collections', where: 'id = ?', whereArgs: [id]);
  }

  // ── Lists ─────────────────────────────────────────────────────────────────

  @override
  Future<List<VocabList>> getListsByCollection(String collectionId) async {
    final db = await _db.database;
    final rows = await db.rawQuery('''
      SELECT *, (SELECT COUNT(*) FROM vocab_items WHERE list_id = vocab_lists.id) as itemCount
      FROM vocab_lists
      WHERE collection_id = ?
      ORDER BY name ASC
    ''', [collectionId]);
    return rows.map<VocabList>(VocabListModel.fromMap).toList();
  }

  @override
  Future<void> insertList(VocabList list) async {
    final db = await _db.database;
    await db.insert(
      'vocab_lists',
      VocabListModel(
        id: list.id,
        collectionId: list.collectionId,
        name: list.name,
        description: list.description,
        createdAt: list.createdAt,
        updatedAt: list.updatedAt,
      ).toMap(),
    );
  }

  @override
  Future<void> updateList(VocabList list) async {
    final db = await _db.database;
    await db.update(
      'vocab_lists',
      VocabListModel(
        id: list.id,
        collectionId: list.collectionId,
        name: list.name,
        description: list.description,
        createdAt: list.createdAt,
        updatedAt: list.updatedAt,
      ).toMap(),
      where: 'id = ?',
      whereArgs: [list.id],
    );
  }

  @override
  Future<void> deleteList(String id) async {
    final db = await _db.database;
    await db.delete('vocab_lists', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> setListCompleted(String id, {required bool completed}) async {
    final db = await _db.database;
    await db.update(
      'vocab_lists',
      {'completed': completed ? 1 : 0, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ── Items ─────────────────────────────────────────────────────────────────

  @override
  Future<List<VocabItem>> getItemsByList(String listId) async {
    final db = await _db.database;
    final rows = await db.query(
      'vocab_items',
      where: 'list_id = ?',
      whereArgs: [listId],
      orderBy: 'sort_order ASC',
    );
    return rows.map<VocabItem>(VocabItemModel.fromMap).toList();
  }

  @override
  Future<void> insertItem(VocabItem item) async {
    final db = await _db.database;
    await db.insert(
      'vocab_items',
      VocabItemModel(
        id: item.id,
        listId: item.listId,
        key: item.key,
        value: item.value,
        sortOrder: item.sortOrder,
        createdAt: item.createdAt,
        updatedAt: item.updatedAt,
      ).toMap(),
    );
  }

  @override
  Future<void> updateItem(VocabItem item) async {
    final db = await _db.database;
    await db.update(
      'vocab_items',
      VocabItemModel(
        id: item.id,
        listId: item.listId,
        key: item.key,
        value: item.value,
        sortOrder: item.sortOrder,
        createdAt: item.createdAt,
        updatedAt: item.updatedAt,
      ).toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  @override
  Future<void> deleteItem(String id) async {
    final db = await _db.database;
    await db.delete('vocab_items', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> reorderItems(List<VocabItem> items) async {
    final db = await _db.database;
    final batch = db.batch();
    for (var i = 0; i < items.length; i++) {
      batch.update(
        'vocab_items',
        {'sort_order': i, 'updated_at': DateTime.now().toIso8601String()},
        where: 'id = ?',
        whereArgs: [items[i].id],
      );
    }
    await batch.commit(noResult: true);
  }
}

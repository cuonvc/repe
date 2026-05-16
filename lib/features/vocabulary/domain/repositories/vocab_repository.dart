import '../entities/vocab_collection.dart';
import '../entities/vocab_list.dart';
import '../entities/vocab_item.dart';

abstract class VocabRepository {
  // Collections
  Future<List<VocabCollection>> getCollections();
  Future<void> insertCollection(VocabCollection collection);
  Future<void> updateCollection(VocabCollection collection);
  Future<void> deleteCollection(String id);

  // Lists
  Future<List<VocabList>> getListsByCollection(String collectionId);
  Future<void> insertList(VocabList list);
  Future<void> updateList(VocabList list);
  Future<void> deleteList(String id);
  Future<void> setListCompleted(String id, {required bool completed});

  // Items
  Future<List<VocabItem>> getItemsByList(String listId);
  Future<void> insertItem(VocabItem item);
  Future<void> updateItem(VocabItem item);
  Future<void> deleteItem(String id);
  Future<void> reorderItems(List<VocabItem> items);
}

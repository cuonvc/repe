import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:uuid/uuid.dart';
import '../../domain/entities/vocab_collection.dart';
import '../../domain/entities/vocab_item.dart';
import '../../domain/entities/vocab_list.dart';
import '../../domain/repositories/vocab_repository.dart';

enum AppView { lists, items }

class VocabAppNotifier extends ChangeNotifier {
  final VocabRepository _repo;
  final _uuid = const Uuid();

  VocabAppNotifier(this._repo);

  // ── State ─────────────────────────────────────────────────────────────────
  List<VocabCollection> collections = [];
  VocabCollection? selectedCollection;

  List<VocabList> currentLists = [];
  VocabList? selectedList;

  List<VocabItem> currentItems = [];

  Set<String> selectedForMultiPractice = {};

  AppView view = AppView.lists;
  bool isLoading = false;
  String? errorMessage;

  // ── Collections ───────────────────────────────────────────────────────────

  Future<void> loadCollections() async {
    isLoading = true;
    notifyListeners();
    try {
      collections = await _repo.getCollections();
    } catch (e) {
      errorMessage = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void toggleMultiPracticeSelection(String listId) {
    if (selectedForMultiPractice.contains(listId)) {
      selectedForMultiPractice.remove(listId);
    } else {
      selectedForMultiPractice.add(listId);
    }
    notifyListeners();
  }

  void clearMultiPracticeSelection() {
    selectedForMultiPractice.clear();
    notifyListeners();
  }

  Future<void> selectCollection(VocabCollection c) async {
    selectedCollection = c;
    selectedList = null;
    currentItems = [];
    selectedForMultiPractice.clear();
    view = AppView.lists;
    notifyListeners();
    await _loadLists(c.id);
  }

  Future<void> addCollection(String name, {String? description}) async {
    final now = DateTime.now();
    final c = VocabCollection(
      id: _uuid.v4(),
      name: name.trim(),
      description: description?.trim(),
      createdAt: now,
      updatedAt: now,
    );
    await _repo.insertCollection(c);
    await loadCollections();
  }

  Future<void> editCollection(
      VocabCollection c, String name, String? description) async {
    final updated =
        c.copyWith(name: name.trim(), description: description?.trim(), updatedAt: DateTime.now());
    await _repo.updateCollection(updated);
    collections = collections.map((e) => e.id == c.id ? updated : e).toList();
    if (selectedCollection?.id == c.id) selectedCollection = updated;
    notifyListeners();
  }

  Future<void> deleteCollection(String id) async {
    await _repo.deleteCollection(id);
    collections.removeWhere((e) => e.id == id);
    if (selectedCollection?.id == id) {
      selectedCollection = null;
      selectedList = null;
      currentLists = [];
      currentItems = [];
    }
    notifyListeners();
  }

  // ── Lists ─────────────────────────────────────────────────────────────────

  Future<void> _loadLists(String collectionId) async {
    currentLists = await _repo.getListsByCollection(collectionId);
    notifyListeners();
  }

  Future<void> selectList(VocabList list) async {
    selectedList = list;
    view = AppView.items;
    notifyListeners();
    currentItems = await _repo.getItemsByList(list.id);
    notifyListeners();
  }

  Future<void> backToLists() async {
    selectedList = null;
    currentItems = [];
    view = AppView.lists;
    notifyListeners();
  }

  Future<void> addList(String name, {String? description}) async {
    if (selectedCollection == null) return;
    final now = DateTime.now();
    final list = VocabList(
      id: _uuid.v4(),
      collectionId: selectedCollection!.id,
      name: name.trim(),
      description: description?.trim(),
      createdAt: now,
      updatedAt: now,
    );
    await _repo.insertList(list);
    await _loadLists(selectedCollection!.id);
  }

  Future<void> editList(VocabList list, String name, String? description) async {
    final updated = list.copyWith(
        name: name.trim(), description: description?.trim(), updatedAt: DateTime.now());
    await _repo.updateList(updated);
    currentLists =
        currentLists.map((e) => e.id == list.id ? updated : e).toList();
    if (selectedList?.id == list.id) selectedList = updated;
    notifyListeners();
  }

  Future<void> deleteList(String id) async {
    await _repo.deleteList(id);
    currentLists.removeWhere((e) => e.id == id);
    if (selectedList?.id == id) {
      selectedList = null;
      currentItems = [];
      view = AppView.lists;
    }
    notifyListeners();
  }

  // ── Items ─────────────────────────────────────────────────────────────────

  Future<void> addItem(String key, String value) async {
    if (selectedList == null) return;
    final now = DateTime.now();
    final item = VocabItem(
      id: _uuid.v4(),
      listId: selectedList!.id,
      key: key.trim(),
      value: value.trim(),
      sortOrder: currentItems.length,
      createdAt: now,
      updatedAt: now,
    );
    await _repo.insertItem(item);
    currentItems.add(item);

    // Sync itemCount
    selectedList =
        selectedList!.copyWith(itemCount: selectedList!.itemCount + 1);
    currentLists = currentLists
        .map((l) => l.id == selectedList!.id ? selectedList! : l)
        .toList();

    notifyListeners();
  }

  Future<void> editItem(VocabItem item, String key, String value) async {
    final updated =
        item.copyWith(key: key.trim(), value: value.trim(), updatedAt: DateTime.now());
    await _repo.updateItem(updated);
    currentItems =
        currentItems.map((e) => e.id == item.id ? updated : e).toList();
    notifyListeners();
  }

  Future<void> deleteItem(String id) async {
    await _repo.deleteItem(id);
    currentItems.removeWhere((e) => e.id == id);

    // Sync itemCount
    if (selectedList != null) {
      selectedList =
          selectedList!.copyWith(itemCount: selectedList!.itemCount - 1);
      currentLists = currentLists
          .map((l) => l.id == selectedList!.id ? selectedList! : l)
          .toList();
    }

    notifyListeners();
  }

  /// Fetches items for any list without changing selected state.
  Future<List<VocabItem>> fetchItemsByList(String listId) =>
      _repo.getItemsByList(listId);

  /// Called automatically when a practice session ends without any mistakes.
  Future<void> autoMarkCompleted(String listId) async {
    await _repo.setListCompleted(listId, completed: true);
    _updateLocalCompleted(listId, completed: true);
  }

  /// Called by the user to reset a completed list back to not completed.
  Future<void> resetListCompleted(VocabList list) async {
    await _repo.setListCompleted(list.id, completed: false);
    _updateLocalCompleted(list.id, completed: false);
  }

  void _updateLocalCompleted(String listId, {required bool completed}) {
    currentLists = currentLists
        .map((l) => l.id == listId ? l.copyWith(isCompleted: completed) : l)
        .toList();
    if (selectedList?.id == listId) {
      selectedList = selectedList!.copyWith(isCompleted: completed);
    }
    notifyListeners();
  }
}

// ── InheritedWidget scope ──────────────────────────────────────────────────

class VocabAppScope extends InheritedNotifier<VocabAppNotifier> {
  const VocabAppScope({
    super.key,
    required VocabAppNotifier notifier,
    required Widget child,
  }) : super(notifier: notifier, child: child);

  static VocabAppNotifier of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<VocabAppScope>();
    assert(scope != null, 'No VocabAppScope found in context');
    return scope!.notifier!;
  }
}

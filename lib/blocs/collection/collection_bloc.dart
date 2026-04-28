import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import '../../services/database_helper.dart';
import '../../models/collection.dart';
import 'collection_event.dart';
import 'collection_state.dart';

class CollectionBloc extends Bloc<CollectionEvent, CollectionState> {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final _uuid = const Uuid();

  CollectionBloc() : super(CollectionInitial()) {
    on<LoadCollections>(_onLoadCollections);
    on<AddCollection>(_onAddCollection);
    on<UpdateCollection>(_onUpdateCollection);
    on<DeleteCollection>(_onDeleteCollection);
  }

  Future<void> _onLoadCollections(LoadCollections event, Emitter<CollectionState> emit) async {
    emit(CollectionLoading());
    try {
      final collections = await _dbHelper.getCollections();
      emit(CollectionLoaded(collections));
    } catch (e) {
      emit(CollectionError(e.toString()));
    }
  }

  Future<void> _onAddCollection(AddCollection event, Emitter<CollectionState> emit) async {
    try {
      final now = DateTime.now();
      final newCollection = Collection(
        id: _uuid.v4(),
        name: event.name,
        createdAt: now,
        updatedAt: now,
      );
      await _dbHelper.createCollection(newCollection);
      add(LoadCollections());
    } catch (e) {
      emit(CollectionError(e.toString()));
    }
  }

  Future<void> _onUpdateCollection(UpdateCollection event, Emitter<CollectionState> emit) async {
    try {
      final updatedCollection = event.collection.copyWith(updatedAt: DateTime.now());
      await _dbHelper.updateCollection(updatedCollection);
      add(LoadCollections());
    } catch (e) {
      emit(CollectionError(e.toString()));
    }
  }

  Future<void> _onDeleteCollection(DeleteCollection event, Emitter<CollectionState> emit) async {
    try {
      await _dbHelper.deleteCollection(event.id);
      add(LoadCollections());
    } catch (e) {
      emit(CollectionError(e.toString()));
    }
  }
}

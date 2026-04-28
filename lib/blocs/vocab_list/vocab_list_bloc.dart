import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import '../../services/database_helper.dart';
import '../../models/vocab_list.dart';
import 'vocab_list_event.dart';
import 'vocab_list_state.dart';

class VocabListBloc extends Bloc<VocabListEvent, VocabListState> {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final _uuid = const Uuid();

  VocabListBloc() : super(VocabListInitial()) {
    on<LoadVocabLists>(_onLoadVocabLists);
    on<AddVocabList>(_onAddVocabList);
    on<UpdateVocabList>(_onUpdateVocabList);
    on<DeleteVocabList>(_onDeleteVocabList);
  }

  Future<void> _onLoadVocabLists(LoadVocabLists event, Emitter<VocabListState> emit) async {
    emit(VocabListLoading());
    try {
      final vocabLists = await _dbHelper.getVocabLists(event.collectionId);
      emit(VocabListLoaded(vocabLists));
    } catch (e) {
      emit(VocabListError(e.toString()));
    }
  }

  Future<void> _onAddVocabList(AddVocabList event, Emitter<VocabListState> emit) async {
    try {
      final now = DateTime.now();
      final newList = VocabList(
        id: _uuid.v4(),
        collectionId: event.collectionId,
        name: event.name,
        createdAt: now,
        updatedAt: now,
      );
      await _dbHelper.createVocabList(newList);
      add(LoadVocabLists(event.collectionId));
    } catch (e) {
      emit(VocabListError(e.toString()));
    }
  }

  Future<void> _onUpdateVocabList(UpdateVocabList event, Emitter<VocabListState> emit) async {
    try {
      final updatedList = event.vocabList.copyWith(updatedAt: DateTime.now());
      await _dbHelper.updateVocabList(updatedList);
      add(LoadVocabLists(event.vocabList.collectionId));
    } catch (e) {
      emit(VocabListError(e.toString()));
    }
  }

  Future<void> _onDeleteVocabList(DeleteVocabList event, Emitter<VocabListState> emit) async {
    try {
      await _dbHelper.deleteVocabList(event.id);
      add(LoadVocabLists(event.collectionId));
    } catch (e) {
      emit(VocabListError(e.toString()));
    }
  }
}

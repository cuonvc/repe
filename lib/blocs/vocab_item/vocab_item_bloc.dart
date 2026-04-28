import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import '../../services/database_helper.dart';
import '../../models/vocab_item.dart';
import 'vocab_item_event.dart';
import 'vocab_item_state.dart';

class VocabItemBloc extends Bloc<VocabItemEvent, VocabItemState> {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final _uuid = const Uuid();

  VocabItemBloc() : super(VocabItemInitial()) {
    on<LoadVocabItems>(_onLoadVocabItems);
    on<AddVocabItem>(_onAddVocabItem);
    on<UpdateVocabItem>(_onUpdateVocabItem);
    on<DeleteVocabItem>(_onDeleteVocabItem);
  }

  Future<void> _onLoadVocabItems(LoadVocabItems event, Emitter<VocabItemState> emit) async {
    emit(VocabItemLoading());
    try {
      final vocabItems = await _dbHelper.getVocabItems(event.listId);
      emit(VocabItemLoaded(vocabItems));
    } catch (e) {
      emit(VocabItemError(e.toString()));
    }
  }

  Future<void> _onAddVocabItem(AddVocabItem event, Emitter<VocabItemState> emit) async {
    try {
      final now = DateTime.now();
      final newItem = VocabItem(
        id: _uuid.v4(),
        listId: event.listId,
        keyText: event.keyText,
        valueText: event.valueText,
        createdAt: now,
        updatedAt: now,
      );
      await _dbHelper.createVocabItem(newItem);
      add(LoadVocabItems(event.listId));
    } catch (e) {
      emit(VocabItemError(e.toString()));
    }
  }

  Future<void> _onUpdateVocabItem(UpdateVocabItem event, Emitter<VocabItemState> emit) async {
    try {
      final updatedItem = event.vocabItem.copyWith(updatedAt: DateTime.now());
      await _dbHelper.updateVocabItem(updatedItem);
      add(LoadVocabItems(event.vocabItem.listId));
    } catch (e) {
      emit(VocabItemError(e.toString()));
    }
  }

  Future<void> _onDeleteVocabItem(DeleteVocabItem event, Emitter<VocabItemState> emit) async {
    try {
      await _dbHelper.deleteVocabItem(event.id);
      add(LoadVocabItems(event.listId));
    } catch (e) {
      emit(VocabItemError(e.toString()));
    }
  }
}

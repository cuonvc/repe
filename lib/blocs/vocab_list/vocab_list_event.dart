import 'package:equatable/equatable.dart';
import '../../models/vocab_list.dart';

abstract class VocabListEvent extends Equatable {
  const VocabListEvent();

  @override
  List<Object> get props => [];
}

class LoadVocabLists extends VocabListEvent {
  final String collectionId;

  const LoadVocabLists(this.collectionId);

  @override
  List<Object> get props => [collectionId];
}

class AddVocabList extends VocabListEvent {
  final String collectionId;
  final String name;

  const AddVocabList(this.collectionId, this.name);

  @override
  List<Object> get props => [collectionId, name];
}

class UpdateVocabList extends VocabListEvent {
  final VocabList vocabList;

  const UpdateVocabList(this.vocabList);

  @override
  List<Object> get props => [vocabList];
}

class DeleteVocabList extends VocabListEvent {
  final String id;
  final String collectionId;

  const DeleteVocabList(this.id, this.collectionId);

  @override
  List<Object> get props => [id, collectionId];
}

import 'package:equatable/equatable.dart';
import '../../models/vocab_item.dart';

abstract class VocabItemEvent extends Equatable {
  const VocabItemEvent();

  @override
  List<Object> get props => [];
}

class LoadVocabItems extends VocabItemEvent {
  final String listId;

  const LoadVocabItems(this.listId);

  @override
  List<Object> get props => [listId];
}

class AddVocabItem extends VocabItemEvent {
  final String listId;
  final String keyText;
  final String valueText;

  const AddVocabItem(this.listId, this.keyText, this.valueText);

  @override
  List<Object> get props => [listId, keyText, valueText];
}

class UpdateVocabItem extends VocabItemEvent {
  final VocabItem vocabItem;

  const UpdateVocabItem(this.vocabItem);

  @override
  List<Object> get props => [vocabItem];
}

class DeleteVocabItem extends VocabItemEvent {
  final String id;
  final String listId;

  const DeleteVocabItem(this.id, this.listId);

  @override
  List<Object> get props => [id, listId];
}

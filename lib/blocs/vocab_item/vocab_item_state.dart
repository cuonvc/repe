import 'package:equatable/equatable.dart';
import '../../models/vocab_item.dart';

abstract class VocabItemState extends Equatable {
  const VocabItemState();

  @override
  List<Object> get props => [];
}

class VocabItemInitial extends VocabItemState {}

class VocabItemLoading extends VocabItemState {}

class VocabItemLoaded extends VocabItemState {
  final List<VocabItem> vocabItems;

  const VocabItemLoaded(this.vocabItems);

  @override
  List<Object> get props => [vocabItems];
}

class VocabItemError extends VocabItemState {
  final String message;

  const VocabItemError(this.message);

  @override
  List<Object> get props => [message];
}

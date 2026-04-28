import 'package:equatable/equatable.dart';
import '../../models/vocab_list.dart';

abstract class VocabListState extends Equatable {
  const VocabListState();

  @override
  List<Object> get props => [];
}

class VocabListInitial extends VocabListState {}

class VocabListLoading extends VocabListState {}

class VocabListLoaded extends VocabListState {
  final List<VocabList> vocabLists;

  const VocabListLoaded(this.vocabLists);

  @override
  List<Object> get props => [vocabLists];
}

class VocabListError extends VocabListState {
  final String message;

  const VocabListError(this.message);

  @override
  List<Object> get props => [message];
}

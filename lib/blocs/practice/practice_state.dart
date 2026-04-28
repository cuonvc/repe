import 'package:equatable/equatable.dart';
import '../../models/vocab_item.dart';

abstract class PracticeState extends Equatable {
  const PracticeState();

  @override
  List<Object?> get props => [];
}

class PracticeInitial extends PracticeState {}

class PracticeInProgress extends PracticeState {
  final List<VocabItem> queue;
  final VocabItem currentItem;
  final bool showError;
  final bool isHovering;

  const PracticeInProgress({
    required this.queue,
    required this.currentItem,
    this.showError = false,
    this.isHovering = false,
  });

  PracticeInProgress copyWith({
    List<VocabItem>? queue,
    VocabItem? currentItem,
    bool? showError,
    bool? isHovering,
  }) {
    return PracticeInProgress(
      queue: queue ?? this.queue,
      currentItem: currentItem ?? this.currentItem,
      showError: showError ?? this.showError,
      isHovering: isHovering ?? this.isHovering,
    );
  }

  @override
  List<Object?> get props => [queue, currentItem, showError, isHovering];
}

class PracticeCompleted extends PracticeState {}

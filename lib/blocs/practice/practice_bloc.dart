import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/vocab_item.dart';
import 'practice_event.dart';
import 'practice_state.dart';

class PracticeBloc extends Bloc<PracticeEvent, PracticeState> {
  PracticeBloc() : super(PracticeInitial()) {
    on<StartPractice>(_onStartPractice);
    on<SubmitAnswer>(_onSubmitAnswer);
    on<SkipItem>(_onSkipItem);
    on<ToggleHover>(_onToggleHover);
  }

  void _onStartPractice(StartPractice event, Emitter<PracticeState> emit) {
    if (event.items.isEmpty) {
      emit(PracticeCompleted());
      return;
    }
    final queue = List<VocabItem>.from(event.items);
    // Shuffle the queue or keep it as is. For now, keep as is.
    final currentItem = queue.removeAt(0);
    emit(PracticeInProgress(queue: queue, currentItem: currentItem));
  }

  void _onSubmitAnswer(SubmitAnswer event, Emitter<PracticeState> emit) {
    if (state is! PracticeInProgress) return;
    final currentState = state as PracticeInProgress;

    final userInput = event.answer.trim();
    final correctValue = currentState.currentItem.valueText.trim();

    final inputParts = userInput.split(',').map((e) => e.trim().toLowerCase()).toList();
    final correctParts = correctValue.split(',').map((e) => e.trim().toLowerCase()).toList();

    bool isCorrect = false;
    for (var part in inputParts) {
      if (correctParts.contains(part) && part.isNotEmpty) {
        isCorrect = true;
        break;
      }
    }

    if (isCorrect) {
      if (currentState.queue.isEmpty) {
        emit(PracticeCompleted());
      } else {
        final newQueue = List<VocabItem>.from(currentState.queue);
        final nextItem = newQueue.removeAt(0);
        emit(PracticeInProgress(queue: newQueue, currentItem: nextItem));
      }
    } else {
      emit(currentState.copyWith(showError: true));
    }
  }

  void _onSkipItem(SkipItem event, Emitter<PracticeState> emit) {
    if (state is! PracticeInProgress) return;
    final currentState = state as PracticeInProgress;

    final newQueue = List<VocabItem>.from(currentState.queue);
    // Move current item to the end of the queue
    newQueue.add(currentState.currentItem);
    final nextItem = newQueue.removeAt(0);

    emit(PracticeInProgress(
      queue: newQueue,
      currentItem: nextItem,
      showError: false,
      isHovering: false,
    ));
  }

  void _onToggleHover(ToggleHover event, Emitter<PracticeState> emit) {
    if (state is! PracticeInProgress) return;
    final currentState = state as PracticeInProgress;
    emit(currentState.copyWith(isHovering: event.isHovering));
  }
}

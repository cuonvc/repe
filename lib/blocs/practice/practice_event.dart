import 'package:equatable/equatable.dart';
import '../../models/vocab_item.dart';

abstract class PracticeEvent extends Equatable {
  const PracticeEvent();

  @override
  List<Object?> get props => [];
}

class StartPractice extends PracticeEvent {
  final List<VocabItem> items;

  const StartPractice(this.items);

  @override
  List<Object?> get props => [items];
}

class SubmitAnswer extends PracticeEvent {
  final String answer;

  const SubmitAnswer(this.answer);

  @override
  List<Object?> get props => [answer];
}

class SkipItem extends PracticeEvent {}

class ToggleHover extends PracticeEvent {
  final bool isHovering;

  const ToggleHover(this.isHovering);

  @override
  List<Object?> get props => [isHovering];
}

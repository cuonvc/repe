import 'package:flutter/foundation.dart';
import '../../domain/entities/vocab_item.dart';

class PracticeNotifier extends ChangeNotifier {
  final List<VocabItem> _queue;
  final int _totalItems;

  PracticeNotifier(List<VocabItem> items)
      : _queue = List.of(items),
        _totalItems = items.length;

  bool _showHint = false;
  bool _isWrong = false;
  bool _isCorrect = false;
  bool _isComplete = false;

  // ── Getters ───────────────────────────────────────────────────────────────

  VocabItem? get currentItem => _queue.isEmpty ? null : _queue.first;
  bool get showHint => _showHint;
  bool get isWrong => _isWrong;
  bool get isCorrect => _isCorrect;
  bool get isComplete => _isComplete;
  int get remaining => _queue.length;
  int get totalItems => _totalItems;
  int get completedItems => _totalItems - _queue.length;
  double get progress =>
      _totalItems == 0 ? 1.0 : completedItems / _totalItems;

  // ── Actions ───────────────────────────────────────────────────────────────

  void toggleHint() {
    _showHint = !_showHint;
    notifyListeners();
  }

  /// Submit an answer. Returns true if correct.
  bool submit(String answer) {
    final item = currentItem;
    if (item == null) return false;

    final valueWords = item.value.split(',').map((w) => w.trim().toLowerCase()).where((w) => w.isNotEmpty).toSet();
    final answerWords = answer.split(',').map((w) => w.trim().toLowerCase()).where((w) => w.isNotEmpty).toList();

    final correct = answerWords.isNotEmpty && answerWords.every((w) => valueWords.contains(w));

    if (correct) {
      _isCorrect = true;
      _isWrong = false;
      _showHint = false;
      notifyListeners();

      Future.delayed(const Duration(milliseconds: 600), () {
        _queue.removeAt(0);
        _isCorrect = false;
        if (_queue.isEmpty) _isComplete = true;
        notifyListeners();
      });
    } else {
      _isWrong = true;
      _showHint = false;
      notifyListeners();

      // Auto-skip after brief delay: move to end of queue
      Future.delayed(const Duration(milliseconds: 700), () {
        final moved = _queue.removeAt(0);
        _queue.add(moved);
        _isWrong = false;
        notifyListeners();
      });
    }

    return correct;
  }

  /// Manual skip: move current item to end of queue.
  void skip() {
    if (_queue.isEmpty) return;
    final moved = _queue.removeAt(0);
    _queue.add(moved);
    _showHint = false;
    _isWrong = false;
    _isCorrect = false;
    notifyListeners();
  }

  void reset() {
    // Cannot reset because original list is not stored;
    // caller should create a new PracticeNotifier.
  }
}

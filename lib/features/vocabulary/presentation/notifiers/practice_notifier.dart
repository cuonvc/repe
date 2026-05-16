import 'package:flutter/foundation.dart';
import '../../domain/entities/vocab_item.dart';

class PracticeItem {
  final VocabItem item;
  int retryDelay;

  PracticeItem(this.item, {this.retryDelay = 0});
}

class PracticeNotifier extends ChangeNotifier {
  final List<PracticeItem> _queue;
  final int _totalItems;

  PracticeNotifier(List<VocabItem> items, {bool isSwapped = false})
    : _totalItems = items.length,
      _isSwapped = isSwapped,
      _queue = (List<VocabItem>.from(
        items,
      )..shuffle()).map((i) => PracticeItem(i)).toList();
  bool _showHint = false;
  bool _isWrong = false;
  bool _isCorrect = false;
  bool _isComplete = false;
  bool _hadAnyError = false; // Tracks if ANY mistake/hint/skip happened
  bool _currentWasMistaken =
      false; // Theo dõi xem item hiện tại có bị sai lần nào không
  bool _isSwapped = false; // Chế độ Key -> Value hay ngược lại

  // ── Getters ───────────────────────────────────────────────────────────────

  VocabItem? get currentItem => _queue.isEmpty ? null : _queue.first.item;
  bool get showHint => _showHint;
  bool get isWrong => _isWrong;
  bool get isCorrect => _isCorrect;
  bool get isComplete => _isComplete;
  bool get wasPerfect => _isComplete && !_hadAnyError;
  int get remaining => _queue.length;
  int get totalItems => _totalItems;
  int get completedItems => _totalItems - _queue.length;
  double get progress => _totalItems == 0 ? 1.0 : completedItems / _totalItems;
  bool get isSwapped => _isSwapped;

  /// Nội dung hiển thị làm câu hỏi (tùy theo chế độ swap)
  String get displayQuestion =>
      _isSwapped ? (currentItem?.value ?? "") : (currentItem?.key ?? "");

  /// Nội dung gợi ý (tùy theo chế độ swap)
  String get displayHint =>
      _isSwapped ? (currentItem?.key ?? "") : (currentItem?.value ?? "");

  // ── Actions ───────────────────────────────────────────────────────────────

  void toggleHint() {
    _showHint = !_showHint;
    if (_showHint) {
      _currentWasMistaken = true;
      _hadAnyError = true;
    }
    notifyListeners();
  }

  void toggleSwap() {
    _isSwapped = !_isSwapped;
    notifyListeners();
  }

  /// Submit an answer. Returns true if correct.
  ///
  /// **Correct** → item is permanently removed from the queue.
  /// **Wrong**   → item is reinserted after an adaptive offset, then the
  ///               counter increments so the *next* encounter uses a longer delay:
  ///   - 0 prior reinserts → 2 positions later
  ///   - 1 prior reinsert  → 4 positions later
  ///   - 2 prior reinserts → 6 positions later
  ///   - 3+ prior reinserts → pushed ¾ toward the end (reduced frequency)
  bool submit(String answer) {
    final current = _queue.isNotEmpty ? _queue.first : null;
    if (current == null) return false;

    final targetValue = _isSwapped ? current.item.key : current.item.value;

    final valueWords = targetValue
        .split(',')
        .map((w) => w.trim().toLowerCase())
        .where((w) => w.isNotEmpty)
        .toSet();
    final answerWords = answer
        .split(',')
        .map((w) => w.trim().toLowerCase())
        .where((w) => w.isNotEmpty)
        .toList();

    final correct =
        answerWords.isNotEmpty &&
        answerWords.every((w) => valueWords.contains(w));

    if (correct) {
      _isCorrect = true;
      _isWrong = false;
      _showHint = false;
      notifyListeners();

      Future.delayed(const Duration(milliseconds: 600), () {
        if (_queue.isEmpty) return;

        final completed = _queue.removeAt(0);

        if (_currentWasMistaken) {
          // Nếu đã từng sai trong lần encounter này, đẩy về sau
          final insertIndex = _adaptiveOffset(completed.retryDelay);
          completed.retryDelay++; // Tăng counter cho lần gặp sau
          _queue.insert(insertIndex, completed);
        }
        // Nếu chưa từng sai, item biến mất (hoàn thành)

        _currentWasMistaken = false; // Reset cho item tiếp theo
        _isCorrect = false;
        if (_queue.isEmpty) _isComplete = true;
        notifyListeners();
      });
    } else {
      _isWrong = true;
      _showHint = false;
      _currentWasMistaken = true; // Đánh dấu đã bị sai
      _hadAnyError = true;

      notifyListeners();

      Future.delayed(const Duration(milliseconds: 1200), () {
        _isWrong = false;
        notifyListeners();
      });
    }

    return correct;
  }

  /// Skip the current item — treated as a miss with the same adaptive delay.
  void skip() {
    if (_queue.isEmpty) return;

    _hadAnyError = true;
    final moved = _queue.removeAt(0);
    final insertIndex = _adaptiveOffset(moved.retryDelay);
    moved.retryDelay++;
    _queue.insert(insertIndex, moved);

    _currentWasMistaken = false; // Reset cho item tiếp theo
    _showHint = false;
    _isWrong = false;
    _isCorrect = false;
    notifyListeners();
  }

  // ── Adaptive offset ───────────────────────────────────────────────────────

  /// Returns the insertion index for an item that has been reinserted
  /// [retryCount] times before (i.e. how many prior reinserts it has had).
  ///
  /// | Prior reinserts | Offset          |
  /// |-----------------|------------------|
  /// | 0 (first miss)  | 2 items later   |
  /// | 1               | 4 items later   |
  /// | 2               | 6 items later   |
  /// | 3+              | ≈75% toward end |
  int _adaptiveOffset(int retryCount) {
    final qLen = _queue.length;
    if (qLen == 0) return 0;
    int offset;
    if (retryCount == 0) {
      offset = 2;
    } else if (retryCount == 1) {
      offset = 4;
    } else if (retryCount == 2) {
      offset = 6;
    } else {
      offset = (qLen * 0.75).round();
    }
    // Ensure min <= offset <= qLen (avoid invalid clamp args)
    final min = (retryCount >= 3 && qLen >= 6) ? 6 : 0;
    if (offset < min) offset = min;
    if (offset > qLen) offset = qLen;
    return offset;
  }

  void reset() {}
}

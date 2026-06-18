import 'package:flutter/foundation.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../domain/entities/vocab_item.dart';
import 'package:repe/core/groq/groq_rest_service.dart';

enum PracticeMode { normal, swapped, ai, sentenceTranslation }

class PracticeItem {
  final VocabItem item;
  int retryDelay;

  PracticeItem(this.item, {this.retryDelay = 0});
}

class PracticeNotifier extends ChangeNotifier {
  final List<PracticeItem> _queue;
  final int _totalItems;

  PracticeNotifier(List<VocabItem> items, {PracticeMode mode = PracticeMode.normal})
    : _totalItems = items.length,
      _practiceMode = mode,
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
  PracticeMode _practiceMode = PracticeMode.normal;
  bool _isCheckingAi = false;
  bool _hasCheckedAi = false;
  String? _aiFeedback;
  // ── Sentence Translation specific state ───────────────────────────────────
  String? _currentVietnameseSentence;
  String? _currentCorrectEnglish;
  List<String> _currentUsedVocab = [];
  bool _isGeneratingSentence = false;
  final _groqService = GroqRestService();
  final _audioPlayer = AudioPlayer();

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
  bool get isSwapped => _practiceMode == PracticeMode.swapped;
  bool get isAiMode => _practiceMode == PracticeMode.ai;
  bool get isSentenceTranslationMode =>
      _practiceMode == PracticeMode.sentenceTranslation;
  bool get isCheckingAi => _isCheckingAi;
  bool get hasCheckedAi => _hasCheckedAi;
  String? get aiFeedback => _aiFeedback;
  String? get currentVietnameseSentence => _currentVietnameseSentence;
  String? get currentCorrectEnglish => _currentCorrectEnglish;
  List<String> get currentUsedVocab => _currentUsedVocab;
  bool get isGeneratingSentence => _isGeneratingSentence;

  /// Nội dung hiển thị làm câu hỏi (tùy theo chế độ)
  String get displayQuestion =>
      isSwapped ? (currentItem?.value ?? "") : (currentItem?.key ?? "");

  /// Nội dung gợi ý (tùy theo chế độ)
  String get displayHint =>
      isSwapped ? (currentItem?.key ?? "") : (currentItem?.value ?? "");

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
    if (_practiceMode == PracticeMode.normal) {
      _practiceMode = PracticeMode.swapped;
    } else if (_practiceMode == PracticeMode.swapped) {
      _practiceMode = PracticeMode.normal;
    }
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

  /// Loads a Vietnamese sentence for the current item (sentenceTranslation mode).
  Future<void> loadVietnameseSentence() async {
    if (_queue.isEmpty) return;
    _isGeneratingSentence = true;
    _currentVietnameseSentence = null;
    _currentCorrectEnglish = null;
    _currentUsedVocab = [];
    notifyListeners();

    // Use up to 3 items from the queue as context for the sentence
    final vocabItems = _queue
        .take(3)
        .map((pi) => {'key': pi.item.key, 'value': pi.item.value})
        .toList();

    final result = await _groqService.generateVietnameseSentence(vocabItems);
    _isGeneratingSentence = false;
    if (result != null) {
      _currentVietnameseSentence =
          result['vietnamese_sentence']?.toString() ?? '';
      _currentCorrectEnglish = result['english_answer']?.toString() ?? '';
      final used = result['used_vocab'];
      if (used is List) {
        _currentUsedVocab = used.map((e) => e.toString()).toList();
      }
    } else {
      // Fallback: show vocab value as Vietnamese prompt
      _currentVietnameseSentence = _queue.first.item.value;
      _currentCorrectEnglish = _queue.first.item.key;
    }
    notifyListeners();
  }

  Future<bool> submit(String answer) async {
    final current = _queue.isNotEmpty ? _queue.first : null;
    if (current == null) return false;

    bool correct = false;

    if (isSentenceTranslationMode) {
      _isCheckingAi = true;
      _aiFeedback = null;
      notifyListeners();

      final viSentence = _currentVietnameseSentence ?? current.item.value;
      final correctEn = _currentCorrectEnglish ?? current.item.key;
      final result = await _groqService.checkSentenceTranslation(
        viSentence,
        correctEn,
        answer,
      );
      _isCheckingAi = false;
      _hasCheckedAi = true;
      if (result != null) {
        correct = result['is_acceptable'] == true;
        List<String> feedbacks = [];
        if (result['translation_error'] != null &&
            result['translation_error'].toString().isNotEmpty) {
          feedbacks.add('Lỗi dịch: ${result['translation_error']}');
        }
        if (result['suggested_translation'] != null &&
            result['suggested_translation'].toString().isNotEmpty) {
          feedbacks.add('Gợi ý: ${result['suggested_translation']}');
        }
        _aiFeedback = feedbacks.isEmpty ? null : feedbacks.join('\n\n');
      } else {
        correct = false;
        _aiFeedback = 'API Error: Could not check the translation.';
      }
      notifyListeners();
    } else if (isAiMode) {
      _isCheckingAi = true;
      _aiFeedback = null;
      notifyListeners();

      final targetVocab = current.item.key;
      final result = await _groqService.verifySentence(targetVocab, answer);
      _isCheckingAi = false;
      _hasCheckedAi = true;
      if (result != null) {
        correct = result['is_acceptable'] == true;
        
        List<String> feedbacks = [];
        if (result['grammar_error'] != null && result['grammar_error'].toString().isNotEmpty) {
          feedbacks.add("Grammar: ${result['grammar_error']}");
        }
        if (result['context_error'] != null && result['context_error'].toString().isNotEmpty) {
          feedbacks.add("Context: ${result['context_error']}");
        }
        if (result['suggested_sentence'] != null && result['suggested_sentence'].toString().isNotEmpty) {
          feedbacks.add("Suggested: ${result['suggested_sentence']}");
        }
        _aiFeedback = feedbacks.isEmpty ? null : feedbacks.join("\n\n");
      } else {
        correct = false;
        _aiFeedback = "API Error: Could not check the sentence.";
      }
      notifyListeners();
    } else {
      final targetValue = isSwapped ? current.item.key : current.item.value;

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

      correct =
          answerWords.isNotEmpty &&
          answerWords.every((w) => valueWords.contains(w));
    }

    if (correct) {
      _isCorrect = true;
      _isWrong = false;
      _showHint = false;
      _audioPlayer.play(AssetSource('audio/correct.mp3')).catchError((e) {
        debugPrint('Error playing sound: $e');
      });
      notifyListeners();

      if (!isAiMode && !isSentenceTranslationMode) {
        Future.delayed(const Duration(milliseconds: 600), () {
          next();
        });
      }
    } else {
      _isWrong = true;
      _showHint = !isAiMode && !isSentenceTranslationMode;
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

  /// Manually advance to the next item in the queue.
  void next() {
    if (_queue.isEmpty) return;

    final completed = _queue.removeAt(0);

    if (_currentWasMistaken && !isAiMode && !isSentenceTranslationMode) {
      // Nếu đã từng sai trong lần encounter này, đẩy về sau
      final insertIndex = _adaptiveOffset(completed.retryDelay);
      completed.retryDelay++; // Tăng counter cho lần gặp sau
      _queue.insert(insertIndex, completed);
    }
    // Nếu chưa từng sai hoặc ở chế độ AI/sentenceTranslation, item biến mất (hoàn thành)

    _currentWasMistaken = false; // Reset cho item tiếp theo
    _isCorrect = false;
    _aiFeedback = null;
    _hasCheckedAi = false;
    // In sentence translation mode, load the next sentence
    if (_queue.isNotEmpty && isSentenceTranslationMode) {
      loadVietnameseSentence();
    } else {
      _currentVietnameseSentence = null;
      _currentCorrectEnglish = null;
      _currentUsedVocab = [];
    }
    if (_queue.isEmpty) _isComplete = true;
    notifyListeners();
  }

  /// Skip the current item — treated as a miss with the same adaptive delay.
  void skip() {
    if (_queue.isEmpty) return;

    _hadAnyError = true;
    final moved = _queue.removeAt(0);
    if (!isAiMode && !isSentenceTranslationMode) {
      final insertIndex = _adaptiveOffset(moved.retryDelay);
      moved.retryDelay++;
      _queue.insert(insertIndex, moved);
    }

    _currentWasMistaken = false; // Reset cho item tiếp theo
    _showHint = false;
    _isWrong = false;
    _isCorrect = false;
    _aiFeedback = null;
    _hasCheckedAi = false;
    // In sentence translation mode, load next sentence
    if (_queue.isNotEmpty && isSentenceTranslationMode) {
      loadVietnameseSentence();
    } else {
      _currentVietnameseSentence = null;
      _currentCorrectEnglish = null;
      _currentUsedVocab = [];
    }
    if (_queue.isEmpty) _isComplete = true;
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

  void resetCheckedAi() {
    if (_hasCheckedAi) {
      _hasCheckedAi = false;
      _isWrong = false;
      notifyListeners();
    }
  }

  void reset() {}

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }
}

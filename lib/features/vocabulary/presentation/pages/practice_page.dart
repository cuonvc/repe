import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../../domain/entities/vocab_item.dart';
import '../app_theme.dart';
import '../notifiers/practice_notifier.dart';

class PracticePage extends StatefulWidget {
  final String listName;
  final List<VocabItem> items;
  final PracticeMode initialPracticeMode;

  const PracticePage({
    super.key,
    required this.listName,
    required this.items,
    this.initialPracticeMode = PracticeMode.normal,
  });

  @override
  State<PracticePage> createState() => _PracticePageState();
}

class _PracticePageState extends State<PracticePage>
    with SingleTickerProviderStateMixin {
  late final PracticeNotifier _notifier;
  late final AnimationController _shakeCtrl;
  late final Animation<double> _shakeAnim;
  final TextEditingController _answerCtrl = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  // Voice input
  final _speech = SpeechToText();
  bool _speechReady = false;
  bool _isInitializingSpeech = false;
  bool _isListening = false;
  bool _hasSubmitted = false;
  String? _speechError;
  String _sessionAccumulatedText = '';
  String _lastRecognizedWords = '';
  String? _englishLocaleId;
  String? _vietnameseLocaleId;

  @override
  void initState() {
    super.initState();
    _notifier = PracticeNotifier(
      widget.items,
      mode: widget.initialPracticeMode,
    );

    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _shakeAnim = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _shakeCtrl, curve: Curves.elasticIn));

    _notifier.addListener(_onNotifierChange);
    _answerCtrl.addListener(_onAnswerChanged);

    // Init speech recognition
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initSpeech();
    });

    // For sentence translation mode, generate the first sentence
    if (widget.initialPracticeMode == PracticeMode.sentenceTranslation) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _notifier.loadVietnameseSentence();
      });
    }
  }

  Future<bool> _initSpeech() async {
    if (_isInitializingSpeech) return _speechReady;
    if (mounted) {
      setState(() {
        _isInitializingSpeech = true;
        _speechError = null;
      });
    }

    bool ready = false;
    try {
      ready = await _speech.initialize(
        onError: (e) {
          debugPrint('[STT] error: ${e.errorMsg} (permanent: ${e.permanent})');
          if (mounted) {
            setState(() {
              _isListening = false;
              _speechError = 'Voice error: ${e.errorMsg}';
            });
          }
        },
        onStatus: (s) {
          debugPrint('[STT] status: $s');
          if (mounted) {
            setState(() {
              if (s == 'listening') {
                _isListening = true;
                _speechError = null;
              } else if (s == 'notListening' || s == 'done') {
                _isListening = false;
                _focusNode.requestFocus();
              }
            });
          }
        },
        debugLogging: true,
      );
      debugPrint('[STT] initialize() returned: $ready');

      if (ready) {
        try {
          final locales = await _speech.locales();
          for (final loc in locales) {
            debugPrint('[STT] found locale: ${loc.localeId} (${loc.name})');
            if (loc.localeId.toLowerCase().startsWith('en') &&
                _englishLocaleId == null) {
              _englishLocaleId = loc.localeId;
            } else if (loc.localeId.toLowerCase().startsWith('vi') &&
                _vietnameseLocaleId == null) {
              _vietnameseLocaleId = loc.localeId;
            }
          }
          debugPrint('[STT] Selected English Locale: $_englishLocaleId');
          debugPrint('[STT] Selected Vietnamese Locale: $_vietnameseLocaleId');
        } catch (e) {
          debugPrint('[STT] error fetching locales: $e');
        }
      }
    } catch (e) {
      debugPrint('[STT] initialize() exception: $e');
      ready = false;
      if (mounted) {
        setState(() {
          _speechError = 'Voice init failed: $e';
        });
      }
    }

    if (mounted) {
      setState(() {
        _speechReady = ready;
        _isInitializingSpeech = false;
      });
    }
    return ready;
  }

  void _onAnswerChanged() {
    _hasSubmitted = false;
    if ((_notifier.isAiMode || _notifier.isSentenceTranslationMode) &&
        _notifier.hasCheckedAi &&
        _answerCtrl.text.isNotEmpty) {
      _notifier.resetCheckedAi();
    }
  }

  void _onNotifierChange() {
    if (_notifier.isWrong) {
      _shakeCtrl.forward(from: 0);
    } else if (_notifier.isCorrect &&
        !_notifier.isAiMode &&
        !_notifier.isSentenceTranslationMode) {
      _answerCtrl.clear();
    }
  }

  @override
  void dispose() {
    _notifier.removeListener(_onNotifierChange);
    _answerCtrl.removeListener(_onAnswerChanged);
    _notifier.dispose();
    _shakeCtrl.dispose();
    _answerCtrl.dispose();
    _focusNode.dispose();
    _speech.stop();
    super.dispose();
  }

  Future<void> _toggleListening() async {
    if (_isInitializingSpeech) return;

    if (!_speechReady) {
      final ready = await _initSpeech();
      if (!ready) {
        if (mounted) {
          setState(() {
            _speechError ??=
                'Speech recognition unavailable. Check Windows microphone & Speech settings.';
          });
        }
        return;
      }
    }

    if (_isListening) {
      try {
        await _speech.stop();
      } catch (e) {
        debugPrint('[STT] stop() exception: $e');
      }
      if (mounted) {
        setState(() => _isListening = false);
      }
      return;
    }

    _sessionAccumulatedText = '';
    _lastRecognizedWords = '';
    final originalText = _hasSubmitted ? '' : _answerCtrl.text.trim();
    if (_hasSubmitted) {
      _answerCtrl.clear();
      _hasSubmitted = false;
    }

    // Only cancel if an existing session is still active
    if (_speech.isListening) {
      try {
        await _speech.cancel();
      } catch (e) {
        debugPrint('[STT] cancel() exception: $e');
      }
    }

    final isEnglishExpected = _notifier.isSwapped ||
        _notifier.isAiMode ||
        _notifier.isSentenceTranslationMode;
    final targetLocaleId =
        isEnglishExpected ? _englishLocaleId : _vietnameseLocaleId;
    debugPrint(
      '[STT] Listening started. Target locale: $targetLocaleId (English expected: $isEnglishExpected)',
    );

    if (mounted) {
      setState(() {
        _isListening = true;
        _speechError = null;
      });
    }

    try {
      await _speech.listen(
        onResult: (result) {
          if (!mounted) return;
          setState(() {
            final words = result.recognizedWords.trim();

            _handleSpeechResult(words);

            if (result.finalResult) {
              final last = _lastRecognizedWords.trim();
              if (last.isNotEmpty) {
                if (_sessionAccumulatedText.isEmpty) {
                  _sessionAccumulatedText = last;
                } else {
                  _sessionAccumulatedText = '$_sessionAccumulatedText $last';
                }
              }
              _lastRecognizedWords = '';
            }

            List<String> parts = [];
            if (originalText.isNotEmpty) parts.add(originalText);
            if (_sessionAccumulatedText.isNotEmpty) {
              parts.add(_sessionAccumulatedText);
            }

            final activeWords = _lastRecognizedWords.trim();
            if (activeWords.isNotEmpty) parts.add(activeWords);

            _answerCtrl.text = parts.join(' ');
            _answerCtrl.selection =
                TextSelection.collapsed(offset: _answerCtrl.text.length);
          });
        },
        listenOptions: SpeechListenOptions(
          listenFor: const Duration(seconds: 60),
          pauseFor: const Duration(seconds: 10),
          cancelOnError: true,
          localeId: targetLocaleId,
          listenMode: ListenMode.dictation,
        ),
      );
    } catch (e) {
      debugPrint('[STT] listen() exception: $e');
      if (mounted) {
        setState(() {
          _isListening = false;
          _speechError = 'Could not start voice input: $e';
        });
      }
    }
  }

  void _handleSpeechResult(String currentWords) {
    final last = _lastRecognizedWords.trim();
    final current = currentWords.trim();
    
    if (last.isEmpty) {
      _lastRecognizedWords = current;
      return;
    }
    
    if (current.isEmpty) {
      return;
    }
    
    final lastParts = last.split(' ').where((w) => w.isNotEmpty).toList();
    final currentParts = current.split(' ').where((w) => w.isNotEmpty).toList();
    
    int matchingCount = 0;
    while (matchingCount < lastParts.length && 
           matchingCount < currentParts.length && 
           lastParts[matchingCount].toLowerCase() == currentParts[matchingCount].toLowerCase()) {
      matchingCount++;
    }
    
    bool isContinuationOrCorrection = false;
    if (matchingCount == lastParts.length) {
      isContinuationOrCorrection = true;
    } else if (matchingCount > 0) {
      double matchRatio = matchingCount / lastParts.length;
      if (matchRatio >= 0.5) {
        isContinuationOrCorrection = true;
      }
    }
    
    if (!isContinuationOrCorrection) {
      if (_sessionAccumulatedText.isEmpty) {
        _sessionAccumulatedText = last;
      } else {
        _sessionAccumulatedText = '$_sessionAccumulatedText $last';
      }
    }
    
    _lastRecognizedWords = current;
  }

  Future<void> _submit() async {
    final text = _answerCtrl.text;
    if (text.trim().isEmpty) return;
    if (_notifier.isCheckingAi) return;

    _hasSubmitted = true;
    await _notifier.submit(text);
    if (mounted) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _focusNode.requestFocus(),
      );
    }
  }

  void _next() {
    _answerCtrl.clear();
    _notifier.next();
    _hasSubmitted = false;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _focusNode.requestFocus(),
    );
  }

  void _skip() {
    _answerCtrl.clear();
    _notifier.skip();
    _hasSubmitted = false;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _focusNode.requestFocus(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 600;
    return ListenableBuilder(
      listenable: _notifier,
      builder: (context, _) {
        if (_notifier.isComplete) {
          return _CompletionScreen(
            notifier: _notifier,
            wasPerfect: _notifier.wasPerfect,
          );
        }

        final item = _notifier.currentItem;
        if (item == null) return const SizedBox.shrink();

        return Scaffold(
          backgroundColor: AppColors.bgPrimary,
          appBar: AppBar(
            backgroundColor: AppColors.bgSecondary,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.close, color: AppColors.textSecondary),
              onPressed: () => Navigator.pop(context),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.listName,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  '${_notifier.completedItems} / ${_notifier.totalItems} completed',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          body: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
            child: Column(
              children: [
                // ── Progress bar ──────────────────────────────────────────────
                LinearProgressIndicator(
                  value: _notifier.progress,
                  backgroundColor: AppColors.surface,
                  valueColor: const AlwaysStoppedAnimation(AppColors.accent),
                  minHeight: 3,
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 600),
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: isMobile ? 16 : 32,
                                  vertical: isMobile ? 16 : 32,
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // ── Queue indicator ─────────────────────────────
                                    Text(
                                      '${_notifier.remaining} remaining',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    SizedBox(height: isMobile ? 16 : 32),
                                    // ── Flashcard ────────────────────────────────────
                                    AnimatedBuilder(
                                      animation: _shakeAnim,
                                      builder: (_, child) {
                                        final dx = _shakeCtrl.isAnimating
                                            ? 8 *
                                                      (_shakeAnim.value % 2 < 1
                                                          ? _shakeAnim.value % 1
                                                          : 1 - _shakeAnim.value % 1) -
                                                  4
                                            : 0.0;
                                        return Transform.translate(
                                          offset: Offset(dx * 4, 0),
                                          child: child,
                                        );
                                      },
                                      child: AnimatedContainer(
                                        duration: const Duration(milliseconds: 200),
                                        width: double.infinity,
                                        padding: const EdgeInsets.all(32),
                                        decoration: BoxDecoration(
                                          color: _notifier.isWrong
                                              ? AppColors.error.withOpacity(0.12)
                                              : _notifier.isCorrect
                                              ? AppColors.success.withOpacity(0.12)
                                              : AppColors.surface,
                                          borderRadius: BorderRadius.circular(20),
                                          border: Border.all(
                                            color: _notifier.isWrong
                                                ? AppColors.error.withOpacity(0.5)
                                                : _notifier.isCorrect
                                                ? AppColors.success.withOpacity(0.5)
                                                : AppColors.border,
                                            width: 1.5,
                                          ),
                                        ),
                                        child: Column(
                                          children: [
                                            Text(
                                              _notifier.isSentenceTranslationMode
                                                  ? 'TRANSLATE TO ENGLISH'
                                                  : _notifier.isAiMode
                                                  ? 'WRITE A SENTENCE USING THE WORD'
                                                  : 'TYPE THE TRANSLATION',
                                              style: const TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.textSecondary,
                                                letterSpacing: 1.5,
                                              ),
                                            ),
                                            const SizedBox(height: 20),
                                            // ── Sentence Translation: Vietnamese prompt ──
                                            if (_notifier.isSentenceTranslationMode) ...[
                                              if (_notifier.isGeneratingSentence)
                                                const Padding(
                                                  padding: EdgeInsets.symmetric(
                                                    vertical: 12,
                                                  ),
                                                  child: Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment.center,
                                                    children: [
                                                      SizedBox(
                                                        width: 18,
                                                        height: 18,
                                                        child:
                                                            CircularProgressIndicator(
                                                          strokeWidth: 2,
                                                          color: AppColors.accentLight,
                                                        ),
                                                      ),
                                                      SizedBox(width: 12),
                                                      Text(
                                                        'Generating sentence…',
                                                        style: TextStyle(
                                                          fontSize: 14,
                                                          color: AppColors.textSecondary,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                )
                                              else if (_notifier
                                                      .currentVietnameseSentence !=
                                                  null) ...[
                                                Text(
                                                  _notifier.currentVietnameseSentence!,
                                                  textAlign: TextAlign.center,
                                                  style: TextStyle(
                                                    fontSize: isMobile ? 20 : 28,
                                                    fontWeight: FontWeight.w700,
                                                    color: AppColors.textPrimary,
                                                    height: 1.3,
                                                  ),
                                                ),
                                                if (_notifier
                                                    .currentUsedVocab.isNotEmpty) ...[
                                                  const SizedBox(height: 10),
                                                  Wrap(
                                                    alignment: WrapAlignment.center,
                                                    spacing: 6,
                                                    children:
                                                        _notifier.currentUsedVocab
                                                            .map(
                                                              (w) => Container(
                                                                padding:
                                                                    const EdgeInsets.symmetric(
                                                                  horizontal: 8,
                                                                  vertical: 3,
                                                                ),
                                                                decoration: BoxDecoration(
                                                                  color:
                                                                      AppColors.accentDim,
                                                                  borderRadius:
                                                                      BorderRadius.circular(
                                                                    6,
                                                                  ),
                                                                ),
                                                                child: Text(
                                                                  w,
                                                                  style: const TextStyle(
                                                                    fontSize: 11,
                                                                    color:
                                                                        AppColors.accentLight,
                                                                    fontWeight:
                                                                        FontWeight.w600,
                                                                  ),
                                                                ),
                                                              ),
                                                            )
                                                            .toList(),
                                                  ),
                                                ],
                                              ],
                                            ] else
                                              Text(
                                                _notifier.displayQuestion,
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                  fontSize: isMobile ? 26 : 36,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.textPrimary,
                                                  height: 1.2,
                                                ),
                                              ),
                                            // ── Hint area ───────────────────────────────
                                            AnimatedSize(
                                              duration: const Duration(milliseconds: 200),
                                              child: _notifier.showHint
                                                  ? Padding(
                                                      padding: const EdgeInsets.only(
                                                        top: 16,
                                                      ),
                                                      child: Container(
                                                        padding:
                                                            const EdgeInsets.symmetric(
                                                              horizontal: 16,
                                                              vertical: 10,
                                                            ),
                                                        decoration: BoxDecoration(
                                                          color: AppColors.accentDim,
                                                          borderRadius:
                                                              BorderRadius.circular(8),
                                                        ),
                                                        child: Text(
                                                          _notifier.displayHint,
                                                          style: TextStyle(
                                                            fontSize: isMobile ? 15 : 20,
                                                            color: AppColors.accentLight,
                                                            fontWeight: FontWeight.w500,
                                                          ),
                                                        ),
                                                      ),
                                                    )
                                                  : const SizedBox.shrink(),
                                            ),
                                            // ── Feedback label ───────────────────────────
                                            if (_notifier.isWrong)
                                              const Padding(
                                                padding: EdgeInsets.only(top: 12),
                                                child: Text(
                                                  '❌ Wrong — try again!',
                                                  style: TextStyle(
                                                    color: AppColors.error,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ),
                                            if (_notifier.isCorrect)
                                              const Padding(
                                                padding: EdgeInsets.only(top: 12),
                                                child: Text(
                                                  '✅ Correct!',
                                                  style: TextStyle(
                                                    color: AppColors.success,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                            // ── AI Feedback ────────────────────────────
                                            if (_notifier.aiFeedback != null)
                                              Padding(
                                                padding: const EdgeInsets.only(top: 12),
                                                child: Container(
                                                  constraints: BoxConstraints(
                                                    maxHeight: isMobile ? 120 : 200,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: AppColors.surfaceElevated,
                                                    borderRadius: BorderRadius.circular(
                                                      8,
                                                    ),
                                                  ),
                                                  child: SingleChildScrollView(
                                                    padding: const EdgeInsets.all(12),
                                                    child: Text(
                                                      _notifier.aiFeedback!,
                                                      style: const TextStyle(
                                                        fontSize: 14,
                                                        color: AppColors.textPrimary,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    SizedBox(height: isMobile ? 16 : 28),
                                    // ── Input ─────────────────────────────────────────
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Expanded(
                                          child: Focus(
                                            onKeyEvent: (node, event) {
                                              if (event is KeyDownEvent) {
                                                if (event.logicalKey ==
                                                    LogicalKeyboardKey.escape) {
                                                  _skip();
                                                  return KeyEventResult.handled;
                                                }
                                                if (event.logicalKey ==
                                                    LogicalKeyboardKey.enter) {
                                                  final isShiftPressed =
                                                      HardwareKeyboard.instance.isShiftPressed;
                                                  if (!isShiftPressed) {
                                                    if (_notifier.isCorrect ||
                                                        ((_notifier.isAiMode ||
                                                                _notifier
                                                                    .isSentenceTranslationMode) &&
                                                            _notifier.hasCheckedAi)) {
                                                      _next();
                                                    } else {
                                                      _submit();
                                                    }
                                                    return KeyEventResult.handled;
                                                  }
                                                }
                                              }
                                              return KeyEventResult.ignored;
                                            },
                                            child: TextField(
                                              controller: _answerCtrl,
                                              focusNode: _focusNode,
                                              autofocus: !isMobile,
                                              maxLines:
                                                  (_notifier.isAiMode ||
                                                          _notifier.isSentenceTranslationMode)
                                                      ? 4
                                                      : 1,
                                              minLines:
                                                  (_notifier.isAiMode ||
                                                          _notifier.isSentenceTranslationMode)
                                                      ? 2
                                                      : 1,
                                              style: const TextStyle(
                                                fontSize: 16,
                                                color: AppColors.textPrimary,
                                              ),
                                              decoration: InputDecoration(
                                                hintText: _notifier.isSentenceTranslationMode
                                                    ? 'Type your English translation here…'
                                                    : _notifier.isAiMode
                                                    ? 'Type your sentence here…'
                                                    : 'Type the translation here…',
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        // ── Mic button ──────────────────────────────
                                        _VoiceButton(
                                          isListening: _isListening,
                                          isReady: _speechReady,
                                          isInitializing: _isInitializingSpeech,
                                          onTap: _toggleListening,
                                        ),
                                      ],
                                    ),
                                    if (_isListening || _speechError != null) ...[
                                      const SizedBox(height: 8),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          if (_isListening) ...[
                                            Container(
                                              width: 8,
                                              height: 8,
                                              decoration: const BoxDecoration(
                                                color: AppColors.error,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            const Text(
                                              'Listening… speak now',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: AppColors.error,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ] else if (_speechError != null) ...[
                                            const Icon(
                                              Icons.mic_off_rounded,
                                              size: 14,
                                              color: AppColors.error,
                                            ),
                                            const SizedBox(width: 6),
                                            Flexible(
                                              child: Text(
                                                _speechError!,
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: AppColors.error,
                                                ),
                                                textAlign: TextAlign.center,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ],
                                    const SizedBox(height: 16),
                                    // ── Actions ───────────────────────────────────────
                                    Wrap(
                                      alignment: WrapAlignment.center,
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        OutlinedButton.icon(
                                          onPressed: _skip,
                                          style: OutlinedButton.styleFrom(
                                            padding: isMobile
                                                ? const EdgeInsets.symmetric(
                                                    horizontal: 12, vertical: 8)
                                                : null,
                                            textStyle: isMobile
                                                ? const TextStyle(fontSize: 13)
                                                : null,
                                          ),
                                          icon: const Icon(Icons.skip_next, size: 16),
                                          label: const Text('Skip'),
                                        ),
                                        OutlinedButton.icon(
                                          onPressed: _notifier.toggleHint,
                                          style: OutlinedButton.styleFrom(
                                            padding: isMobile
                                                ? const EdgeInsets.symmetric(
                                                    horizontal: 12, vertical: 8)
                                                : null,
                                            textStyle: isMobile
                                                ? const TextStyle(fontSize: 13)
                                                : null,
                                          ),
                                          icon: Icon(
                                            _notifier.showHint
                                                ? Icons.visibility_off_outlined
                                                : Icons.visibility_outlined,
                                            size: 16,
                                          ),
                                          label: Text(
                                            _notifier.showHint
                                                ? 'Hide Hint'
                                                : 'Show Hint',
                                          ),
                                        ),
                                        (_notifier.isCorrect ||
                                                ((_notifier.isAiMode ||
                                                        _notifier
                                                            .isSentenceTranslationMode) &&
                                                    _notifier.hasCheckedAi))
                                            ? ElevatedButton.icon(
                                                onPressed: _next,
                                                style: ElevatedButton.styleFrom(
                                                  padding: isMobile
                                                      ? const EdgeInsets.symmetric(
                                                          horizontal: 12, vertical: 8)
                                                      : null,
                                                  textStyle: isMobile
                                                      ? const TextStyle(fontSize: 13)
                                                      : null,
                                                ),
                                                icon: const Icon(
                                                  Icons.arrow_forward_rounded,
                                                  size: 16,
                                                ),
                                                label: const Text('Next (Enter)'),
                                              )
                                            : ElevatedButton.icon(
                                                onPressed:
                                                    _answerCtrl.text.trim().isEmpty ||
                                                            _notifier.isCheckingAi ||
                                                            (_notifier
                                                                    .isSentenceTranslationMode &&
                                                                _notifier
                                                                    .isGeneratingSentence)
                                                        ? null
                                                        : _submit,
                                                style: ElevatedButton.styleFrom(
                                                  padding: isMobile
                                                      ? const EdgeInsets.symmetric(
                                                          horizontal: 12, vertical: 8)
                                                      : null,
                                                  textStyle: isMobile
                                                      ? const TextStyle(fontSize: 13)
                                                      : null,
                                                ),
                                                icon: _notifier.isCheckingAi
                                                    ? const SizedBox(
                                                        width: 16,
                                                        height: 16,
                                                        child: CircularProgressIndicator(
                                                          strokeWidth: 2,
                                                          color: Colors.white,
                                                        ),
                                                      )
                                                    : const Icon(
                                                        Icons.check_rounded,
                                                        size: 16,
                                                      ),
                                                label: Text(
                                                  _notifier.isCheckingAi
                                                      ? 'Checking...'
                                                      : 'Submit',
                                                ),
                                              ),
                                      ],
                                    ),
                                    if (!isMobile) ...[
                                      const SizedBox(height: 8),
                                      const Text(
                                        'Press Enter to submit · Esc to skip',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Completion Screen
// ─────────────────────────────────────────────────────────────────────────────

class _CompletionScreen extends StatelessWidget {
  final PracticeNotifier notifier;
  final bool wasPerfect;
  const _CompletionScreen({required this.notifier, required this.wasPerfect});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgPrimary,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: wasPerfect
                      ? [const Color(0xFFFFB800), const Color(0xFFFF8C00)]
                      : [AppColors.success, const Color(0xFF16A34A)],
                ),
                borderRadius: BorderRadius.circular(28),
              ),
              child: Icon(
                wasPerfect ? Icons.star_rounded : Icons.emoji_events_rounded,
                color: Colors.white,
                size: 52,
              ),
            ),
            const SizedBox(height: 28),
            Text(
              wasPerfect ? 'Perfect Run! 🏆' : 'Session Complete! 🎉',
              style: const TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              wasPerfect
                  ? 'Flawless! This list has been marked as completed.'
                  : 'You practiced ${notifier.totalItems} vocabulary items.',
              style: const TextStyle(
                fontSize: 16,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 40),
            ElevatedButton.icon(
              onPressed: () => Navigator.pop(context, wasPerfect ? true : null),
              icon: const Icon(Icons.arrow_back_rounded, size: 18),
              label: const Text('Back to List'),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Voice Button
// ─────────────────────────────────────────────────────────────────────────────

class _VoiceButton extends StatelessWidget {
  final bool isListening;
  final bool isReady;
  final bool isInitializing;
  final VoidCallback? onTap;

  const _VoiceButton({
    required this.isListening,
    required this.isReady,
    this.isInitializing = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tooltipMessage = isListening
        ? 'Stop listening'
        : isInitializing
            ? 'Initializing microphone…'
            : isReady
                ? 'Speak your answer'
                : 'Voice input unavailable (click to retry)';

    return Tooltip(
      message: tooltipMessage,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isListening
              ? AppColors.error.withOpacity(0.15)
              : AppColors.surface,
          border: Border.all(
            color: isListening ? AppColors.error : AppColors.border,
            width: 1.5,
          ),
        ),
        child: IconButton(
          onPressed: isInitializing ? null : onTap,
          icon: isInitializing
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.textSecondary,
                  ),
                )
              : Icon(
                  isListening ? Icons.stop_rounded : Icons.mic_rounded,
                  size: 20,
                  color: isListening
                      ? AppColors.error
                      : isReady
                          ? AppColors.textSecondary
                          : AppColors.textSecondary.withOpacity(0.5),
                ),
          tooltip: null,
        ),
      ),
    );
  }
}

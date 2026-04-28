import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../blocs/practice/practice_bloc.dart';
import '../blocs/practice/practice_event.dart';
import '../blocs/practice/practice_state.dart';
import '../models/vocab_item.dart';

class PracticeScreen extends StatefulWidget {
  final List<VocabItem> items;

  const PracticeScreen({super.key, required this.items});

  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    context.read<PracticeBloc>().add(StartPractice(widget.items));
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _submitAnswer() {
    final answer = _controller.text;
    if (answer.isNotEmpty) {
      context.read<PracticeBloc>().add(SubmitAnswer(answer));
      _controller.clear();
      _focusNode.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Practice Session'),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? [const Color(0xFF1A1A2E), const Color(0xFF16213E), const Color(0xFF0F3460)]
                : [const Color(0xFFE0C3FC), const Color(0xFF8EC5FC)],
          ),
        ),
        child: SafeArea(
          child: BlocConsumer<PracticeBloc, PracticeState>(
            listener: (context, state) {
              if (state is PracticeCompleted) {
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (context) => AlertDialog(
                    backgroundColor: theme.cardTheme.color,
                    title: const Text('Session Complete! 🎉'),
                    content: const Text('You have successfully completed this practice session.'),
                    actions: [
                      ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context); // Close dialog
                          Navigator.pop(context); // Go back to list
                        },
                        child: const Text('Done'),
                      ),
                    ],
                  ),
                );
              }
            },
            builder: (context, state) {
              if (state is PracticeInProgress) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Progress Indicator text
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface.withOpacity(0.5),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Items left: ${state.queue.length + 1}',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                      ).animate().fade(),
                      const Spacer(),

                      // Flashcard
                      // We use an AnimatedSwitcher so that when currentItem changes,
                      // the card animates in.
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 400),
                        transitionBuilder: (child, animation) {
                          return SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(1.0, 0.0),
                              end: Offset.zero,
                            ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
                            child: FadeTransition(opacity: animation, child: child),
                          );
                        },
                        child: Container(
                          // Key based on current item ID so AnimatedSwitcher knows it's a new widget
                          key: ValueKey(state.currentItem.id),
                          constraints: const BoxConstraints(minHeight: 250),
                          width: double.infinity,
                          child: Card(
                            elevation: state.showError ? 8 : 4,
                            shadowColor: state.showError ? Colors.red.withOpacity(0.5) : null,
                            child: Container(
                              // Slight red tint if error
                              decoration: BoxDecoration(
                                color: state.showError ? Colors.red.withOpacity(0.05) : null,
                                borderRadius: BorderRadius.circular(24),
                              ),
                              padding: const EdgeInsets.all(32.0),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    state.currentItem.keyText,
                                    style: theme.textTheme.displayMedium?.copyWith(
                                      color: state.showError ? theme.colorScheme.error : theme.colorScheme.primary,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  if (state.showError) ...[
                                    const SizedBox(height: 24),
                                    MouseRegion(
                                      onEnter: (_) => context.read<PracticeBloc>().add(const ToggleHover(true)),
                                      onExit: (_) => context.read<PracticeBloc>().add(const ToggleHover(false)),
                                      child: GestureDetector(
                                        onLongPressStart: (_) => context.read<PracticeBloc>().add(const ToggleHover(true)),
                                        onLongPressEnd: (_) => context.read<PracticeBloc>().add(const ToggleHover(false)),
                                        child: AnimatedContainer(
                                          duration: const Duration(milliseconds: 200),
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: state.isHovering ? theme.colorScheme.error.withOpacity(0.1) : Colors.transparent,
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(
                                            Icons.help_outline,
                                            color: theme.colorScheme.error,
                                            size: 32,
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (state.isHovering) ...[
                                      const SizedBox(height: 12),
                                      Text(
                                        state.currentItem.valueText,
                                        style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.error),
                                      ).animate().fade().scale(),
                                    ],
                                  ],
                                ],
                              ),
                            ),
                          ),
                        )
                        // Shake animation if showError is true
                        .animate(target: state.showError ? 1 : 0)
                        .shakeX(hz: 8, amount: 5, duration: 400.ms),
                      ),
                      const Spacer(),

                      // Input Area
                      TextField(
                        controller: _controller,
                        focusNode: _focusNode,
                        style: theme.textTheme.titleLarge,
                        textAlign: TextAlign.center,
                        decoration: InputDecoration(
                          hintText: 'Type the value...',
                          errorText: state.showError ? 'Incorrect answer. Try again.' : null,
                          errorStyle: const TextStyle(fontSize: 14),
                        ),
                        onSubmitted: (_) => _submitAnswer(),
                        autofocus: true,
                      ).animate().slideY(begin: 0.5, duration: 400.ms).fade(),
                      
                      const SizedBox(height: 24),
                      
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                context.read<PracticeBloc>().add(SkipItem());
                                _controller.clear();
                                _focusNode.requestFocus();
                              },
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 18),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                side: BorderSide(color: theme.colorScheme.primary.withOpacity(0.5), width: 2),
                              ),
                              child: const Text('Skip', style: TextStyle(fontSize: 18)),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton(
                              onPressed: _submitAnswer,
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 18),
                              ),
                              child: const Text('Check', style: TextStyle(fontSize: 18)),
                            ),
                          ),
                        ],
                      ).animate().slideY(begin: 0.5, duration: 400.ms, delay: 100.ms).fade(),
                      
                      const SizedBox(height: 32),
                    ],
                  ),
                );
              }
              return const Center(child: CircularProgressIndicator());
            },
          ),
        ),
      ),
    );
  }
}

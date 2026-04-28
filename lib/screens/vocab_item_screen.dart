import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../blocs/vocab_item/vocab_item_bloc.dart';
import '../blocs/vocab_item/vocab_item_event.dart';
import '../blocs/vocab_item/vocab_item_state.dart';
import '../models/vocab_list.dart';
import 'practice_screen.dart';

class VocabItemScreen extends StatefulWidget {
  final VocabList vocabList;

  const VocabItemScreen({super.key, required this.vocabList});

  @override
  State<VocabItemScreen> createState() => _VocabItemScreenState();
}

class _VocabItemScreenState extends State<VocabItemScreen> {
  @override
  void initState() {
    super.initState();
    context.read<VocabItemBloc>().add(LoadVocabItems(widget.vocabList.id));
  }

  void _showAddItemDialog(BuildContext context) {
    final keyController = TextEditingController();
    final valueController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Theme.of(context).cardTheme.color,
          title: const Text('New Vocabulary'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: keyController,
                decoration: const InputDecoration(hintText: 'Key (e.g. Hello)'),
                autofocus: true,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: valueController,
                decoration: const InputDecoration(hintText: 'Value (e.g. Xin Chào)'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final keyText = keyController.text.trim();
                final valueText = valueController.text.trim();
                if (keyText.isNotEmpty && valueText.isNotEmpty) {
                  context.read<VocabItemBloc>().add(AddVocabItem(widget.vocabList.id, keyText, valueText));
                }
                Navigator.pop(context);
              },
              child: const Text('Create'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(widget.vocabList.name),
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
          child: BlocBuilder<VocabItemBloc, VocabItemState>(
            builder: (context, state) {
              if (state is VocabItemLoading) {
                return const Center(child: CircularProgressIndicator());
              } else if (state is VocabItemError) {
                return Center(child: Text('Error: ${state.message}', style: const TextStyle(color: Colors.red)));
              } else if (state is VocabItemLoaded) {
                if (state.vocabItems.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.translate, size: 80, color: theme.colorScheme.primary.withOpacity(0.5))
                            .animate(onPlay: (controller) => controller.repeat(reverse: true))
                            .scaleXY(end: 1.1, duration: 1000.ms),
                        const SizedBox(height: 16),
                        Text(
                          'No words here.',
                          style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.7)),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Tap + to add some vocabulary',
                          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.5)),
                        ),
                      ],
                    ),
                  ).animate().fade(duration: 500.ms);
                }
                return Stack(
                  children: [
                    ListView.builder(
                      padding: const EdgeInsets.only(top: 16, bottom: 100), // padding for bottom practice FAB
                      itemCount: state.vocabItems.length,
                      itemBuilder: (context, index) {
                        final item = state.vocabItems[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.keyText,
                                        style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.primary),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        item.valueText,
                                        style: theme.textTheme.bodyLarge,
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(Icons.delete_outline, color: theme.colorScheme.error.withOpacity(0.7)),
                                  onPressed: () {
                                    context.read<VocabItemBloc>().add(DeleteVocabItem(item.id, widget.vocabList.id));
                                  },
                                ),
                              ],
                            ),
                          ),
                        ).animate().slideX(begin: -0.1, duration: 300.ms, delay: (30 * index).ms).fade();
                      },
                    ),
                    Positioned(
                      bottom: 24,
                      left: 16,
                      child: FloatingActionButton.extended(
                        heroTag: 'practice_btn',
                        backgroundColor: theme.colorScheme.secondary,
                        foregroundColor: theme.colorScheme.onSecondary,
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => PracticeScreen(items: state.vocabItems),
                            ),
                          );
                        },
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Practice Now'),
                      ).animate().slideY(begin: 1, duration: 400.ms).fade(),
                    ),
                    Positioned(
                      bottom: 24,
                      right: 16,
                      child: FloatingActionButton(
                        heroTag: 'add_btn',
                        onPressed: () => _showAddItemDialog(context),
                        child: const Icon(Icons.add),
                      ).animate().scale(delay: 400.ms),
                    ),
                  ],
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
  }
}

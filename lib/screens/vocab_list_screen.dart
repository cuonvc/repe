import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../blocs/vocab_list/vocab_list_bloc.dart';
import '../blocs/vocab_list/vocab_list_event.dart';
import '../blocs/vocab_list/vocab_list_state.dart';
import '../models/collection.dart';
import 'vocab_item_screen.dart';

class VocabListScreen extends StatefulWidget {
  final Collection collection;

  const VocabListScreen({super.key, required this.collection});

  @override
  State<VocabListScreen> createState() => _VocabListScreenState();
}

class _VocabListScreenState extends State<VocabListScreen> {
  @override
  void initState() {
    super.initState();
    context.read<VocabListBloc>().add(LoadVocabLists(widget.collection.id));
  }

  void _showAddListDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Theme.of(context).cardTheme.color,
          title: const Text('New List'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(hintText: 'List Name'),
            autofocus: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final name = controller.text.trim();
                if (name.isNotEmpty) {
                  context.read<VocabListBloc>().add(AddVocabList(widget.collection.id, name));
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
        title: Text('${widget.collection.name} Lists'),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: isDark
                ? [const Color(0xFF1A1A2E), const Color(0xFF16213E), const Color(0xFF0F3460)]
                : [const Color(0xFFE0C3FC), const Color(0xFF8EC5FC)],
          ),
        ),
        child: SafeArea(
          child: BlocBuilder<VocabListBloc, VocabListState>(
            builder: (context, state) {
              if (state is VocabListLoading) {
                return const Center(child: CircularProgressIndicator());
              } else if (state is VocabListError) {
                return Center(child: Text('Error: ${state.message}', style: const TextStyle(color: Colors.red)));
              } else if (state is VocabListLoaded) {
                if (state.vocabLists.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.list_alt, size: 80, color: theme.colorScheme.primary.withOpacity(0.5))
                            .animate(onPlay: (controller) => controller.repeat(reverse: true))
                            .scaleXY(end: 1.1, duration: 1000.ms),
                        const SizedBox(height: 16),
                        Text(
                          'No lists found.',
                          style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.7)),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Tap + to create your first list',
                          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.5)),
                        ),
                      ],
                    ),
                  ).animate().fade(duration: 500.ms);
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  itemCount: state.vocabLists.length,
                  itemBuilder: (context, index) {
                    final vocabList = state.vocabLists[index];
                    return Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(24),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => VocabItemScreen(vocabList: vocabList),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.secondary.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Icon(Icons.format_list_bulleted, color: theme.colorScheme.secondary, size: 32),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      vocabList.name,
                                      style: theme.textTheme.titleLarge,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Updated: ${vocabList.updatedAt.toLocal().toString().split(' ')[0]}',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: Icon(Icons.delete_outline, color: theme.colorScheme.error.withOpacity(0.7)),
                                onPressed: () {
                                  context.read<VocabListBloc>().add(DeleteVocabList(vocabList.id, widget.collection.id));
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ).animate().slideX(begin: 0.2, duration: 400.ms, delay: (50 * index).ms).fade();
                  },
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddListDialog(context),
        icon: const Icon(Icons.add),
        label: const Text('New List'),
      ).animate().scale(delay: 500.ms),
    );
  }
}

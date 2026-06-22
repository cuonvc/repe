import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';
import '../../domain/entities/vocab_collection.dart';
import '../../domain/entities/vocab_item.dart';
import '../../domain/entities/vocab_list.dart';
import '../app_theme.dart';
import '../notifiers/vocab_app_notifier.dart';
import 'practice_page.dart';
import '../notifiers/practice_notifier.dart';
import 'package:repe/core/groq/groq_rest_service.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Main Shell
// ─────────────────────────────────────────────────────────────────────────────

class VocabAppPage extends StatelessWidget {
  const VocabAppPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: VocabAppScope.of(context),
      builder: (context, _) {
        final notifier = VocabAppScope.of(context);
        final isMobile = MediaQuery.sizeOf(context).width < 600;

        final contentPanel = notifier.selectedCollection == null
            ? const _WelcomePanel()
            : notifier.view == AppView.items &&
                  notifier.selectedList != null
            ? _ItemsPanel(notifier: notifier)
            : _ListsPanel(notifier: notifier);

        if (isMobile) {
          return Scaffold(
            backgroundColor: AppColors.bgPrimary,
            appBar: AppBar(
              backgroundColor: AppColors.bgSecondary,
              elevation: 0,
              titleSpacing: 0,
              title: const Row(
                children: [
                  Icon(
                    Icons.auto_stories,
                    color: AppColors.accentLight,
                    size: 16,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Repe',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            drawer: Drawer(
              backgroundColor: AppColors.bgSecondary,
              child: SafeArea(child: _Sidebar(notifier: notifier)),
            ),
            body: contentPanel,
          );
        }

        return Scaffold(
          backgroundColor: AppColors.bgPrimary,
          appBar: const PreferredSize(
            preferredSize: Size.fromHeight(32),
            child: WindowCaption(
              brightness: Brightness.dark,
              backgroundColor: Colors.transparent,
              title: Row(
                children: [
                  Icon(
                    Icons.auto_stories,
                    color: AppColors.accentLight,
                    size: 16,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Repe',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          body: Row(
            children: [
              _Sidebar(notifier: notifier),
              const VerticalDivider(width: 1),
              Expanded(child: contentPanel),
            ],
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sidebar
// ─────────────────────────────────────────────────────────────────────────────

class _Sidebar extends StatelessWidget {
  final VocabAppNotifier notifier;
  const _Sidebar({required this.notifier});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 260,
      color: AppColors.bgSecondary,
      child: Column(
        children: [
          // ── Logo ─────────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.accent, AppColors.accentLight],
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.auto_stories,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'REPE',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: 2,
                  ),
                ),
              ],
            ),
          ),
          // ── Section label ─────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'COLLECTIONS',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                    letterSpacing: 1.2,
                  ),
                ),
                _IconBtn(
                  icon: Icons.add,
                  tooltip: 'New Collection',
                  onTap: () => _showCollectionDialog(context, notifier),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // ── Collections list ──────────────────────────────────────────────
          Expanded(
            child: notifier.isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.accent),
                  )
                : notifier.collections.isEmpty
                ? const _SidebarEmpty()
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: notifier.collections.length,
                    itemBuilder: (_, i) => _CollectionTile(
                      collection: notifier.collections[i],
                      isSelected:
                          notifier.selectedCollection?.id ==
                          notifier.collections[i].id,
                      notifier: notifier,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SidebarEmpty extends StatelessWidget {
  const _SidebarEmpty();
  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(20),
      child: Text(
        'No collections yet.\nTap + to create one.',
        textAlign: TextAlign.center,
        style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
      ),
    ),
  );
}

class _CollectionTile extends StatefulWidget {
  final VocabCollection collection;
  final bool isSelected;
  final VocabAppNotifier notifier;

  const _CollectionTile({
    required this.collection,
    required this.isSelected,
    required this.notifier,
  });

  @override
  State<_CollectionTile> createState() => _CollectionTileState();
}

class _CollectionTileState extends State<_CollectionTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 600;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: () {
          widget.notifier.selectCollection(widget.collection);
          final scaffold = Scaffold.maybeOf(context);
          if (scaffold != null && scaffold.isDrawerOpen) {
            scaffold.closeDrawer();
          }
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: widget.isSelected
                ? AppColors.accentDim
                : _hovered
                ? AppColors.surface
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: widget.isSelected
                ? Border.all(color: AppColors.accent.withOpacity(0.4))
                : null,
          ),
          child: Row(
            children: [
              Icon(
                Icons.folder_outlined,
                size: 16,
                color: widget.isSelected
                    ? AppColors.accentLight
                    : AppColors.textSecondary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.collection.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: widget.isSelected
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: widget.isSelected
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                  ),
                ),
              ),
              if (_hovered || widget.isSelected || isMobile) ...[
                _IconBtn(
                  icon: Icons.edit_outlined,
                  size: 14,
                  onTap: () => _showCollectionDialog(
                    context,
                    widget.notifier,
                    existing: widget.collection,
                  ),
                ),
                _IconBtn(
                  icon: Icons.delete_outline,
                  size: 14,
                  color: AppColors.error,
                  onTap: () => _confirmDelete(
                    context,
                    widget.notifier,
                    'collection "${widget.collection.name}"',
                    () =>
                        widget.notifier.deleteCollection(widget.collection.id),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Welcome panel
// ─────────────────────────────────────────────────────────────────────────────

class _WelcomePanel extends StatelessWidget {
  const _WelcomePanel();
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.accent, AppColors.accentLight],
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Icon(Icons.auto_stories, color: Colors.white, size: 40),
        ),
        const SizedBox(height: 24),
        const Text(
          'Welcome to Repe',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Select a collection from the sidebar\nor create a new one to get started.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, color: AppColors.textSecondary),
        ),
      ],
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Lists Panel
// ─────────────────────────────────────────────────────────────────────────────

class _ListsPanel extends StatelessWidget {
  final VocabAppNotifier notifier;
  const _ListsPanel({required this.notifier});

  @override
  Widget build(BuildContext context) {
    final collection = notifier.selectedCollection!;
    final isMobile = MediaQuery.sizeOf(context).width < 600;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Header ──────────────────────────────────────────
        _PanelHeader(
          title: collection.name,
          subtitle: '${notifier.currentLists.length} lists',
          action: Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (notifier.currentLists.isNotEmpty)
                _MultiPracticeSplitButton(notifier: notifier),
              ElevatedButton.icon(
                onPressed: () => _showListDialog(context, notifier),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('New List'),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        // ── Grid ──────────────────────────────────────────
        Expanded(
          child: notifier.currentLists.isEmpty
              ? const _EmptyState(
                  icon: Icons.list_alt_outlined,
                  message:
                      'No vocabulary lists yet.\nTap "New List" to create one.',
                )
              : GridView.builder(
                  padding: EdgeInsets.all(isMobile ? 12 : 24),
                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: isMobile ? 400 : 280,
                    mainAxisExtent: 140,
                    crossAxisSpacing: isMobile ? 10 : 16,
                    mainAxisSpacing: isMobile ? 10 : 16,
                  ),
                  itemCount: notifier.currentLists.length,
                  itemBuilder: (_, i) => _ListCard(
                    list: notifier.currentLists[i],
                    notifier: notifier,
                  ),
                ),
        ),
      ],
    );
  }
}

class _ListCard extends StatefulWidget {
  final VocabList list;
  final VocabAppNotifier notifier;
  const _ListCard({required this.list, required this.notifier});
  @override
  State<_ListCard> createState() => _ListCardState();
}

class _ListCardState extends State<_ListCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: () => widget.notifier.selectList(widget.list),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _hovered
                  ? AppColors.accent.withOpacity(0.5)
                  : AppColors.border,
            ),
            boxShadow: _hovered
                ? [
                    BoxShadow(
                      color: AppColors.accent.withOpacity(0.15),
                      blurRadius: 12,
                    ),
                  ]
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Checkbox(
                    value: widget.notifier.selectedForMultiPractice.contains(widget.list.id),
                    onChanged: (val) {
                      widget.notifier.toggleMultiPracticeSelection(widget.list.id);
                    },
                    activeColor: AppColors.accent,
                    checkColor: Colors.white,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.list.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (widget.list.isCompleted)
                    const Tooltip(
                      message: 'Completed',
                      child: Padding(
                        padding: EdgeInsets.only(right: 4),
                        child: Icon(
                          Icons.verified_rounded,
                          size: 14,
                          color: AppColors.success,
                        ),
                      ),
                    ),
                  _IconBtn(
                    icon: Icons.edit_outlined,
                    size: 14,
                    onTap: () => _showListDialog(
                      context,
                      widget.notifier,
                      existing: widget.list,
                    ),
                  ),
                  if (!(Platform.isAndroid || Platform.isIOS))
                    _IconBtn(
                      icon: Icons.download_outlined,
                      size: 14,
                      tooltip: 'Export list',
                      onTap: () => _showListExportDialog(
                        context,
                        widget.notifier,
                        widget.list,
                      ),
                    ),
                  if (widget.list.isCompleted)
                    _IconBtn(
                      icon: Icons.undo_rounded,
                      size: 14,
                      tooltip: 'Mark as not completed',
                      color: AppColors.textSecondary,
                      onTap: () =>
                          widget.notifier.resetListCompleted(widget.list),
                    ),
                  _IconBtn(
                    icon: Icons.delete_outline,
                    size: 14,
                    color: AppColors.error,
                    onTap: () => _confirmDelete(
                      context,
                      widget.notifier,
                      'list "${widget.list.name}"',
                      () => widget.notifier.deleteList(widget.list.id),
                    ),
                  ),
                ],
              ),
              if (widget.list.description != null) ...[
                const SizedBox(height: 4),
                Text(
                  widget.list.description!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              const Spacer(),
              Row(
                children: [
                  const Icon(
                    Icons.list_alt_rounded,
                    size: 14,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${widget.list.itemCount} items',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accentDim,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Open',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.accentLight,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Items Panel
// ─────────────────────────────────────────────────────────────────────────────

class _ItemsPanel extends StatelessWidget {
  final VocabAppNotifier notifier;
  const _ItemsPanel({required this.notifier});

  @override
  Widget build(BuildContext context) {
    final list = notifier.selectedList!;
    final items = notifier.currentItems;
    final isMobile = MediaQuery.sizeOf(context).width < 600;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Header ──────────────────────────────────────────────────────────
        _PanelHeader(
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new,
              size: 16,
              color: AppColors.textSecondary,
            ),
            onPressed: notifier.backToLists,
            tooltip: 'Back to lists',
          ),
          title: list.name,
          subtitle: '${items.length} items',
          action: isMobile
              ? _ItemsPanelMobileActions(
                  notifier: notifier,
                  list: list,
                  items: items,
                )
              : _ItemsPanelDesktopActions(
                  notifier: notifier,
                  list: list,
                  items: items,
                ),
        ),
        const Divider(height: 1),
        // ── Table header ────────────────────────────────────────────────────
        if (items.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
            color: AppColors.surfaceElevated,
            child: const Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Text(
                    'KEY',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    'VALUE',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                SizedBox(width: 80),
              ],
            ),
          ),
        // ── Items list ───────────────────────────────────────────────────────
        Expanded(
          child: items.isEmpty
              ? const _EmptyState(
                  icon: Icons.translate_outlined,
                  message:
                      'No items yet.\nTap "Add Item" to create a key-value pair.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) =>
                      _ItemRow(item: items[i], notifier: notifier),
                ),
        ),
      ],
    );
  }
}

// ── Mobile: compact overflow menu for Add/Import/Export + Practice button ──

class _ItemsPanelMobileActions extends StatelessWidget {
  final VocabAppNotifier notifier;
  final VocabList list;
  final List<VocabItem> items;
  const _ItemsPanelMobileActions({
    required this.notifier,
    required this.list,
    required this.items,
  });

  Future<void> _practice(BuildContext context, PracticeMode mode) async {
    if (mode == PracticeMode.ai) {
      final groqService = GroqRestService();
      final hasKey = await groqService.hasApiKey();
      if (!hasKey) {
        if (!context.mounted) return;
        final key = await _showApiKeyDialog(context);
        if (key == null || key.isEmpty) return;
        await groqService.saveApiKey(key);
      }
    }
    if (!context.mounted) return;
    final wasPerfect = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PracticePage(
          listName: list.name,
          items: List.of(items),
          initialPracticeMode: mode,
        ),
      ),
    );
    if (wasPerfect == true && context.mounted) {
      notifier.autoMarkCompleted(list.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // ── Quick add button ────────────────────────────────────────────────
        IconButton(
          icon: const Icon(Icons.add, color: AppColors.textPrimary),
          tooltip: 'Add Item',
          onPressed: () => _showItemDialog(context, notifier),
        ),
        // ── Overflow menu for Import / Export ───────────────────────────────
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert, color: AppColors.textSecondary),
          tooltip: 'More options',
          onSelected: (action) async {
            if (action == 'import') {
              _showImportDialog(context, notifier);
            } else if (action == 'export') {
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (_) =>
                    _ExportDialog(listName: list.name, items: items),
              );
            } else if (action == 'delete_key') {
              await GroqRestService().deleteApiKey();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('API Key deleted')),
              );
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(
              value: 'import',
              child: Row(
                children: [
                  Icon(Icons.upload_file_outlined, size: 16),
                  SizedBox(width: 8),
                  Text('Import List'),
                ],
              ),
            ),
            if (!(Platform.isAndroid || Platform.isIOS))
              PopupMenuItem(
                value: 'export',
                enabled: items.isNotEmpty,
                child: const Row(
                  children: [
                    Icon(Icons.download_outlined, size: 16),
                    SizedBox(width: 8),
                    Text('Export List'),
                  ],
                ),
              ),
            const PopupMenuItem(
              value: 'delete_key',
              child: Row(
                children: [
                  Icon(Icons.key_off_outlined,
                      size: 16, color: AppColors.error),
                  SizedBox(width: 8),
                  Text(
                    'Delete API Key',
                    style: TextStyle(color: AppColors.error),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(width: 4),
        // ── Practice split button ───────────────────────────────────────────
        Container(
          height: 36,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: items.isEmpty ? AppColors.surfaceElevated : AppColors.accent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: items.isEmpty
                ? null
                : [
                    BoxShadow(
                      color: AppColors.accent.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: items.isEmpty
                      ? null
                      : () => _practice(context, PracticeMode.normal),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14),
                    child: Center(
                      child: Row(
                        children: [
                          Icon(Icons.play_arrow_rounded,
                              color: Colors.white, size: 18),
                          SizedBox(width: 4),
                          Text(
                            'Practice',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              VerticalDivider(
                width: 1,
                thickness: 1,
                color: Colors.white.withOpacity(0.2),
                indent: 8,
                endIndent: 8,
              ),
              Theme(
                data: Theme.of(context)
                    .copyWith(hoverColor: Colors.white.withOpacity(0.1)),
                child: PopupMenuButton<String>(
                  enabled: items.isNotEmpty,
                  onSelected: (action) async {
                    PracticeMode mode = PracticeMode.normal;
                    if (action == 'swapped') mode = PracticeMode.swapped;
                    if (action == 'ai') mode = PracticeMode.ai;
                    await _practice(context, mode);
                  },
                  offset: const Offset(0, 45),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'normal', child: Text('Key ➔ Value')),
                    PopupMenuItem(
                        value: 'swapped', child: Text('Value ➔ Key')),
                    PopupMenuItem(
                        value: 'ai', child: Text('Practice with AI')),
                  ],
                  child: Container(
                    width: 30,
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Desktop: full button row (unchanged behavior) ──────────────────────────

class _ItemsPanelDesktopActions extends StatelessWidget {
  final VocabAppNotifier notifier;
  final VocabList list;
  final List<VocabItem> items;
  const _ItemsPanelDesktopActions({
    required this.notifier,
    required this.list,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        OutlinedButton.icon(
          onPressed: () => _showItemDialog(context, notifier),
          icon: const Icon(Icons.add, size: 16),
          label: const Text('Add Item'),
        ),
        const SizedBox(width: 8),
        OutlinedButton.icon(
          onPressed: () => _showImportDialog(context, notifier),
          icon: const Icon(Icons.upload_file_outlined, size: 16),
          label: const Text('Import List'),
        ),
        if (!(Platform.isAndroid || Platform.isIOS)) ...[
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: items.isEmpty
                ? null
                : () => showDialog(
                    context: context,
                    barrierDismissible: false,
                    builder: (_) =>
                        _ExportDialog(listName: list.name, items: items),
                  ),
            icon: const Icon(Icons.download_outlined, size: 16),
            label: const Text('Export List'),
          ),
        ],
        const SizedBox(width: 12),
        Container(
          height: 32,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.accent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(
                color: AppColors.accent.withOpacity(0.3),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: items.isEmpty
                      ? null
                      : () async {
                          final wasPerfect = await Navigator.push<bool>(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PracticePage(
                                listName: list.name,
                                items: List.of(items),
                                initialPracticeMode: PracticeMode.normal,
                              ),
                            ),
                          );
                          if (wasPerfect == true && context.mounted) {
                            notifier.autoMarkCompleted(list.id);
                          }
                        },
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Center(
                      child: Row(
                        children: [
                          Icon(
                            Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Practice',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              VerticalDivider(
                width: 1,
                thickness: 1,
                color: Colors.white.withOpacity(0.2),
                indent: 10,
                endIndent: 10,
              ),
              Theme(
                data: Theme.of(
                  context,
                ).copyWith(hoverColor: Colors.white.withOpacity(0.1)),
                child: PopupMenuButton<String>(
                  onSelected: (action) async {
                    if (action == 'delete_key') {
                      await GroqRestService().deleteApiKey();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('API Key deleted')),
                      );
                      return;
                    }

                    PracticeMode mode = PracticeMode.normal;
                    if (action == 'swapped') mode = PracticeMode.swapped;
                    if (action == 'ai') mode = PracticeMode.ai;

                    if (mode == PracticeMode.ai) {
                      final groqService = GroqRestService();
                      final hasKey = await groqService.hasApiKey();
                      if (!hasKey) {
                        if (!context.mounted) return;
                        final key = await _showApiKeyDialog(context);
                        if (key == null || key.isEmpty) return;
                        await groqService.saveApiKey(key);
                      }
                    }
                    if (!context.mounted) return;
                    final wasPerfect = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PracticePage(
                          listName: list.name,
                          items: List.of(items),
                          initialPracticeMode: mode,
                        ),
                      ),
                    );
                    if (wasPerfect == true && context.mounted) {
                      notifier.autoMarkCompleted(list.id);
                    }
                  },
                  offset: const Offset(0, 45),
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'normal',
                      child: Text('Key ➔ Value'),
                    ),
                    const PopupMenuItem(
                      value: 'swapped',
                      child: Text('Value ➔ Key'),
                    ),
                    const PopupMenuItem(
                      value: 'ai',
                      child: Text('Practice with AI'),
                    ),
                    const PopupMenuItem(
                      value: 'delete_key',
                      child: Text(
                        'Delete API Key',
                        style: TextStyle(color: AppColors.error),
                      ),
                    ),
                  ],
                  child: Container(
                    width: 32,
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ItemRow extends StatefulWidget {
  final VocabItem item;
  final VocabAppNotifier notifier;
  const _ItemRow({required this.item, required this.notifier});
  @override
  State<_ItemRow> createState() => _ItemRowState();
}

class _ItemRowState extends State<_ItemRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        color: _hovered ? AppColors.surface : Colors.transparent,
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: Text(
                widget.item.key,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            Expanded(
              flex: 3,
              child: Text(
                widget.item.value,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            SizedBox(
              width: 80,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _IconBtn(
                    icon: Icons.edit_outlined,
                    size: 15,
                    onTap: () => _showItemDialog(
                      context,
                      widget.notifier,
                      existing: widget.item,
                    ),
                  ),
                  _IconBtn(
                    icon: Icons.delete_outline,
                    size: 15,
                    color: AppColors.error,
                    onTap: () => _confirmDelete(
                      context,
                      widget.notifier,
                      '"${widget.item.key}"',
                      () => widget.notifier.deleteItem(widget.item.id),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared Widgets
// ─────────────────────────────────────────────────────────────────────────────

class _PanelHeader extends StatelessWidget {
  final Widget? leading;
  final String title;
  final String? subtitle;
  final Widget? action;
  const _PanelHeader({
    this.leading,
    required this.title,
    this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 600;
    if (isMobile) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (leading != null) ...[leading!, const SizedBox(width: 8)],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            if (action != null) ...[
              const SizedBox(height: 12),
              action!,
            ],
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 8)],
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
          const Spacer(),
          if (action != null) action!,
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;
  const _EmptyState({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 48, color: AppColors.textSecondary),
        const SizedBox(height: 16),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 14,
            color: AppColors.textSecondary,
            height: 1.6,
          ),
        ),
      ],
    ),
  );
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final Color color;
  final String? tooltip;
  const _IconBtn({
    required this.icon,
    required this.onTap,
    this.size = 16,
    this.color = AppColors.textSecondary,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip ?? '',
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Icon(icon, size: size, color: color),
      ),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Dialogs
// ─────────────────────────────────────────────────────────────────────────────

void _showCollectionDialog(
  BuildContext context,
  VocabAppNotifier notifier, {
  VocabCollection? existing,
}) {
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final descCtrl = TextEditingController(text: existing?.description ?? '');
  showDialog(
    context: context,
    builder: (_) => _FormDialog(
      title: existing == null ? 'New Collection' : 'Edit Collection',
      fields: [
        _FormField(
          controller: nameCtrl,
          label: 'Name',
          hint: 'e.g. Business English',
        ),
        _FormField(
          controller: descCtrl,
          label: 'Description (optional)',
          hint: '',
        ),
      ],
      onSave: () {
        if (nameCtrl.text.trim().isEmpty) return;
        if (existing == null) {
          notifier.addCollection(nameCtrl.text, description: descCtrl.text);
        } else {
          notifier.editCollection(existing, nameCtrl.text, descCtrl.text);
        }
        Navigator.pop(context);
      },
    ),
  );
}

void _showListDialog(
  BuildContext context,
  VocabAppNotifier notifier, {
  VocabList? existing,
}) {
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final descCtrl = TextEditingController(text: existing?.description ?? '');
  showDialog(
    context: context,
    builder: (_) => _FormDialog(
      title: existing == null ? 'New Vocabulary List' : 'Edit List',
      fields: [
        _FormField(
          controller: nameCtrl,
          label: 'Name',
          hint: 'e.g. Meeting Phrases',
        ),
        _FormField(
          controller: descCtrl,
          label: 'Description (optional)',
          hint: '',
        ),
      ],
      onSave: () {
        if (nameCtrl.text.trim().isEmpty) return;
        if (existing == null) {
          notifier.addList(nameCtrl.text, description: descCtrl.text);
        } else {
          notifier.editList(existing, nameCtrl.text, descCtrl.text);
        }
        Navigator.pop(context);
      },
    ),
  );
}

void _showItemDialog(
  BuildContext context,
  VocabAppNotifier notifier, {
  VocabItem? existing,
}) {
  final keyCtrl = TextEditingController(text: existing?.key ?? '');
  final valCtrl = TextEditingController(text: existing?.value ?? '');
  showDialog(
    context: context,
    builder: (_) => _FormDialog(
      title: existing == null ? 'Add Vocabulary Item' : 'Edit Item',
      fields: [
        _FormField(controller: keyCtrl, label: 'Key', hint: 'e.g. Hello'),
        _FormField(controller: valCtrl, label: 'Value', hint: 'e.g. Xin Chào'),
      ],
      onSave: () {
        if (keyCtrl.text.trim().isEmpty || valCtrl.text.trim().isEmpty) return;
        if (existing == null) {
          notifier.addItem(keyCtrl.text, valCtrl.text);
        } else {
          notifier.editItem(existing, keyCtrl.text, valCtrl.text);
        }
        Navigator.pop(context);
      },
    ),
  );
}

void _confirmDelete(
  BuildContext context,
  VocabAppNotifier notifier,
  String label,
  VoidCallback onConfirm,
) {
  showDialog(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('Confirm Delete'),
      content: Text('Delete $label? This cannot be undone.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            'Cancel',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
          onPressed: () {
            onConfirm();
            Navigator.pop(context);
          },
          child: const Text('Delete'),
        ),
      ],
    ),
  );
}

class _FormDialog extends StatelessWidget {
  final String title;
  final List<_FormField> fields;
  final VoidCallback onSave;
  const _FormDialog({
    required this.title,
    required this.fields,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                ...fields.map(
                  (f) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          f.label,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: f.controller,
                          autofocus: fields.first == f,
                          style: const TextStyle(color: AppColors.textPrimary),
                          decoration: InputDecoration(hintText: f.hint),
                          onSubmitted: (_) => onSave(),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(onPressed: onSave, child: const Text('Save')),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FormField {
  final TextEditingController controller;
  final String label;
  final String hint;
  const _FormField({
    required this.controller,
    required this.label,
    required this.hint,
  });
}

void _showImportDialog(BuildContext context, VocabAppNotifier notifier) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ImportDialog(notifier: notifier),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Import Dialog
// ─────────────────────────────────────────────────────────────────────────────

class _ImportDialog extends StatefulWidget {
  final VocabAppNotifier notifier;
  const _ImportDialog({required this.notifier});

  @override
  State<_ImportDialog> createState() => _ImportDialogState();
}

class _ImportDialogState extends State<_ImportDialog> {
  final _textCtrl = TextEditingController();
  final _itemSepCtrl = TextEditingController(text: r'\n');
  final _kvSepCtrl = TextEditingController(text: ' - ');
  bool _isSaving = false;
  int _activeTab = 0;

  /// Resolve the item-separator string into the actual separator.
  /// Supports the literal token \n for newline.
  String get _resolvedItemSep => _itemSepCtrl.text.replaceAll(r'\n', '\n');

  /// Parse the pasted text into key-value pairs using current rules.
  List<(String, String)> get _preview {
    final raw = _textCtrl.text;
    if (raw.trim().isEmpty) return [];
    final lines = raw.split(_resolvedItemSep);
    final pairs = <(String, String)>[];
    final kvSep = _kvSepCtrl.text;
    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      final idx = kvSep.isEmpty ? -1 : trimmed.indexOf(kvSep);
      if (idx == -1) {
        pairs.add((trimmed, ''));
      } else {
        final key = trimmed.substring(0, idx).trim();
        final value = trimmed.substring(idx + kvSep.length).trim();
        if (key.isNotEmpty) pairs.add((key, value));
      }
    }
    return pairs;
  }

  Future<void> _save() async {
    final pairs = _preview;
    final valid = pairs
        .where((p) => p.$1.isNotEmpty && p.$2.isNotEmpty)
        .toList();
    if (valid.isEmpty) return;
    setState(() => _isSaving = true);
    for (final p in valid) {
      await widget.notifier.addItem(p.$1, p.$2);
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _openFile() async {
    final result = await FilePicker.pickFiles(
      dialogTitle: 'Open vocabulary file',
      type: FileType.custom,
      allowedExtensions: ['txt'],
      lockParentWindow: true,
    );
    final path = result?.files.single.path;
    if (path == null) return;
    final content = await File(path).readAsString();
    _textCtrl.text = content;
    setState(() {});
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    _itemSepCtrl.dispose();
    _kvSepCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pairs = _preview;
    final validCount = pairs
        .where((p) => p.$1.isNotEmpty && p.$2.isNotEmpty)
        .length;
    final invalidCount = pairs.where((p) => p.$2.isEmpty).length;
    final isMobile = MediaQuery.sizeOf(context).width < 600;

    final dialogContent = Padding(
      padding: EdgeInsets.all(isMobile ? 16 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Title ──────────────────────────────────────────────────────
          Row(
            children: [
              const Icon(
                Icons.upload_file_outlined,
                color: AppColors.accentLight,
                size: 20,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Import Vocabulary List',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.close,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
                onPressed: () => Navigator.pop(context),
                tooltip: 'Cancel',
              ),
            ],
          ),
          const SizedBox(height: 20),
          // ── Split rules ────────────────────────────────────────────────
          if (isMobile) ...[
            _RuleField(
              label: 'Item separator',
              hint: r'\n  or  ,  or  ;',
              controller: _itemSepCtrl,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            _RuleField(
              label: 'Key-Value separator',
              hint: r' -  or  :  or  =',
              controller: _kvSepCtrl,
              onChanged: (_) => setState(() {}),
            ),
          ] else
            Row(
              children: [
                Expanded(
                  child: _RuleField(
                    label: 'Item separator',
                    hint: r'\n  or  ,  or  ;',
                    controller: _itemSepCtrl,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _RuleField(
                    label: 'Key-Value separator',
                    hint: r' -  or  :  or  =',
                    controller: _kvSepCtrl,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 16),
          // ── Tabs for Mobile / Side-by-side for Desktop ─────────────────
          if (isMobile) ...[
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _activeTab = 0),
                      child: Container(
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: _activeTab == 0
                              ? AppColors.accentLight.withOpacity(0.15)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Paste Text',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: _activeTab == 0
                                ? AppColors.accentLight
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _activeTab = 1),
                      child: Container(
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: _activeTab == 1
                              ? AppColors.accentLight.withOpacity(0.15)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Preview (${pairs.length})',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: _activeTab == 1
                                ? AppColors.accentLight
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          isMobile
              ? SizedBox(
                  height: 220,
                  child: _activeTab == 0
                      ? _buildPasteArea()
                      : _buildPreviewArea(pairs, validCount, invalidCount),
                )
              : Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _buildPasteArea()),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildPreviewArea(
                          pairs,
                          validCount,
                          invalidCount,
                        ),
                      ),
                    ],
                  ),
                ),
          const SizedBox(height: 20),
          // ── Footer actions ─────────────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: _isSaving ? null : () => Navigator.pop(context),
                child: const Text(
                  'Cancel',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: (_isSaving || validCount == 0) ? null : _save,
                icon: _isSaving
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_outlined, size: 16),
                label: Text(
                  _isSaving
                      ? 'Saving…'
                      : 'Import $validCount item${validCount == 1 ? '' : 's'}',
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 860, maxHeight: 680),
        child: isMobile
            ? SingleChildScrollView(child: dialogContent)
            : dialogContent,
      ),
    );
  }

  Widget _buildPasteArea() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Paste text',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: _openFile,
              icon: const Icon(
                Icons.folder_open_outlined,
                size: 14,
              ),
              label: const Text(
                'Open file',
                style: TextStyle(fontSize: 12),
              ),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.accentLight,
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                visualDensity: VisualDensity.compact,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Expanded(
          child: TextField(
            controller: _textCtrl,
            maxLines: null,
            expands: true,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textPrimary,
            ),
            decoration: const InputDecoration(
              hintText:
                  'Hello - Xin Chào\nGoodbye - Tạm biệt\nThank you - Cảm ơn',
              alignLabelWithHint: true,
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
      ],
    );
  }

  Widget _buildPreviewArea(
    List<(String, String)> pairs,
    int validCount,
    int invalidCount,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Preview',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            const Spacer(),
            if (pairs.isNotEmpty)
              Flexible(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  alignment: WrapAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(
                          alpha: 0.15,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '$validCount valid',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.success,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (invalidCount > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(
                            alpha: 0.15,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$invalidCount missing value',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: pairs.isEmpty
                ? const Center(
                    child: Text(
                      'Parsed items will appear here.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(8),
                    itemCount: pairs.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final (key, value) = pairs[i];
                      final isInvalid = value.isEmpty;
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isInvalid
                                  ? Icons.warning_amber_rounded
                                  : Icons.check_circle_outline,
                              size: 14,
                              color: isInvalid
                                  ? AppColors.error
                                  : AppColors.success,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                key,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: isInvalid
                                      ? AppColors.error
                                      : AppColors.textPrimary,
                                ),
                              ),
                            ),
                            if (!isInvalid) ...[
                              const Icon(
                                Icons.arrow_forward,
                                size: 12,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  value,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ] else
                              const Text(
                                'no value',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.error,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

class _RuleField extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  const _RuleField({
    required this.label,
    required this.hint,
    required this.controller,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textPrimary,
            fontFamily: 'monospace',
          ),
          decoration: InputDecoration(
            hintText: hint,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
          ),
          onChanged: onChanged,
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Show export dialog from list card (loads items first)
// ─────────────────────────────────────────────────────────────────────────────

void _showListExportDialog(
  BuildContext context,
  VocabAppNotifier notifier,
  VocabList list,
) async {
  final items = await notifier.fetchItemsByList(list.id);
  if (!context.mounted) return;
  if (items.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('This list has no items to export.'),
        duration: Duration(seconds: 2),
      ),
    );
    return;
  }
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ExportDialog(listName: list.name, items: items),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Export Dialog
// ─────────────────────────────────────────────────────────────────────────────

class _ExportDialog extends StatefulWidget {
  final String listName;
  final List<VocabItem> items;
  const _ExportDialog({required this.listName, required this.items});

  @override
  State<_ExportDialog> createState() => _ExportDialogState();
}

class _ExportDialogState extends State<_ExportDialog> {
  final _itemSepCtrl = TextEditingController(text: r'\n');
  final _kvSepCtrl = TextEditingController(text: ' - ');
  bool _isExporting = false;

  String get _resolvedItemSep => _itemSepCtrl.text.replaceAll(r'\n', '\n');

  String get _exportString {
    final kvSep = _kvSepCtrl.text;
    final itemSep = _resolvedItemSep;
    return widget.items.map((i) => '${i.key}$kvSep${i.value}').join(itemSep);
  }

  Future<void> _export() async {
    final content = _exportString;
    if (content.isEmpty) return;

    setState(() => _isExporting = true);
    try {
      final String? outputFile = await FilePicker.saveFile(
        dialogTitle: 'Export Vocabulary List',
        fileName: '${widget.listName}.txt',
        type: FileType.custom,
        allowedExtensions: ['txt'],
        lockParentWindow: true,
      );
      if (outputFile != null) {
        await File(outputFile).writeAsString(content);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Exported to $outputFile'),
              backgroundColor: AppColors.success,
              duration: const Duration(seconds: 5),
            ),
          );
          Navigator.pop(context);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Export failed: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  void dispose() {
    _itemSepCtrl.dispose();
    _kvSepCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final preview = _exportString;
    final isMobile = MediaQuery.sizeOf(context).width < 600;

    final dialogContent = Padding(
      padding: EdgeInsets.all(isMobile ? 16 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Title ──────────────────────────────────────────────────────
          Row(
            children: [
              const Icon(
                Icons.download_outlined,
                color: AppColors.accentLight,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Export "${widget.listName}"',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '${widget.items.length} items',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(
                  Icons.close,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
                onPressed: () => Navigator.pop(context),
                tooltip: 'Cancel',
              ),
            ],
          ),
          const SizedBox(height: 20),
          // ── Format rules ───────────────────────────────────────────────
          if (isMobile) ...[
            _RuleField(
              label: 'Item separator',
              hint: r'\n  or  ,  or  ;',
              controller: _itemSepCtrl,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            _RuleField(
              label: 'Key-Value separator',
              hint: r' -  or  :  or  =',
              controller: _kvSepCtrl,
              onChanged: (_) => setState(() {}),
            ),
          ] else
            Row(
              children: [
                Expanded(
                  child: _RuleField(
                    label: 'Item separator',
                    hint: r'\n  or  ,  or  ;',
                    controller: _itemSepCtrl,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _RuleField(
                    label: 'Key-Value separator',
                    hint: r' -  or  :  or  =',
                    controller: _kvSepCtrl,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 16),
          // ── Preview ────────────────────────────────────────────────────
          const Text(
            'Preview',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          isMobile
              ? SizedBox(
                  height: 180,
                  child: _buildPreviewContent(preview),
                )
              : Expanded(
                  child: _buildPreviewContent(preview),
                ),
          const SizedBox(height: 20),
          // ── Footer ─────────────────────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: _isExporting ? null : () => Navigator.pop(context),
                child: const Text(
                  'Cancel',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: _isExporting ? null : _export,
                icon: _isExporting
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.download_rounded, size: 16),
                label: Text(_isExporting ? 'Exporting…' : 'Export to .txt'),
              ),
            ],
          ),
        ],
      ),
    );

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 520),
        child: isMobile
            ? SingleChildScrollView(child: dialogContent)
            : dialogContent,
      ),
    );
  }

  Widget _buildPreviewContent(String preview) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: SingleChildScrollView(
        child: Text(
          preview,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textPrimary,
            fontFamily: 'monospace',
            height: 1.6,
          ),
        ),
      ),
    );
  }
}

Future<String?> _showApiKeyDialog(BuildContext context) {
  final ctrl = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.surfaceElevated,
      title: const Text(
        'Groq API Key',
        style: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: TextField(
        controller: ctrl,
        style: const TextStyle(color: AppColors.textPrimary),
        decoration: const InputDecoration(
          hintText: 'Enter your Groq API Key',
          hintStyle: TextStyle(color: AppColors.textSecondary),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            'Cancel',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, ctrl.text.trim()),
          child: const Text('Save'),
        ),
      ],
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Multi-Practice Split Button
// ─────────────────────────────────────────────────────────────────────────────

class _MultiPracticeSplitButton extends StatefulWidget {
  final VocabAppNotifier notifier;
  const _MultiPracticeSplitButton({required this.notifier});

  @override
  State<_MultiPracticeSplitButton> createState() => _MultiPracticeSplitButtonState();
}

class _MultiPracticeSplitButtonState extends State<_MultiPracticeSplitButton> {
  bool _isLoading = false;

  Future<void> _startPractice(PracticeMode mode) async {
    final selectedIds = widget.notifier.selectedForMultiPractice;
    if (selectedIds.isEmpty) return;

    setState(() => _isLoading = true);

    try {
      if (mode == PracticeMode.ai || mode == PracticeMode.sentenceTranslation) {
        final groqService = GroqRestService();
        final hasKey = await groqService.hasApiKey();
        if (!hasKey) {
          if (!mounted) return;
          final key = await _showApiKeyDialog(context);
          if (key == null || key.isEmpty) {
            setState(() => _isLoading = false);
            return;
          }
          await groqService.saveApiKey(key);
        }
      }

      final allItems = <VocabItem>[];
      for (final listId in selectedIds) {
        final items = await widget.notifier.fetchItemsByList(listId);
        allItems.addAll(items);
      }

      if (!mounted) return;

      if (allItems.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No items found in selected lists.')),
        );
        return;
      }

      final wasPerfect = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => PracticePage(
            listName: 'Multiple Lists (${selectedIds.length})',
            items: allItems,
            initialPracticeMode: mode,
          ),
        ),
      );

      if (wasPerfect == true && mounted) {
        for (final listId in selectedIds) {
          widget.notifier.autoMarkCompleted(listId);
        }
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEnabled = widget.notifier.selectedForMultiPractice.isNotEmpty && !_isLoading;
    final opacity = isEnabled ? 1.0 : 0.5;

    return Opacity(
      opacity: opacity,
      child: Container(
        height: 32,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: isEnabled ? AppColors.accent : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(10),
          boxShadow: isEnabled
              ? [
                  BoxShadow(
                    color: AppColors.accent.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: isEnabled ? () => _startPractice(PracticeMode.normal) : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Center(
                    child: Row(
                      children: [
                        if (_isLoading)
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        else
                          const Icon(
                            Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        const SizedBox(width: 6),
                        const Text(
                          'Practice Multiple',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            VerticalDivider(
              width: 1,
              thickness: 1,
              color: Colors.white.withOpacity(0.2),
              indent: 10,
              endIndent: 10,
            ),
            Theme(
              data: Theme.of(context).copyWith(hoverColor: Colors.white.withOpacity(0.1)),
              child: PopupMenuButton<String>(
                enabled: isEnabled,
                onSelected: (action) async {
                  if (action == 'delete_key') {
                    await GroqRestService().deleteApiKey();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('API Key deleted')),
                    );
                    return;
                  }

                  PracticeMode mode = PracticeMode.normal;
                  if (action == 'swapped') mode = PracticeMode.swapped;
                  if (action == 'ai') mode = PracticeMode.ai;
                  if (action == 'sentence_translation') {
                    mode = PracticeMode.sentenceTranslation;
                  }

                  _startPractice(mode);
                },
                offset: const Offset(0, 45),
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'normal', child: Text('Key ➔ Value')),
                  const PopupMenuItem(value: 'swapped', child: Text('Value ➔ Key')),
                  const PopupMenuItem(value: 'ai', child: Text('Practice with AI')),
                  const PopupMenuItem(
                    value: 'sentence_translation',
                    child: Row(
                      children: [
                        Icon(
                          Icons.translate_rounded,
                          size: 15,
                          color: AppColors.accentLight,
                        ),
                        SizedBox(width: 8),
                        Text('Sentence Translation'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete_key',
                    child: Text('Delete API Key', style: TextStyle(color: AppColors.error)),
                  ),
                ],
                child: Container(
                  width: 32,
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

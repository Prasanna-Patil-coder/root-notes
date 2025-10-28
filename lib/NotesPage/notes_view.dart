import 'dart:io';

import 'package:flutter/material.dart';
import 'package:open_file/open_file.dart';
import 'package:root_notes/NotesPage/file_navigator.dart';
import 'package:root_notes/NotesPage/item_operation.dart';
import 'package:root_notes/Utils/performance_utils.dart';
import 'package:root_notes/Widgets/animated_widgets.dart';
import 'package:root_notes/Widgets/empty_state_widget.dart';
import 'package:root_notes/Widgets/skeleton_loader.dart';
import 'package:root_notes/Widgets/tag_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../DataBase/db_helper.dart';
import '../DataBase/item.dart';
import '../DataBase/tag.dart';
import '../Utils/app_logger.dart';
import '../Utils/haptic_feedback.dart';
import '../Utils/page_transitions.dart';
import '../Utils/pdf_thumbnail_cache.dart';
import '../Widgets/fancy_bottom_sheet.dart';
import '../custom_dialogs.dart';

class NotesView extends StatefulWidget {
  final String title;
  final int id;
  final List<BreadcrumbItem> breadcrumbTrail;

  const NotesView({
    required this.title,
    required this.id,
    this.breadcrumbTrail = const [],
    super.key,
  });

  @override
  State<NotesView> createState() => _NotesViewState();
}

class _NotesViewState extends State<NotesView> {
  List<Item> savedPdfPaths = [];
  List<Item> filteredPdfPaths = [];
  DatabaseHelper databaseHelper = DatabaseHelper();
  final TextEditingController _searchController = TextEditingController();
  final Debouncer _searchDebouncer = Debouncer(milliseconds: 400);
  bool _isSearching = false;
  bool _isSelectionMode = false;
  bool _isLoading = true;
  Set<int> _selectedItems = {};
  int? _filterTagId; // Currently selected tag for filtering
  String _notesSortOrder = 'position'; // NEW: Sort preference
  Map<int, List<Tag>> _itemTags = {}; // NEW: Tags for each item
  bool _isGridView = false; // NEW: Grid view toggle

  @override
  void initState() {
    super.initState();
    _loadSortPreference(); // NEW: Load sort preference
    _loadViewPreference(); // NEW: Load view preference
    _loadSavedPdfPaths();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _searchDebouncer.dispose();
    super.dispose();
  }

  void _toggleSelectionMode() {
    AppHaptics.light(); // Haptic when exiting selection mode
    setState(() {
      _isSelectionMode = !_isSelectionMode;
      if (!_isSelectionMode) {
        _selectedItems.clear();
      }
    });
  }

  void _toggleItemSelection(int index) {
    AppHaptics.selection(); // Haptic on checkbox toggle
    setState(() {
      if (_selectedItems.contains(index)) {
        _selectedItems.remove(index);
      } else {
        _selectedItems.add(index);
      }
    });
  }

  Widget _buildGridView() {
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 0.7,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: filteredPdfPaths.length,
      itemBuilder: (context, index) {
        final item = filteredPdfPaths[index];
        final tags = _itemTags[item.id] ?? [];

        final cardWidget = Card(
          elevation: 2,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: Center(
                  child: item.isFolder
                      ? Hero(
                          tag: 'folder_${item.id}',
                          child: const Icon(
                            Icons.folder,
                            size: 60,
                            color: Colors.amber,
                          ),
                        )
                      : item.itemPath != null
                      ? Hero(
                          tag: 'pdf_${item.id}',
                          child: PdfThumbnailWidget(
                            pdfPath: item.itemPath!,
                            width: 80,
                            height: 100,
                          ),
                        )
                      : const Icon(
                          Icons.picture_as_pdf,
                          size: 60,
                          color: Colors.grey,
                        ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  children: [
                    Text(
                      item.itemName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12),
                    ),
                    if (tags.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      ItemTagsWidget(
                        itemId: item.id!,
                        tags: tags,
                        compact: true,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );

        return AnimatedListItem(
          index: index,
          child: _wrapWithDragAndDrop(
            InkWell(onTap: () => _handleItemTap(item), child: cardWidget),
            item,
          ),
        );
      },
    );
  }

  /// Build the full breadcrumb trail including the current folder
  List<BreadcrumbItem> _buildCurrentBreadcrumbTrail() {
    List<BreadcrumbItem> trail = [const BreadcrumbItem('Home', null)];
    trail.addAll(widget.breadcrumbTrail);
    trail.add(BreadcrumbItem(widget.title, widget.id));
    return trail;
  }

  Future<void> _deleteSelectedItems() async {
    if (_selectedItems.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Files'),
        content: Text(
          'Are you sure you want to delete ${_selectedItems.length} file(s)?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              AppHaptics.heavy(); // Haptic on delete confirmation
              Navigator.pop(context, true);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final count = _selectedItems.length;
      // Delete selected items
      for (int index in _selectedItems) {
        final item = filteredPdfPaths[index];
        await databaseHelper.deleteFileItem(item.itemName);
      }

      // Exit selection mode and reload
      setState(() {
        _isSelectionMode = false;
        _selectedItems.clear();
      });

      _loadSavedPdfPaths();

      if (mounted) {
        AppHaptics.success(); // Haptic on successful deletion
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Deleted $count file(s)'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  void _onSearchChanged() {
    final query = _searchController.text;
    if (query.isEmpty) {
      setState(() {
        filteredPdfPaths = savedPdfPaths;
      });
    } else {
      // Debounce search to avoid excessive DB calls
      _searchDebouncer.run(() {
        _performSearch(query);
      });
    }
  }

  Future<void> _performSearch(String query) async {
    final results = await databaseHelper.searchFilesInCollection(
      query,
      widget.id,
    );
    setState(() {
      filteredPdfPaths = ItemOperation().relist(results);
    });
  }

  void _toggleSearch() {
    setState(() {
      _isSearching = !_isSearching;
      if (!_isSearching) {
        _searchController.clear();
        filteredPdfPaths = savedPdfPaths;
      }
    });
  }

  Future<void> _showTagFilter() async {
    final tags = await databaseHelper.getAllTags();

    if (!mounted) return;

    if (tags.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No tags available. Create tags from Settings.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final selectedTag = await showDialog<int?>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter by Tag'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: tags.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                // Show All option
                return ListTile(
                  leading: const Icon(Icons.clear_all),
                  title: const Text('Show All'),
                  selected: _filterTagId == null,
                  onTap: () => Navigator.pop(context, -1),
                );
              }

              final tag = tags[index - 1];
              return ListTile(
                leading: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: tag.color,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.label, color: Colors.white, size: 18),
                ),
                title: Text(tag.name),
                selected: _filterTagId == tag.id,
                onTap: () => Navigator.pop(context, tag.id),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );

    if (selectedTag == -1) {
      // Clear filter
      setState(() {
        _filterTagId = null;
        filteredPdfPaths = savedPdfPaths;
      });
    } else if (selectedTag != null) {
      // Apply filter
      setState(() => _isLoading = true);

      final items = await databaseHelper.getItemsByTag(selectedTag);
      // Filter to only show items in current folder
      final folderItems = items
          .where((item) => item.parentId == widget.id)
          .toList();

      setState(() {
        _filterTagId = selectedTag;
        filteredPdfPaths = folderItems;
        _isLoading = false;
      });
    }
  }

  Future<void> _loadSortPreference() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _notesSortOrder = prefs.getString('notes_sort_order') ?? 'position';
    });
  }

  Future<void> _loadViewPreference() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isGridView = prefs.getBool('notes_grid_view') ?? false;
    });
  }

  Future<void> _toggleViewMode() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notes_grid_view', !_isGridView);
    setState(() {
      _isGridView = !_isGridView;
    });
  }

  Future<void> _toggleSortOrder() async {
    final newOrder = _notesSortOrder == 'alphabetical'
        ? 'position'
        : 'alphabetical';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('notes_sort_order', newOrder);
    setState(() {
      _notesSortOrder = newOrder;
    });
    _loadSavedPdfPaths();
  }

  void _loadSavedPdfPaths() async {
    setState(() {
      _isLoading = true;
    });

    // Use new method that handles both files and nested folders
    List<Item> items = await databaseHelper.getItemsInFolder(widget.id);

    // Fetch tags for all items
    final newTags = <int, List<Tag>>{};
    for (final item in items) {
      if (item.id != null) {
        newTags[item.id!] = await databaseHelper.getTagsForItem(item.id!);
      }
    }

    // Apply sorting based on preference
    if (_notesSortOrder == 'alphabetical') {
      items.sort(
        (a, b) => a.itemName.toLowerCase().compareTo(b.itemName.toLowerCase()),
      );
    } else {
      items = ItemOperation().relist(items);
    }

    setState(() {
      _itemTags = newTags;
      savedPdfPaths = items;
      filteredPdfPaths = savedPdfPaths;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: _isSelectionMode
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: _toggleSelectionMode,
              )
            : null,
        title: _isSelectionMode
            ? Text('${_selectedItems.length} selected')
            : _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search files...',
                  border: InputBorder.none,
                  hintStyle: TextStyle(color: Colors.white70),
                ),
                style: const TextStyle(color: Colors.white, fontSize: 16),
              )
            : Text(widget.title),
        actions: _isSelectionMode
            ? [
                IconButton(
                  icon: const Icon(Icons.select_all),
                  onPressed: () {
                    setState(() {
                      if (_selectedItems.length == filteredPdfPaths.length) {
                        _selectedItems.clear();
                      } else {
                        _selectedItems = Set.from(
                          List.generate(filteredPdfPaths.length, (i) => i),
                        );
                      }
                    });
                  },
                  tooltip: 'Select All',
                ),
                IconButton(
                  icon: const Icon(Icons.delete),
                  onPressed: _selectedItems.isEmpty
                      ? null
                      : _deleteSelectedItems,
                  tooltip: 'Delete Selected',
                ),
              ]
            : [
                IconButton(
                  icon: Icon(_isSearching ? Icons.close : Icons.search),
                  onPressed: _toggleSearch,
                ),
                IconButton(
                  icon: Icon(_isGridView ? Icons.view_list : Icons.grid_view),
                  onPressed: _toggleViewMode,
                  tooltip: _isGridView ? 'List View' : 'Grid View',
                ),
                IconButton(
                  icon: Icon(
                    _notesSortOrder == 'alphabetical'
                        ? Icons.sort_by_alpha
                        : Icons.swap_vert,
                  ),
                  onPressed: _toggleSortOrder,
                  tooltip: _notesSortOrder == 'alphabetical'
                      ? 'Sort by Position'
                      : 'Sort Alphabetically',
                ),
                IconButton(
                  icon: const Icon(Icons.filter_list),
                  onPressed: _showTagFilter,
                  tooltip: 'Filter by Tag',
                ),
                IconButton(
                  icon: const Icon(Icons.checklist),
                  onPressed: _toggleSelectionMode,
                  tooltip: 'Select Items',
                ),
              ],
        bottom: (_isSearching || _isSelectionMode)
            ? null
            : _filterTagId != null
            ? PreferredSize(
                preferredSize: const Size.fromHeight(70.0),
                child: Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: 8.0,
                      ),
                      color: Theme.of(context).colorScheme.secondaryContainer,
                      child: Row(
                        children: [
                          Icon(
                            Icons.filter_list,
                            size: 20,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSecondaryContainer,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Filtered by tag',
                            style: TextStyle(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSecondaryContainer,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: () {
                              setState(() {
                                _filterTagId = null;
                                filteredPdfPaths = savedPdfPaths;
                              });
                            },
                            icon: const Icon(Icons.close, size: 18),
                            label: const Text('Clear'),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.only(
                        left: 8.0,
                        bottom: 4.0,
                        top: 4.0,
                      ),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,

                        child: Row(
                          children: FileNavigator().buildDraggableBreadcrumbs(
                            context,
                            _buildCurrentBreadcrumbTrail(),
                            onDrop: _handleBreadcrumbDrop,
                            currentFolderId: widget.id,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              )
            : PreferredSize(
                preferredSize: const Size.fromHeight(30.0),
                child: Container(
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.only(left: 8.0, bottom: 4.0),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: FileNavigator().buildDraggableBreadcrumbs(
                        context,
                        _buildCurrentBreadcrumbTrail(),
                        onDrop: _handleBreadcrumbDrop,
                        currentFolderId: widget.id,
                      ),
                    ),
                  ),
                ),
              ),
      ),
      body: _isLoading
          ? SkeletonLoader(
              itemCount: 6,
              isListView: !_isGridView,
              showThumbnails: true,
            )
          : filteredPdfPaths.isEmpty
          ? _buildEmptyState()
          : _isSearching
          ? ListView.builder(
              itemCount: filteredPdfPaths.length,
              itemBuilder: (context, index) {
                final item = filteredPdfPaths[index];
                final tags = _itemTags[item.id] ?? [];
                return AnimatedListItem(
                  index: index,
                  child: ListTile(
                    leading: _isSelectionMode
                        ? Checkbox(
                            value: _selectedItems.contains(index),
                            onChanged: (bool? value) {
                              _toggleItemSelection(index);
                            },
                          )
                        : item.isFolder
                        ? Hero(
                            tag: 'folder_${item.id}',
                            child: const Icon(
                              Icons.folder,
                              size: 40,
                              color: Colors.amber,
                            ),
                          )
                        : item.itemPath != null
                        ? Hero(
                            tag: 'pdf_${item.id}',
                            child: PdfThumbnailWidget(
                              pdfPath: item.itemPath!,
                              width: 50,
                              height: 70,
                            ),
                          )
                        : const Icon(Icons.picture_as_pdf),
                    title: Text(item.itemName),
                    subtitle: tags.isNotEmpty
                        ? Padding(
                            padding: const EdgeInsets.only(top: 4.0),
                            child: ItemTagsWidget(
                              itemId: item.id!,
                              tags: tags,
                              compact: true,
                            ),
                          )
                        : null,
                    trailing: _isSelectionMode
                        ? null
                        : _buildPopupMenu(item.itemName),
                    onTap: () {
                      if (_isSelectionMode) {
                        _toggleItemSelection(index);
                      } else {
                        _handleItemTap(item);
                      }
                    },
                  ),
                );
              },
            )
          : _isSelectionMode
          ? ListView.builder(
              itemCount: filteredPdfPaths.length,
              itemBuilder: (context, index) {
                final item = filteredPdfPaths[index];
                return AnimatedListItem(
                  index: index,
                  child: ListTile(
                    leading: Checkbox(
                      value: _selectedItems.contains(index),
                      onChanged: (bool? value) {
                        _toggleItemSelection(index);
                      },
                    ),
                    title: Row(
                      children: [
                        if (item.itemPath != null)
                          Padding(
                            padding: const EdgeInsets.only(right: 12.0),
                            child: Hero(
                              tag: 'pdf_${item.id}',
                              child: PdfThumbnailWidget(
                                pdfPath: item.itemPath!,
                                width: 40,
                                height: 56,
                              ),
                            ),
                          ),
                        Expanded(child: Text(item.itemName)),
                      ],
                    ),
                    onTap: () => _toggleItemSelection(index),
                  ),
                );
              },
            )
          : _isGridView
          ? _buildGridView()
          : _notesSortOrder == 'alphabetical'
          ? ListView.builder(
              itemCount: filteredPdfPaths.length,
              itemBuilder: (context, index) {
                final item = filteredPdfPaths[index];
                final tags = _itemTags[item.id] ?? [];
                return AnimatedListItem(
                  index: index,
                  child: _wrapWithDragAndDrop(
                    ListTile(
                      leading: item.isFolder
                          ? Hero(
                              tag: 'folder_${item.id}',
                              child: const Icon(
                                Icons.folder,
                                size: 40,
                                color: Colors.amber,
                              ),
                            )
                          : item.itemPath != null
                          ? Hero(
                              tag: 'pdf_${item.id}',
                              child: PdfThumbnailWidget(
                                pdfPath: item.itemPath!,
                                width: 50,
                                height: 70,
                              ),
                            )
                          : const Icon(Icons.picture_as_pdf),
                      title: Text(item.itemName),
                      subtitle: tags.isNotEmpty
                          ? Padding(
                              padding: const EdgeInsets.only(top: 4.0),
                              child: ItemTagsWidget(
                                itemId: item.id!,
                                tags: tags,
                                compact: true,
                              ),
                            )
                          : null,
                      trailing: _buildPopupMenu(item.itemName),
                      onTap: () {
                        _handleItemTap(item);
                      },
                    ),
                    item,
                  ),
                );
              },
            )
          : ReorderableListView(
              children: [
                for (int index = 0; index < filteredPdfPaths.length; index += 1)
                  AnimatedListItem(
                    key: Key('anim_${filteredPdfPaths[index].id}'),
                    index: index,
                    child: _wrapWithDragAndDrop(
                      ListTile(
                        key: Key('${filteredPdfPaths[index].id}'),
                        leading: filteredPdfPaths[index].isFolder
                            ? Hero(
                                tag: 'folder_${filteredPdfPaths[index].id}',
                                child: const Icon(
                                  Icons.folder,
                                  size: 40,
                                  color: Colors.amber,
                                ),
                              )
                            : filteredPdfPaths[index].itemPath != null
                            ? Hero(
                                tag: 'pdf_${filteredPdfPaths[index].id}',
                                child: PdfThumbnailWidget(
                                  pdfPath: filteredPdfPaths[index].itemPath!,
                                  width: 50,
                                  height: 70,
                                ),
                              )
                            : const Icon(Icons.picture_as_pdf),
                        title: Text(filteredPdfPaths[index].itemName),
                        subtitle:
                            (_itemTags[filteredPdfPaths[index].id] ?? [])
                                .isNotEmpty
                            ? Padding(
                                padding: const EdgeInsets.only(top: 4.0),
                                child: ItemTagsWidget(
                                  itemId: filteredPdfPaths[index].id!,
                                  tags:
                                      _itemTags[filteredPdfPaths[index].id] ??
                                      [],
                                  compact: true,
                                ),
                              )
                            : null,
                        trailing: _buildPopupMenu(
                          filteredPdfPaths[index].itemName,
                        ),
                        onTap: () {
                          _handleItemTap(filteredPdfPaths[index]);
                        },
                      ),
                      filteredPdfPaths[index],
                    ),
                  ),
              ],
              onReorder: (int oldIndex, int newIndex) async {
                setState(() {
                  if (oldIndex < newIndex) {
                    newIndex -= 1;
                  }
                  final Item item = filteredPdfPaths.removeAt(oldIndex);
                  filteredPdfPaths.insert(newIndex, item);
                  // Update savedPdfPaths as well
                  savedPdfPaths = List.from(filteredPdfPaths);
                });
                for (var item in filteredPdfPaths) {
                  Item updatedItem = item.update(
                    itemPosition: filteredPdfPaths.indexOf(item),
                  );
                  await databaseHelper.updateItem(updatedItem);
                }
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          AppHaptics.medium(); // Haptic on FAB tap
          _showAddDialog(context);
        },
        tooltip: 'Add Note',
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showAddDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return FancyBottomSheet(
          child: AddNoteDialog(
            onSave: _saveTitle,
            onCreateFolder: _createSubfolder, // Enable subfolder creation
          ),
        );
      },
    );
  }

  void _createSubfolder(String folderName) async {
    if (folderName.isNotEmpty) {
      Item newFolder = Item(
        itemName: folderName,
        itemType: ItemType.mainFolder, // Keep for compatibility
        itemPath: null,
        pos: savedPdfPaths.length,
        type: 'folder',
        parentId: widget.id, // Set parent to current folder
      );

      await databaseHelper.insertItem(newFolder);
      _loadSavedPdfPaths();
    }
  }

  Widget _buildEmptyState() {
    if (_isSearching) {
      // Search no results state
      return EmptyStateWidget(
        icon: Icons.folder_off,
        title: 'No Files Found',
        message: 'No files match your search in this folder',
        actionLabel: 'Clear Search',
        onAction: () {
          _toggleSearch();
        },
        iconGradient: EmptyStateGradients.search,
      );
    } else if (_filterTagId != null) {
      // Filter no results state
      return EmptyStateWidget(
        icon: Icons.label_off,
        title: 'No Tagged Files',
        message: 'No files with this tag in the current folder',
        actionLabel: 'Clear Filter',
        onAction: () {
          setState(() {
            _filterTagId = null;
            filteredPdfPaths = savedPdfPaths;
          });
        },
        iconGradient: EmptyStateGradients.tag,
      );
    } else {
      // Empty folder state
      return EmptyStateWidget(
        icon: Icons.note_add,
        title: 'This Folder is Empty',
        message:
            'Add PDF files or create nested folders to organize your documents',
        actionLabel: 'Add File',
        onAction: () {
          _showAddDialog(context);
        },
        iconGradient: EmptyStateGradients.file,
      );
    }
  }

  void _handleItemTap(Item item) {
    if (item.isFolder && item.id != null) {
      // Build the breadcrumb trail for the next level
      List<BreadcrumbItem> newTrail = [
        ...widget.breadcrumbTrail,
        BreadcrumbItem(widget.title, widget.id),
      ];

      // Navigate into subfolder with the full breadcrumb trail
      Navigator.push(
        context,
        SlideTransitionPage(
          page: NotesView(
            title: item.itemName,
            id: item.id!,
            breadcrumbTrail: newTrail,
          ),
        ),
      ).then((_) => _loadSavedPdfPaths()); // Reload when coming back
    } else if (item.itemPath != null) {
      // Open file
      _openPdf(item.itemPath!);
    }
  }

  /// Wrap a widget with drag-and-drop functionality
  /// Makes items draggable and folders drop targets
  Widget _wrapWithDragAndDrop(Widget child, Item item) {
    // Don't enable drag during selection mode
    if (_isSelectionMode) {
      return child;
    }

    Widget draggableChild = LongPressDraggable<Item>(
      data: item,
      feedback: Material(
        elevation: 6.0,
        child: Opacity(
          opacity: 0.85,
          child: Transform.scale(
            scale: 0.9,
            child: Container(
              width: 200,
              padding: const EdgeInsets.all(8.0),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(8.0),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    item.isFolder ? Icons.folder : Icons.picture_as_pdf,
                    color: item.isFolder ? Colors.amber : Colors.grey,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item.itemName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.3, child: child),
      onDragStarted: () {
        AppHaptics.light();
      },
      child: child,
    );

    // If this item is a folder, make it a drop target
    if (item.isFolder && item.id != null) {
      return DragTarget<Item>(
        onWillAcceptWithDetails: (details) {
          final draggedItem = details.data;
          if (draggedItem.id == null) return false;
          if (draggedItem.id == item.id) return false; // Can't drop on itself

          // For folders, check if target is a descendant
          if (draggedItem.isFolder) {
            // This will be checked async in onAcceptWithDetails
            return true;
          }

          return true;
        },
        onAcceptWithDetails: (details) async {
          final draggedItem = details.data;
          // Validate the move
          if (draggedItem.id == null || item.id == null) return;

          // If dragging a folder, prevent moving into descendant
          if (draggedItem.isFolder) {
            final isDesc = await databaseHelper.isDescendant(
              ancestorId: draggedItem.id!,
              descendantId: item.id!,
            );
            if (isDesc) {
              AppHaptics.error();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Cannot move a folder into its own subfolder',
                    ),
                    backgroundColor: Colors.orange,
                    duration: Duration(seconds: 2),
                  ),
                );
              }
              return;
            }
          }

          // Perform the move
          try {
            await databaseHelper.moveItem(
              itemId: draggedItem.id!,
              newParentId: item.id,
            );

            AppHaptics.success();
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Moved "${draggedItem.itemName}" to "${item.itemName}"',
                  ),
                  backgroundColor: Colors.green,
                  duration: const Duration(seconds: 2),
                ),
              );
            }

            // Reload the list
            _loadSavedPdfPaths();
          } catch (e) {
            AppHaptics.error();
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Failed to move item: $e'),
                  backgroundColor: Colors.red,
                  duration: const Duration(seconds: 2),
                ),
              );
            }
          }
        },
        builder: (context, candidateData, rejectedData) {
          final bool isHovering = candidateData.isNotEmpty;

          return Container(
            decoration: isHovering
                ? BoxDecoration(
                    border: Border.all(
                      color: Theme.of(context).primaryColor,
                      width: 2.0,
                    ),
                    borderRadius: BorderRadius.circular(8.0),
                  )
                : null,
            child: draggableChild,
          );
        },
      );
    }

    // Not a folder, just return draggable
    return draggableChild;
  }

  /// Handle dropping an item on a breadcrumb to move it to that folder
  Future<void> _handleBreadcrumbDrop(
    Item draggedItem,
    int? targetFolderId,
  ) async {
    if (draggedItem.id == null) return;

    // If dragging a folder, prevent moving into its own descendant
    if (draggedItem.isFolder && targetFolderId != null) {
      final isDesc = await databaseHelper.isDescendant(
        ancestorId: draggedItem.id!,
        descendantId: targetFolderId,
      );
      if (isDesc) {
        AppHaptics.error();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Cannot move a folder into its own subfolder'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 2),
            ),
          );
        }
        return;
      }
    }

    // Perform the move
    try {
      await databaseHelper.moveItem(
        itemId: draggedItem.id!,
        newParentId: targetFolderId,
      );

      AppHaptics.success();
      if (mounted) {
        final targetName = targetFolderId == null ? 'Home' : 'selected folder';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Moved "${draggedItem.itemName}" to $targetName'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }

      // Reload the list
      _loadSavedPdfPaths();
    } catch (e) {
      AppHaptics.error();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to move item: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  void _saveTitle(String newTitle, String path) async {
    if (newTitle.isNotEmpty) {
      Item newItem = Item(
        itemName: newTitle,
        itemType: ItemType.buildFileType(
          widget.id,
        ), // Keep for backward compatibility
        itemPath: path,
        pos: savedPdfPaths.length,
        type: 'file', // New schema
        parentId: widget.id, // Parent folder ID
      );

      await databaseHelper.insertItem(newItem);
      _loadSavedPdfPaths();
    }
  }

  void _openPdf(String pdfPath) async {
    AppLogger.userAction('Open file', params: {'path': pdfPath});

    try {
      // Check if file exists before trying to open
      final file = File(pdfPath);
      if (!await file.exists()) {
        AppLogger.error('File not found', error: pdfPath);
        if (!mounted) return;

        _showErrorDialog(
          'File Not Found',
          'The file "$pdfPath" does not exist. It may have been moved or deleted.',
          showDeleteOption: true,
        );
        return;
      }

      AppLogger.debug('Opening file: $pdfPath');
      final result = await OpenFile.open(pdfPath);

      // Check result status
      if (result.type != ResultType.done) {
        AppLogger.warning('Failed to open file', tag: 'FileOpen');

        String errorMessage = 'Could not open the file.';
        switch (result.type) {
          case ResultType.noAppToOpen:
            errorMessage =
                'No app found to open this file type. Please install a PDF viewer.';
            break;
          case ResultType.permissionDenied:
            errorMessage =
                'Permission denied. Please grant storage permission.';
            break;
          case ResultType.fileNotFound:
            errorMessage = 'File not found. It may have been moved or deleted.';
            break;
          default:
            errorMessage = result.message;
        }

        if (!mounted) return;
        _showErrorDialog('Cannot Open File', errorMessage);
      } else {
        AppLogger.fileOperation('Open', pdfPath, success: true);
      }
    } catch (e, stackTrace) {
      AppLogger.error('Error opening file', error: e, stackTrace: stackTrace);

      if (!mounted) return;
      _showErrorDialog(
        'Error',
        'An unexpected error occurred while opening the file.\n\nError: ${e.toString()}',
      );
    }
  }

  void _showErrorDialog(
    String title,
    String message, {
    bool showDeleteOption = false,
  }) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          if (showDeleteOption)
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                // Could add delete orphaned entry logic here
              },
              child: const Text('Remove Entry'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Widget _buildPopupMenu(String title) {
    return PopupMenuButton<String>(
      onSelected: (String choice) {
        if (choice == 'edit') {
          showEditDialog(title);
        } else if (choice == 'delete') {
          deleteTitle(title);
        } else if (choice == 'tags') {
          _showTagsDialog(title);
        }
      },
      itemBuilder: (BuildContext context) {
        return ['Edit', 'Tags', 'Delete'].map((String choice) {
          return PopupMenuItem<String>(
            value: choice.toLowerCase(),
            child: Row(
              children: [
                Icon(
                  choice == 'Edit'
                      ? Icons.edit
                      : choice == 'Tags'
                      ? Icons.label
                      : Icons.delete,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(choice),
              ],
            ),
          );
        }).toList();
      },
    );
  }

  void showEditDialog(String oldTitle) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return FancyBottomSheet(
          child: EditDialog(oldTitle: oldTitle, onEdit: editTitle),
        );
      },
    );
  }

  void _showTagsDialog(String title) async {
    // Find the item by title
    final item = filteredPdfPaths.firstWhere(
      (item) => item.itemName == title,
      orElse: () => filteredPdfPaths.first,
    );

    if (item.id == null) return;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) =>
          TagSelectorDialog(itemId: item.id!, itemName: item.itemName),
    );

    if (result == true) {
      // Reload to show updated tags
      _loadSavedPdfPaths();
    }
  }

  void editTitle(String oldTitle, String newTitle) async {
    int index = savedPdfPaths.indexWhere((item) => item.itemName == oldTitle);
    if (index != -1 && newTitle.isNotEmpty) {
      Item updatedItem = savedPdfPaths[index].update(itemName: newTitle);
      await databaseHelper.updateItem(updatedItem);
      _loadSavedPdfPaths();
    }
  }

  void deleteTitle(String title) async {
    await databaseHelper.deleteFileItem(title);
    _loadSavedPdfPaths();
  }
}

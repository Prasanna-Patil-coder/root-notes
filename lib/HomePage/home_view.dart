import 'dart:io';

import 'package:flutter/material.dart';
import 'package:open_file/open_file.dart';
import 'package:root_notes/MenuPage/file_operations_page.dart';
import 'package:root_notes/NotesPage/item_operation.dart';
import 'package:root_notes/Settings/settings_page.dart';
import 'package:root_notes/Utils/app_logger.dart';
import 'package:root_notes/Utils/haptic_feedback.dart';
import 'package:root_notes/Utils/page_transitions.dart';
import 'package:root_notes/Utils/pdf_thumbnail_cache.dart';
import 'package:root_notes/Utils/performance_utils.dart';
import 'package:root_notes/WhatsNew/whats_new_dialog.dart';
import 'package:root_notes/Widgets/animated_widgets.dart';
import 'package:root_notes/Widgets/empty_state_widget.dart';
import 'package:root_notes/Widgets/skeleton_loader.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../DataBase/db_helper.dart';
import '../DataBase/item.dart';
import '../NotesPage/notes_view.dart';
import '../Widgets/fancy_bottom_sheet.dart';
import '../custom_dialogs.dart';

class HomePageView extends StatefulWidget {
  final Function(ThemeMode) onThemeChanged;
  final ThemeMode currentThemeMode;

  const HomePageView({
    super.key,
    required this.onThemeChanged,
    required this.currentThemeMode,
  });

  @override
  State<HomePageView> createState() => HomePageViewState();
}

class HomePageViewState extends State<HomePageView> {
  List<Item> savedItems = [];
  List<Item> filteredItems = [];
  DatabaseHelper databaseHelper = DatabaseHelper();
  final Debouncer _searchDebouncer = Debouncer(milliseconds: 400);
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;
  bool _isSelectionMode = false;
  bool _isLoading = true;
  Set<int> _selectedItems = {};
  String _collectionSortOrder = 'position'; // NEW: Sort preference

  @override
  void initState() {
    super.initState();
    _loadSortPreference(); // NEW: Load sort preference
    loadItems();

    // Show "What's New" dialog after first frame if version changed
    WidgetsBinding.instance.addPostFrameCallback((_) {
      WhatsNewDialog.showIfNeeded(context);
    });
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchDebouncer.dispose();
    _searchController.dispose();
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

  Future<void> _deleteSelectedItems() async {
    if (_selectedItems.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Collections'),
        content: Text(
          'Are you sure you want to delete ${_selectedItems.length} collection(s) and all their files?',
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
      // Store count before clearing
      final int count = _selectedItems.length;

      // Delete selected items
      for (int index in _selectedItems) {
        final item = filteredItems[index];
        await databaseHelper.deleteAllRelatedItem(item.itemName, item.id!);
      }

      // Exit selection mode and reload
      setState(() {
        _isSelectionMode = false;
        _selectedItems.clear();
      });

      loadItems();

      if (mounted) {
        AppHaptics.success(); // Haptic on successful deletion
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Deleted $count collection(s)'),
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
        filteredItems = savedItems;
      });
      // Debounce search to avoid excessive DB calls
      _searchDebouncer.run(() {
        _performSearch(query);
      });
      _performSearch(query);
    }
  }

  Future<void> _performSearch(String query) async {
    final results = await databaseHelper.searchCollections(query);
    setState(() {
      filteredItems = ItemOperation().relist(results);
    });
  }

  void _toggleSearch() {
    setState(() {
      _isSearching = !_isSearching;
      if (!_isSearching) {
        _searchController.clear();
        filteredItems = savedItems;
      }
    });
  }

  Future<void> _loadSortPreference() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _collectionSortOrder =
          prefs.getString('collection_sort_order') ?? 'position';
    });
  }

  Future<void> _toggleSortOrder() async {
    final newOrder = _collectionSortOrder == 'alphabetical'
        ? 'position'
        : 'alphabetical';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('collection_sort_order', newOrder);
    setState(() {
      _collectionSortOrder = newOrder;
    });
    loadItems();
  }

  void loadItems() async {
    setState(() {
      _isLoading = true;
    });

    // Use new getRootFolders method which handles migration automatically
    List<Item> items = await databaseHelper.getRootFolders();

    // Apply sorting based on preference
    if (_collectionSortOrder == 'alphabetical') {
      items.sort(
        (a, b) => a.itemName.toLowerCase().compareTo(b.itemName.toLowerCase()),
      );
    } else {
      // Default to position sorting
      items = ItemOperation().relist(items);
    }

    setState(() {
      savedItems = items;
      filteredItems = savedItems;
      _isLoading = false;
    });
  }

  void saveTitle(String newTitle, String path) async {
    if (newTitle.isNotEmpty) {
      Item newItem = Item(
        itemName: newTitle,
        itemType: path.isEmpty
            ? ItemType.mainFolder
            : ItemType.filePrefix, // Keep for backward compatibility
        itemPath: path.isEmpty ? null : path,
        pos: savedItems.length,
        type: path.isEmpty ? 'folder' : 'file', // New schema
        parentId: null, // Root level
      );

      await databaseHelper.insertItem(newItem);
      loadItems();
    }
  }

  void createFolder(String folderName) async {
    if (folderName.isNotEmpty) {
      Item newFolder = Item(
        itemName: folderName,
        itemType: ItemType.mainFolder, // Keep for backward compatibility
        itemPath: null,
        pos: savedItems.length,
        type: 'folder', // New schema
        parentId: null, // Root folder
      );

      await databaseHelper.insertItem(newFolder);
      loadItems();
    }
  }

  void editTitle(String oldTitle, String newTitle) async {
    int index = savedItems.indexWhere((item) => item.itemName == oldTitle);
    if (index != -1 && newTitle.isNotEmpty) {
      Item updatedItem = savedItems[index].update(itemName: newTitle);
      await databaseHelper.updateItem(updatedItem);
      loadItems();
    }
  }

  void deleteTitle(String title, int id) async {
    await databaseHelper.deleteAllRelatedItem(title, id);
    loadItems();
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
          filePath: pdfPath,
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
          case ResultType.fileNotFound:
            errorMessage = 'File not found on device.';
            break;
          case ResultType.permissionDenied:
            errorMessage = 'Permission denied to open this file.';
            break;
          default:
            errorMessage = 'An error occurred: ${result.message}';
        }

        if (!mounted) return;
        _showErrorDialog('Cannot Open File', errorMessage);
      }
    } catch (e) {
      AppLogger.error('Exception opening file', error: e);
      if (!mounted) return;
      _showErrorDialog('Error', 'An unexpected error occurred: $e');
    }
  }

  void _showErrorDialog(
    String title,
    String message, {
    bool showDeleteOption = false,
    String? filePath,
  }) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          if (showDeleteOption && filePath != null)
            TextButton(
              onPressed: () async {
                Navigator.pop(context);
                // Find and delete the item with this path
                final item = savedItems.firstWhere(
                  (item) => item.itemPath == filePath,
                  orElse: () => Item(
                    itemName: '',
                    itemType: ItemType.mainFolder,
                    itemPath: null,
                    pos: 0,
                    type: 'folder',
                    parentId: null,
                  ),
                );
                if (item.id != null) {
                  await databaseHelper.deleteFileItem(item.itemName);
                  loadItems();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('File reference removed'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                }
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Remove from List'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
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
                  hintText: 'Search collections...',
                  border: InputBorder.none,
                  hintStyle: TextStyle(color: Colors.white70),
                ),
                style: const TextStyle(color: Colors.white, fontSize: 16),
              )
            : const Text('Root Notes'),
        actions: _isSelectionMode
            ? [
                IconButton(
                  icon: const Icon(Icons.select_all),
                  onPressed: () {
                    setState(() {
                      if (_selectedItems.length == filteredItems.length) {
                        _selectedItems.clear();
                      } else {
                        _selectedItems = Set.from(
                          List.generate(filteredItems.length, (i) => i),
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
                  icon: Icon(
                    _collectionSortOrder == 'alphabetical'
                        ? Icons.sort_by_alpha
                        : Icons.swap_vert,
                  ),
                  onPressed: _toggleSortOrder,
                  tooltip: _collectionSortOrder == 'alphabetical'
                      ? 'Sort by Position'
                      : 'Sort Alphabetically',
                ),
                HomeAppBarPopupMenu(
                  onThemeChanged: widget.onThemeChanged,
                  currentThemeMode: widget.currentThemeMode,
                ),
              ],
      ),
      body: _isLoading
          ? const SkeletonLoader(itemCount: 8, isListView: true)
          : filteredItems.isEmpty
          ? _buildEmptyState()
          : _isSearching
          ? ListView.builder(
              itemCount: filteredItems.length,
              itemBuilder: (context, index) {
                final item = filteredItems[index];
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
                              size: 32,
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
                    trailing: _isSelectionMode
                        ? null
                        : buildPopupMenu(item.itemName, item.id!),
                    onTap: () {
                      if (_isSelectionMode) {
                        _toggleItemSelection(index);
                      } else {
                        if (item.isFolder) {
                          Navigator.push(
                            context,
                            SlideTransitionPage(
                              page: NotesView(
                                title: item.itemName,
                                id: item.id!,
                              ),
                            ),
                          ).then((_) => loadItems()); // Reload when returning
                        } else if (item.itemPath != null) {
                          _openPdf(item.itemPath!);
                        }
                      }
                    },
                    onLongPress: () {
                      if (!_isSelectionMode) {
                        AppHaptics.medium(); // Haptic on long press
                        setState(() {
                          _isSelectionMode = true;
                          _selectedItems.add(index);
                        });
                      }
                    },
                  ),
                );
              },
            )
          : _isSelectionMode
          ? ListView.builder(
              itemCount: filteredItems.length,
              itemBuilder: (context, index) {
                final item = filteredItems[index];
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
                        if (item.isFolder)
                          const Padding(
                            padding: EdgeInsets.only(right: 12.0),
                            child: Icon(
                              Icons.folder,
                              size: 32,
                              color: Colors.amber,
                            ),
                          )
                        else if (item.itemPath != null)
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
                    onLongPress: () {
                      if (!_isSelectionMode) {
                        AppHaptics.medium(); // Haptic on long press
                        setState(() {
                          _isSelectionMode = true;
                          _selectedItems.add(index);
                        });
                      }
                    },
                  ),
                );
              },
            )
          : _collectionSortOrder == 'alphabetical'
          ? ListView.builder(
              itemCount: filteredItems.length,
              itemBuilder: (context, index) {
                final item = filteredItems[index];
                return AnimatedListItem(
                  index: index,
                  child: ListTile(
                    leading: item.isFolder
                        ? Hero(
                            tag: 'folder_${item.id}',
                            child: const Icon(
                              Icons.folder,
                              size: 32,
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
                    trailing: buildPopupMenu(item.itemName, item.id!),
                    onTap: () {
                      if (item.isFolder) {
                        Navigator.push(
                          context,
                          SlideTransitionPage(
                            page: NotesView(title: item.itemName, id: item.id!),
                          ),
                        ).then((_) => loadItems()); // Reload when returning
                      } else if (item.itemPath != null) {
                        _openPdf(item.itemPath!);
                      }
                    },
                    onLongPress: () {
                      AppHaptics.medium(); // Haptic on long press
                      setState(() {
                        _isSelectionMode = true;
                        _selectedItems.add(index);
                      });
                    },
                  ),
                );
              },
            )
          : ReorderableListView(
              children: [
                for (int index = 0; index < filteredItems.length; index += 1)
                  AnimatedListItem(
                    key: Key('anim_${filteredItems[index].id}'),
                    index: index,
                    child: ListTile(
                      key: Key('${filteredItems[index].id}'),
                      leading: filteredItems[index].isFolder
                          ? Hero(
                              tag: 'folder_${filteredItems[index].id}',
                              child: const Icon(
                                Icons.folder,
                                size: 32,
                                color: Colors.amber,
                              ),
                            )
                          : filteredItems[index].itemPath != null
                          ? Hero(
                              tag: 'pdf_${filteredItems[index].id}',
                              child: PdfThumbnailWidget(
                                pdfPath: filteredItems[index].itemPath!,
                                width: 50,
                                height: 70,
                              ),
                            )
                          : const Icon(Icons.picture_as_pdf),
                      title: Text(filteredItems[index].itemName),
                      trailing: buildPopupMenu(
                        filteredItems[index].itemName,
                        filteredItems[index].id!,
                      ),
                      onTap: () {
                        if (filteredItems[index].isFolder) {
                          Navigator.push(
                            context,
                            SlideTransitionPage(
                              page: NotesView(
                                title: filteredItems[index].itemName,
                                id: filteredItems[index].id!,
                              ),
                            ),
                          ).then((_) => loadItems()); // Reload when returning
                        } else if (filteredItems[index].itemPath != null) {
                          _openPdf(filteredItems[index].itemPath!);
                        }
                      },
                      onLongPress: () {
                        AppHaptics.medium(); // Haptic on long press
                        setState(() {
                          _isSelectionMode = true;
                          _selectedItems.add(index);
                        });
                      },
                    ),
                  ),
              ],
              onReorder: (int oldIndex, int newIndex) async {
                if (oldIndex < newIndex) {
                  newIndex -= 1;
                }
                setState(() {
                  final Item item = filteredItems.removeAt(oldIndex);
                  filteredItems.insert(newIndex, item);
                  // Update savedItems as well
                  savedItems = List.from(filteredItems);
                });
                for (var item in filteredItems) {
                  Item updatedItem = item.update(
                    itemPosition: filteredItems.indexOf(item),
                  );
                  await databaseHelper.updateItem(updatedItem);
                }
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          AppHaptics.medium(); // Haptic on FAB tap
          showAddDialog(context);
        },
        tooltip: 'Add',
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget buildPopupMenu(String title, int id) {
    return PopupMenuButton<String>(
      onSelected: (String choice) {
        if (choice == 'edit') {
          showEditDialog(title);
        } else if (choice == 'delete') {
          deleteTitle(title, id);
        }
      },
      itemBuilder: (BuildContext context) {
        return ['Edit', 'Delete'].map((String choice) {
          return PopupMenuItem<String>(
            value: choice.toLowerCase(),
            child: Text(choice),
          );
        }).toList();
      },
    );
  }

  Widget _buildEmptyState() {
    if (_isSearching) {
      // Search no results state
      return EmptyStateWidget(
        icon: Icons.search_off,
        title: 'No Results Found',
        message: 'Try adjusting your search terms or clear the search',
        actionLabel: 'Clear Search',
        onAction: () {
          _toggleSearch();
        },
        iconGradient: EmptyStateGradients.search,
      );
    } else {
      // No collections created yet
      return EmptyStateWidget(
        icon: Icons.create_new_folder,
        title: 'Nothing Here Yet',
        message:
            'Create collections to organize your documents or add PDF files directly',
        actionLabel: 'Get Started',
        onAction: () {
          showAddDialog(context);
        },
        iconGradient: EmptyStateGradients.folder,
      );
    }
  }

  void showAddDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return FancyBottomSheet(
          child: AddNoteDialog(
            onSave: saveTitle,
            onCreateFolder: createFolder, // Enable folder creation
          ),
        );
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
}

class HomeAppBarPopupMenu extends StatelessWidget {
  final Function(ThemeMode) onThemeChanged;
  final ThemeMode currentThemeMode;

  const HomeAppBarPopupMenu({
    super.key,
    required this.onThemeChanged,
    required this.currentThemeMode,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      onSelected: (String result) {
        switch (result) {
          case "set":
            Navigator.push(
              context,
              FadeThroughTransitionPage(
                page: SettingsPage(
                  onThemeChanged: onThemeChanged,
                  currentThemeMode: currentThemeMode,
                ),
              ),
            );
            break;
          case "file":
            Navigator.push(
              context,
              FadeThroughTransitionPage(page: const FileOperationPage()),
            );
            break;
        }
      },
      itemBuilder: (BuildContext context) => [
        const PopupMenuItem<String>(value: 'set', child: Text('Setting')),
        const PopupMenuItem<String>(
          value: 'file',
          child: Text('File Operations'),
        ),
      ],
    );
  }
}

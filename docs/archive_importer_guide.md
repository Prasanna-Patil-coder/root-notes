# Archive Importer & Extractor Implementation Guide

This document outlines the steps to implement a feature for importing, managing, and extracting archive files (like `.zip` and `.rar`) within the Root Notes application.

## 1. Feature Overview

The goal is to create a dedicated "Archives" section where users can:
- **Import** archive files (`.zip`, `.rar`, etc.) from their device.
- **View** a list of all imported archives.
- **Share** the original archive file directly with other apps.
- **Extract** the contents of an archive into a new or existing collection within the app.
- **Manage** archives (rename, delete).

## 2. Recommended Libraries

To implement this feature, you'll need to add the following dependencies to your `pubspec.yaml`:

```yaml
dependencies:
  # For handling ZIP files (and other formats, but not RAR)
  archive: ^3.4.9 
  # For picking files from the device
  file_picker: ^6.1.1
  # For finding the app's internal storage directory
  path_provider: ^2.1.1
  # For sharing files
  share_plus: ^7.2.2
  # For readable file sizes
  filesize: ^2.0.1
```

**A Note on `.rar` files:**
The `archive` package **does not support RAR extraction** due to the proprietary nature of the format. To handle `.rar` files, you would need to use a platform channel to communicate with a native library that can.

- **Android:** [jarchivelib](https://github.com/thrau/jarchivelib) or similar.
- **iOS:** [UnrarKit](https://github.com/unrarkit/UnrarKit) or another native solution.

This guide will focus primarily on `.zip` files, with notes on where to hook in native code for `.rar` support.

## 3. Database Schema

We need a new table to store information about the imported archives. Add the following to your `DatabaseHelper` class.

#### `_createArchivesTable` method in `db_helper.dart`:
```dart
Future<void> _createArchivesTable(Database db) async {
  await db.execute('''
    CREATE TABLE archives(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      path TEXT NOT NULL,
      size INTEGER NOT NULL,
      createdAt TEXT NOT NULL
    )
  ''');
}
```

- Call this method within your `_onCreate` function in `DatabaseHelper`.
- You'll also need to create a corresponding `ArchiveItem` model class.

#### `ArchiveItem` Model (`lib/DataBase/archive_item.dart`):
```dart
class ArchiveItem {
  final int? id;
  final String name;
  final String path;
  final int size;
  final DateTime createdAt;

  ArchiveItem({
    this.id,
    required this.name,
    required this.path,
    required this.size,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'path': path,
      'size': size,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory ArchiveItem.fromMap(Map<String, dynamic> map) {
    return ArchiveItem(
      id: map['id'],
      name: map['name'],
      path: map['path'],
      size: map['size'],
      createdAt: DateTime.parse(map['createdAt']),
    );
  }
}
```

- Add methods to `DatabaseHelper` to `insertArchive`, `getArchives`, `deleteArchive`, and `updateArchive`.

## 4. UI Implementation

### Step 4.1: Create the Archives Page

Create a new file: `lib/ArchivesPage/archives_view.dart`. This page will display the list of imported archives.

```dart
// lib/ArchivesPage/archives_view.dart
import 'package:flutter/material.dart';
import 'package:filesize/filesize.dart'; // for readable file sizes
import '../DataBase/db_helper.dart';
import '../DataBase/archive_item.dart';

class ArchivesView extends StatefulWidget {
  const ArchivesView({super.key});

  @override
  State<ArchivesView> createState() => _ArchivesViewState();
}

class _ArchivesViewState extends State<ArchivesView> {
  List<ArchiveItem> _archives = [];
  bool _isLoading = true;
  final DatabaseHelper _dbHelper = DatabaseHelper();

  @override
  void initState() {
    super.initState();
    _loadArchives();
  }

  Future<void> _loadArchives() async {
    setState(() => _isLoading = true);
    final archives = await _dbHelper.getArchives(); // Implement this in db_helper
    setState(() {
      _archives = archives;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Archives'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _archives.isEmpty
              ? _buildEmptyState()
              : _buildArchivesList(),
      floatingActionButton: FloatingActionButton(
        onPressed: _importArchive,
        tooltip: 'Import Archive',
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildArchivesList() {
    return ListView.builder(
      itemCount: _archives.length,
      itemBuilder: (context, index) {
        final archive = _archives[index];
        return ListTile(
          leading: const Icon(Icons.archive, size: 40),
          title: Text(archive.name),
          subtitle: Text('Size: ${filesize(archive.size)}'),
          trailing: _buildItemMenu(archive),
        );
      },
    );
  }

  Widget _buildItemMenu(ArchiveItem archive) {
    return PopupMenuButton<String>(
      onSelected: (value) {
        if (value == 'share') {
          _shareArchive(archive);
        } else if (value == 'extract') {
          _extractArchive(archive);
        } else if (value == 'delete') {
          _deleteArchive(archive);
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(value: 'share', child: Text('Share')),
        const PopupMenuItem(value: 'extract', child: Text('Extract')),
        const PopupMenuItem(value: 'delete', child: Text('Delete')),
      ],
    );
  }

  Widget _buildEmptyState() {
    // Use your EmptyStateWidget here
    return const Center(
      child: Text('No archives imported yet.'),
    );
  }

  // Placeholder methods for functionality
  void _importArchive() { /* ... to be implemented ... */ }
  void _shareArchive(ArchiveItem archive) { /* ... to be implemented ... */ }
  void _extractArchive(ArchiveItem archive) { /* ... to be implemented ... */ }
  void _deleteArchive(ArchiveItem archive) async {
    await _dbHelper.deleteArchive(archive.id!);
    _loadArchives();
  }
}
```

### Step 4.2: Add Navigation

Add a way to get to the `ArchivesView`. A good place would be the main menu in `home_view.dart`.

In `HomePageViewState`'s `buildPopupMenu`:
```dart
// In home_view.dart
PopupMenuButton<String>(
  // ... existing code
  itemBuilder: (context) => [
    // ... existing menu items
    const PopupMenuItem(value: 'archives', child: Text('Archives')),
    // ... existing menu items
  ],
  onSelected: (value) {
    // ... existing switch cases
    case 'archives':
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const ArchivesView()),
      );
      break;
    // ... existing switch cases
  }
)
```

## 5. Core Functionality Implementation

### Step 5.1: Importing an Archive

This involves picking a file, copying it to a safe location, and saving its metadata.

```dart
// In _ArchivesViewState
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Future<void> _importArchive() async {
  // 1. Pick the file
  final result = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: ['zip', 'rar'], // Specify allowed types
  );

  if (result == null || result.files.isEmpty) return; // User cancelled

  final sourceFile = File(result.files.single.path!);
  final fileName = p.basename(sourceFile.path);

  // 2. Get a safe directory to store the archive
  final appDocsDir = await getApplicationDocumentsDirectory();
  final archivesDir = Directory(p.join(appDocsDir.path, 'archives'));
  if (!await archivesDir.exists()) {
    await archivesDir.create(recursive: true);
  }
  final destinationPath = p.join(archivesDir.path, fileName);

  // 3. Copy the file
  final savedFile = await sourceFile.copy(destinationPath);
  final fileSize = await savedFile.length();

  // 4. Create the database entry
  final newArchive = ArchiveItem(
    name: fileName,
    path: savedFile.path,
    size: fileSize,
    createdAt: DateTime.now(),
  );
  await _dbHelper.insertArchive(newArchive);

  // 5. Refresh the list
  _loadArchives();
}
```

### Step 5.2: Sharing an Archive

Use the `share_plus` package.

```dart
// In _ArchivesViewState
import 'package:share_plus/share_plus.dart';

void _shareArchive(ArchiveItem archive) {
  Share.shareXFiles([XFile(archive.path)], text: 'Sharing ${archive.name}');
}
```

### Step 5.3: Extracting an Archive

This is the most complex part. We'll extract the files into a new folder in the main "Collections" section.

```dart
// In _ArchivesViewState
import 'package:archive/archive.dart' as arch; // Use a prefix to avoid conflicts

Future<void> _extractArchive(ArchiveItem archive) async {
  // For .rar, you would need a platform channel here.
  if (archive.name.endsWith('.rar')) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('RAR extraction is not supported yet.')),
    );
    return;
  }

  // 1. Ask user for the new collection name
  final collectionName = await _showNameInputDialog(context, archive.name);
  if (collectionName == null || collectionName.isEmpty) return;

  // 2. Create a new root folder (collection) in the main database
  final newFolder = Item(
    itemName: collectionName,
    itemType: ItemType.mainFolder,
    type: 'folder',
    parentId: null,
    pos: await _dbHelper.countRootItems(), // Get next position
  );
  final newFolderId = await _dbHelper.insertItem(newFolder);

  // 3. Read the archive file
  final bytes = await File(archive.path).readAsBytes();
  final zipDecoder = arch.ZipDecoder();
  final decodedArchive = zipDecoder.decodeBytes(bytes);

  // 4. Get a directory to extract files to
  final appDocsDir = await getApplicationDocumentsDirectory();
  final extractionDir = Directory(p.join(appDocsDir.path, 'files', newFolderId.toString()));
  if (!await extractionDir.exists()) {
    await extractionDir.create(recursive: true);
  }

  // 5. Iterate and extract files
  for (final file in decodedArchive) {
    final filePath = p.join(extractionDir.path, file.name);
    if (file.isFile) {
      final fileData = file.content as List<int>;
      final extractedFile = File(filePath);
      await extractedFile.create(recursive: true);
      await extractedFile.writeAsBytes(fileData);

      // Add the extracted file to the database under the new collection
      final newItem = Item(
        itemName: p.basename(filePath),
        itemType: ItemType.buildFileType(newFolderId),
        itemPath: filePath,
        type: 'file',
        parentId: newFolderId,
        pos: 0, // You might want a better position system
      );
      await _dbHelper.insertItem(newItem);
    } else { // It's a directory
      await Directory(filePath).create(recursive: true);
      // You could optionally create folder items in the DB as well
    }
  }

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('Extracted to "$collectionName"')),
  );
}

// Helper to get a name for the new collection
Future<String?> _showNameInputDialog(BuildContext context, String defaultName) {
  final controller = TextEditingController(text: defaultName.replaceAll('.zip', ''));
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('New Collection Name'),
      content: TextField(controller: controller, autofocus: true),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        TextButton(
          onPressed: () => Navigator.pop(context, controller.text),
          child: const Text('Create'),
        ),
      ],
    ),
  );
}
```

## 6. Next Steps & Improvements

- **UI/UX:** Create a more polished empty state widget and loading indicators.
- **Error Handling:** Add `try-catch` blocks for file operations and show user-friendly error messages.
- **RAR Support:** Implement the platform channel for `.rar` extraction.
- **Extraction Options:** Allow users to choose an existing collection to extract to.
- **Progress Indicator:** For large archives, show a progress indicator during extraction.
- **Cleanup:** When an archive is deleted from the app, also delete the corresponding file from storage.
- **Code Refactoring:** Move business logic out of the `_ArchivesViewState` into separate service or helper classes.


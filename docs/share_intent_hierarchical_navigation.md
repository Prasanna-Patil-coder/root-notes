# Share Intent Hierarchical Navigation Implementation Guide

## Overview
This document outlines the implementation of hierarchical navigation in the share intent dialog. When sharing files to the app, users should be able to navigate through the folder structure (collections and their subfolders) to select the exact location where they want to import the files.

## Current Problem
- The share intent dialog only shows root-level collections (home page items)
- Users cannot navigate into folders to select nested locations
- No visual indication that folders can be opened
- Files can only be imported at the root level of collections

## Required Solution
- Display collections with navigation arrows (→) indicating they can be opened
- Allow users to tap on folders to navigate inside them
- Show hierarchical breadcrumb or path display
- Support back navigation to parent folders
- Import files to the selected nested location

## Implementation Strategy

### Phase 1: Create Hierarchical Dialog Widget
**Goal**: Replace the simple collection selector with a navigable folder browser

**Tasks**:
1. Create a new stateful widget `HierarchicalFolderSelector`
2. Implement breadcrumb navigation showing current path
3. Add back button functionality
4. Display current folder contents with appropriate icons

**Key Components**:
- State management for current folder ID and navigation path
- Breadcrumb trail displaying "Home > Collection > Subfolder"
- List view showing folders and indicating navigation capability

### Phase 2: Implement Navigation Logic
**Goal**: Enable users to navigate through the folder hierarchy

**Tasks**:
1. Load items for the current folder from database
2. Filter to show only folders (not files)
3. Handle tap events to navigate into folders
4. Implement back navigation to parent folders
5. Track navigation history/path

**Key Methods**:
- `loadFolderContents(int? folderId)` - Load and display folder contents
- `navigateToFolder(Item folder)` - Navigate into a folder
- `navigateBack()` - Go back to parent folder
- `selectCurrentFolder()` - Import files to current location

### Phase 3: Update Share Intent Handler
**Goal**: Integrate the new hierarchical dialog into the share flow

**Tasks**:
1. Replace `_showCollectionSelector()` with new hierarchical dialog
2. Update import logic to handle nested folder selection
3. Maintain backward compatibility with existing share flow
4. Handle edge cases (empty folders, permission issues)

### Phase 4: UI/UX Enhancements
**Goal**: Provide clear visual feedback and intuitive navigation

**Tasks**:
1. Add folder icons with right arrow indicators (→)
2. Implement breadcrumb navigation bar
3. Add "Import Here" button for current folder
4. Show folder depth/path in dialog title
5. Add empty state for folders with no subfolders
6. Improve loading states and error handling

## Detailed Implementation Steps

### Step 1: Create HierarchicalFolderSelector Widget

**File**: `lib/Utils/hierarchical_folder_selector.dart`

```dart
import 'package:flutter/material.dart';
import '../DataBase/db_helper.dart';
import '../DataBase/item.dart';

class HierarchicalFolderSelector extends StatefulWidget {
  const HierarchicalFolderSelector({Key? key}) : super(key: key);

  @override
  State<HierarchicalFolderSelector> createState() => _HierarchicalFolderSelectorState();
}

class _HierarchicalFolderSelectorState extends State<HierarchicalFolderSelector> {
  final DatabaseHelper _db = DatabaseHelper();
  
  // Navigation state
  List<Item> _navigationPath = []; // Breadcrumb trail
  List<Item> _currentFolderContents = [];
  bool _isLoading = false;
  String? _errorMessage;
  
  @override
  void initState() {
    super.initState();
    _loadRootFolders();
  }
  
  // Widget build method with breadcrumb and folder list
  // Navigation handlers
  // Database query methods
}
```

**Key Features**:
- Maintains navigation path as a list of Item objects
- Loads root folders initially (collections)
- Dynamically loads subfolders as user navigates
- Displays breadcrumb trail for current location

### Step 2: Implement Folder Loading Logic

```dart
Future<void> _loadRootFolders() async {
  setState(() {
    _isLoading = true;
    _errorMessage = null;
  });
  
  try {
    final folders = await _db.getRootFolders();
    setState(() {
      _currentFolderContents = folders;
      _navigationPath.clear(); // At root level
      _isLoading = false;
    });
  } catch (e) {
    setState(() {
      _errorMessage = 'Failed to load collections';
      _isLoading = false;
    });
  }
}

Future<void> _loadFolderContents(int folderId) async {
  setState(() {
    _isLoading = true;
    _errorMessage = null;
  });
  
  try {
    // Get all items in folder, filter for subfolders only
    final allItems = await _db.getItemsInFolder(folderId);
    final subfolders = allItems.where((item) => 
      item.type == 'folder'
    ).toList();
    
    setState(() {
      _currentFolderContents = subfolders;
      _isLoading = false;
    });
  } catch (e) {
    setState(() {
      _errorMessage = 'Failed to load folder contents';
      _isLoading = false;
    });
  }
}
```

### Step 3: Implement Navigation Methods

```dart
void _navigateToFolder(Item folder) {
  // Add folder to navigation path
  setState(() {
    _navigationPath.add(folder);
  });
  
  // Load contents of this folder
  if (folder.id != null) {
    _loadFolderContents(folder.id!);
  }
}

void _navigateBack() {
  if (_navigationPath.isEmpty) return;
  
  setState(() {
    _navigationPath.removeLast();
  });
  
  // Load parent folder contents
  if (_navigationPath.isEmpty) {
    _loadRootFolders();
  } else {
    final parentFolder = _navigationPath.last;
    if (parentFolder.id != null) {
      _loadFolderContents(parentFolder.id!);
    }
  }
}

void _selectCurrentFolder() {
  // Return the current folder (last in navigation path)
  // If at root, return null to show error
  if (_navigationPath.isEmpty) {
    // User is at root level
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Please select a collection first'),
        backgroundColor: Colors.orange,
      ),
    );
    return;
  }
  
  Navigator.pop(context, _navigationPath.last);
}
```

### Step 4: Build UI with Breadcrumb and Folder List

```dart
@override
Widget build(BuildContext context) {
  return AlertDialog(
    title: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Select Folder'),
        const SizedBox(height: 8),
        _buildBreadcrumb(),
      ],
    ),
    content: SizedBox(
      width: double.maxFinite,
      child: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(child: Text(_errorMessage!))
              : _buildFolderList(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      if (_navigationPath.isNotEmpty)
        ElevatedButton.icon(
          onPressed: _selectCurrentFolder,
          icon: const Icon(Icons.check),
          label: const Text('Import Here'),
        ),
    ],
  );
}

Widget _buildBreadcrumb() {
  if (_navigationPath.isEmpty) {
    return const Text(
      'Collections',
      style: TextStyle(fontSize: 14, color: Colors.grey),
    );
  }
  
  return Wrap(
    spacing: 4,
    children: [
      const Icon(Icons.folder_open, size: 16, color: Colors.grey),
      for (int i = 0; i < _navigationPath.length; i++) ...[
        if (i > 0) const Text(' > ', style: TextStyle(color: Colors.grey)),
        Text(
          _navigationPath[i].itemName,
          style: const TextStyle(fontSize: 14, color: Colors.grey),
        ),
      ],
    ],
  );
}

Widget _buildFolderList() {
  if (_currentFolderContents.isEmpty) {
    return const Center(
      child: Text(
        'No subfolders',
        style: TextStyle(color: Colors.grey),
      ),
    );
  }
  
  return ListView.builder(
    shrinkWrap: true,
    itemCount: _currentFolderContents.length,
    itemBuilder: (context, index) {
      final folder = _currentFolderContents[index];
      return ListTile(
        leading: const Icon(Icons.folder, color: Colors.amber),
        title: Text(folder.itemName),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () => _navigateToFolder(folder),
      );
    },
  );
}
```

### Step 5: Update Share Intent Handler

**File**: `lib/Utils/share_intent_handler.dart`

Replace the `_showCollectionSelector` method:

```dart
/// Show hierarchical folder selector dialog
Future<Item?> _showCollectionSelector(BuildContext context) async {
  return await showDialog<Item>(
    context: context,
    builder: (context) => const HierarchicalFolderSelector(),
  );
}
```

Add import at the top:
```dart
import 'hierarchical_folder_selector.dart';
```

### Step 6: Handle Special Cases

**Allow importing to root collections**:
- Modify the dialog to allow selecting root collections
- Add option to "Import to Collection Root" when at collection level

**Handle empty collections**:
- Show message "No subfolders, files will be imported here"
- Still allow importing to collection even if it has no subfolders

**Improve error handling**:
- Show error if database query fails
- Retry logic for transient failures
- Clear error messages

## Testing Checklist

- [ ] Share a file to the app
- [ ] Dialog shows all collections
- [ ] Tap on a collection to see its subfolders
- [ ] Breadcrumb shows current path correctly
- [ ] Back button navigates to parent folder
- [ ] "Import Here" button works at any level
- [ ] Files are imported to the selected folder
- [ ] Empty folders show appropriate message
- [ ] Navigation works with deeply nested folders (3+ levels)
- [ ] Cancel button closes dialog without importing
- [ ] Multiple files can be imported at once
- [ ] Success/error messages are displayed correctly

## Edge Cases to Handle

1. **Empty Collections**: Collections with no subfolders
   - Solution: Allow importing directly, show "No subfolders" message

2. **Deep Nesting**: Folders nested 5+ levels deep
   - Solution: Truncate breadcrumb, add scrolling if needed

3. **Deleted Folders**: Navigation path contains deleted folders
   - Solution: Validate folder existence, navigate back if missing

4. **Concurrent Access**: Multiple users/processes modifying folders
   - Solution: Refresh folder contents when navigating back

5. **Large Number of Folders**: 100+ subfolders in one location
   - Solution: Add search/filter functionality in future iteration

## Future Enhancements

- **Search**: Add search bar to quickly find folders
- **Recent Locations**: Show recently used import locations
- **Favorites**: Mark folders as favorites for quick access
- **Create Folder**: Allow creating new folders during import
- **Preview**: Show folder contents count (X files, Y folders)
- **Batch Import**: Import to multiple locations at once

## Success Criteria

✅ Users can navigate through the full folder hierarchy
✅ Visual indicators (arrows) show navigable folders
✅ Breadcrumb displays current location clearly
✅ Files import to the exact selected folder
✅ Navigation is intuitive and responsive
✅ No breaking changes to existing functionality

## Notes for AI Agent

- Focus on clean, maintainable code
- Follow existing code patterns in the project
- Use Flutter best practices for state management
- Ensure proper error handling at every step
- Test thoroughly before marking complete
- Don't use deprecated Flutter APIs
- Maintain consistency with existing UI/UX design
- Add helpful comments for complex logic
- Use async/await properly to avoid blocking UI
- Handle null safety correctly (the project uses null-safe Dart)


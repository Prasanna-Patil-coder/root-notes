import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'item.dart';
import 'tag.dart';

class DatabaseHelper {
  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await initDatabase();
    return _database!;
  }

  Future<Database> initDatabase() async {
    String path = join(await getDatabasesPath(), 'items.db');

    return await openDatabase(
      path,
      version: 3,
      onCreate: _createTables,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _createTables(Database db, int version) async {
    // Create table with new schema (v2)
    await db.execute('''
      CREATE TABLE Items (
        id INTEGER PRIMARY KEY,
        itemName TEXT NOT NULL,
        itemType TEXT NOT NULL,
        itemPath TEXT,
        itemPosition INTEGER,
        type TEXT,
        parentId INTEGER
      )
    ''');

    // Create Tags table (v3)
    await db.execute('''
      CREATE TABLE Tags (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        color TEXT,
        createdAt INTEGER NOT NULL
      )
    ''');

    // Create ItemTags junction table (v3)
    await db.execute('''
      CREATE TABLE ItemTags (
        itemId INTEGER NOT NULL,
        tagId INTEGER NOT NULL,
        PRIMARY KEY (itemId, tagId),
        FOREIGN KEY (itemId) REFERENCES Items(id) ON DELETE CASCADE,
        FOREIGN KEY (tagId) REFERENCES Tags(id) ON DELETE CASCADE
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Migration from v1 to v2: Add type and parentId columns
      await db.execute('ALTER TABLE Items ADD COLUMN type TEXT');
      await db.execute('ALTER TABLE Items ADD COLUMN parentId INTEGER');

      // Migrate existing data:
      // 1. Update MainFolder items: type='folder', parentId=null
      await db.execute('''
        UPDATE Items 
        SET type = 'folder', parentId = NULL 
        WHERE itemType = 'MainFolder'
      ''');

      // 2. Update File items: type='file', parentId=extracted from itemType
      // Get all file items
      final fileItems = await db.query('Items', where: "itemType LIKE 'File%'");

      // Update each file with extracted parentId
      for (var item in fileItems) {
        final itemType = item['itemType'] as String;
        final parentId = ItemType.extractParentId(itemType);

        if (parentId != null) {
          await db.update(
            'Items',
            {'type': 'file', 'parentId': parentId},
            where: 'id = ?',
            whereArgs: [item['id']],
          );
        }
      }
    }

    if (oldVersion < 3) {
      // Migration from v2 to v3: Add Tags tables
      await db.execute('''
        CREATE TABLE Tags (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL UNIQUE,
          color TEXT,
          createdAt INTEGER NOT NULL
        )
      ''');

      await db.execute('''
        CREATE TABLE ItemTags (
          itemId INTEGER NOT NULL,
          tagId INTEGER NOT NULL,
          PRIMARY KEY (itemId, tagId),
          FOREIGN KEY (itemId) REFERENCES Items(id) ON DELETE CASCADE,
          FOREIGN KEY (tagId) REFERENCES Tags(id) ON DELETE CASCADE
        )
      ''');
    }
  }

  Future<int> insertItem(Item item) async {
    Database db = await database;
    return await db.insert('Items', item.toMap());
  }

  Future<int> updateItem(Item item) async {
    Database db = await database;
    return await db.update(
      'Items',
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  Future<int> deleteFileItem(String itemName) async {
    Database db = await database;
    return await db.delete(
      'Items',
      where: 'itemName = ?',
      whereArgs: [itemName],
    );
  }

  Future<int> deleteAllRelatedItem(String itemName, int id) async {
    Database db = await database;
    // Delete all files in this collection
    await db.delete(
      'Items',
      where: 'itemType = ?',
      whereArgs: [ItemType.buildFileType(id)],
    );

    // Delete the collection itself
    return await db.delete(
      'Items',
      where: 'itemName = ? AND itemType = ?',
      whereArgs: [itemName, ItemType.mainFolder],
    );
  }

  Future<List<Item>> getAllItems() async {
    Database db = await database;
    List<Map<String, dynamic>> maps = await db.query('Items');
    return List.generate(maps.length, (index) {
      return Item.fromMap(maps[index]);
    });
  }

  Future<List<Item>> getItemsByType(String itemType) async {
    Database db = await database;
    List<Map<String, dynamic>> maps = await db.query(
      'Items',
      where: 'itemType = ?',
      whereArgs: [itemType],
    );
    return List.generate(maps.length, (index) {
      return Item.fromMap(maps[index]);
    });
  }

  Future<List<Item>> getItemsByID(int id) async {
    Database db = await database;
    List<Map<String, dynamic>> maps = await db.query(
      'Items',
      where: 'id = ?',
      whereArgs: [id],
    );
    return List.generate(maps.length, (index) {
      return Item.fromMap(maps[index]);
    });
  }

  /// Get a single item by ID
  /// Returns null if not found
  Future<Item?> getItemById(int id) async {
    Database db = await database;
    List<Map<String, dynamic>> maps = await db.query(
      'Items',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return Item.fromMap(maps.first);
  }

  /// Check if descendantId is a descendant of ancestorId
  /// Returns true if descendantId is in the subtree of ancestorId
  /// Prevents infinite loops by limiting depth to 1000 levels
  Future<bool> isDescendant({
    required int ancestorId,
    required int descendantId,
  }) async {
    Database db = await database;
    return _isDescendantInternal(db, ancestorId, descendantId);
  }

  /// Internal helper for checking descendants (transaction-safe)
  Future<bool> _isDescendantInternal(
    DatabaseExecutor db,
    int ancestorId,
    int descendantId,
  ) async {
    int currentId = descendantId;
    int hops = 0;
    const maxHops = 1000;

    while (hops < maxHops) {
      // Get parent of current item
      final maps = await db.query(
        'Items',
        columns: ['parentId'],
        where: 'id = ?',
        whereArgs: [currentId],
        limit: 1,
      );

      if (maps.isEmpty) return false; // Item not found

      final parentId = maps.first['parentId'] as int?;

      if (parentId == null) {
        // Reached root, not a descendant
        return false;
      }

      if (parentId == ancestorId) {
        // Found the ancestor in the parent chain
        return true;
      }

      // Move up the tree
      currentId = parentId;
      hops++;
    }

    // Exceeded max hops (likely a cycle)
    return false;
  }

  /// Get the next available position in a folder
  /// Returns max position + 1, or 0 if folder is empty
  Future<int> nextPositionInFolder(int? parentId) async {
    Database db = await database;
    return _nextPositionInFolderInternal(db, parentId);
  }

  /// Internal helper for calculating next position (transaction-safe)
  Future<int> _nextPositionInFolderInternal(
    DatabaseExecutor db,
    int? parentId,
  ) async {
    final result = await db.rawQuery(
      'SELECT MAX(itemPosition) as maxPos FROM Items WHERE parentId IS ?',
      [parentId],
    );

    final maxPos = result.first['maxPos'] as int?;
    return (maxPos ?? -1) + 1;
  }

  /// Normalize positions in a folder to sequential 0..n-1
  /// Orders by current itemPosition before renumbering
  Future<void> normalizePositions(int? parentId) async {
    Database db = await database;

    // Get all items in this folder ordered by position
    final items = await db.query(
      'Items',
      where: 'parentId IS ?',
      whereArgs: [parentId],
      orderBy: 'itemPosition ASC',
    );

    // Update each item with sequential position
    for (int i = 0; i < items.length; i++) {
      final itemId = items[i]['id'] as int;
      await db.update(
        'Items',
        {'itemPosition': i},
        where: 'id = ?',
        whereArgs: [itemId],
      );
    }
  }

  /// Move an item to a new parent folder
  /// Handles position calculation, legacy itemType updates, and validation
  Future<void> moveItem({
    required int itemId,
    required int? newParentId,
  }) async {
    Database db = await database;

    await db.transaction((txn) async {
      // Load the item to be moved
      final maps = await txn.query(
        'Items',
        where: 'id = ?',
        whereArgs: [itemId],
        limit: 1,
      );

      if (maps.isEmpty) return; // Item not found

      final item = Item.fromMap(maps.first);
      final oldParentId = item.parentId;

      // Check if already in target parent
      if (oldParentId == newParentId) return;

      // If moving a folder, prevent moving into itself or descendants
      if (item.isFolder) {
        // Can't move into itself
        if (newParentId == itemId) return;

        // Can't move into a descendant - use transaction object
        if (newParentId != null) {
          final isDesc = await _isDescendantInternal(txn, itemId, newParentId);
          if (isDesc) return;
        }
      }

      // Calculate new position (append to end of target folder) - use transaction object
      final newPos = await _nextPositionInFolderInternal(txn, newParentId);

      // Build update map
      final updateMap = <String, dynamic>{
        'parentId': newParentId,
        'itemPosition': newPos,
      };

      // Update legacy itemType for files (for backward compatibility)
      if (item.isFile && newParentId != null) {
        updateMap['itemType'] = ItemType.buildFileType(newParentId);
      }

      // Perform the move
      await txn.update(
        'Items',
        updateMap,
        where: 'id = ?',
        whereArgs: [itemId],
      );

      // Normalize positions in source folder to close gaps
      if (oldParentId != null || oldParentId != newParentId) {
        // Use transaction object for all queries
        final oldFolderItems = await txn.query(
          'Items',
          where: 'parentId IS ?',
          whereArgs: [oldParentId],
          orderBy: 'itemPosition ASC',
        );

        for (int i = 0; i < oldFolderItems.length; i++) {
          final id = oldFolderItems[i]['id'] as int;
          await txn.update(
            'Items',
            {'itemPosition': i},
            where: 'id = ?',
            whereArgs: [id],
          );
        }
      }
    });
  }

  /// Search items by name and type using case-insensitive LIKE query
  ///
  /// [query] - The search term to match against itemName
  /// [itemType] - The exact itemType to filter by (e.g., 'MainFolder' or 'File w?=1 p?=5')
  ///
  /// Returns list of items matching both criteria
  Future<List<Item>> searchByNameAndType(String query, String itemType) async {
    Database db = await database;

    // Use LIKE for case-insensitive search with wildcards
    List<Map<String, dynamic>> maps = await db.query(
      'Items',
      where: 'LOWER(itemName) LIKE ? AND itemType = ?',
      whereArgs: ['%${query.toLowerCase()}%', itemType],
    );

    return List.generate(maps.length, (index) {
      return Item.fromMap(maps[index]);
    });
  }

  /// Search all items by name (case-insensitive)
  ///
  /// [query] - The search term to match against itemName
  ///
  /// Returns list of all items matching the search term
  Future<List<Item>> searchByName(String query) async {
    Database db = await database;

    List<Map<String, dynamic>> maps = await db.query(
      'Items',
      where: 'LOWER(itemName) LIKE ?',
      whereArgs: ['%${query.toLowerCase()}%'],
    );

    return List.generate(maps.length, (index) {
      return Item.fromMap(maps[index]);
    });
  }

  /// Search items within a specific parent collection
  ///
  /// [query] - The search term to match against itemName
  /// [parentId] - The ID of the parent collection
  ///
  /// Returns list of files in the collection matching the search term
  Future<List<Item>> searchFilesInCollection(String query, int parentId) async {
    // Build the itemType for files in this collection
    final fileType = ItemType.buildFileType(parentId);
    return await searchByNameAndType(query, fileType);
  }

  /// Search only main folders/collections by name
  ///
  /// [query] - The search term to match against itemName
  ///
  /// Returns list of collections matching the search term
  Future<List<Item>> searchCollections(String query) async {
    return await searchByNameAndType(query, ItemType.mainFolder);
  }

  /// Get all root-level folders (parentId is null)
  Future<List<Item>> getRootFolders() async {
    Database db = await database;
    List<Map<String, dynamic>> maps = await db.query(
      'Items',
      where: 'type = ? AND parentId IS NULL',
      whereArgs: ['folder'],
    );

    // If no results with new schema, fall back to legacy
    if (maps.isEmpty) {
      maps = await db.query(
        'Items',
        where: 'itemType = ?',
        whereArgs: [ItemType.mainFolder],
      );
    }

    return List.generate(maps.length, (index) {
      return Item.fromMap(maps[index]);
    });
  }

  /// Get all items (folders and files) within a parent folder
  Future<List<Item>> getItemsInFolder(int parentId) async {
    Database db = await database;
    List<Map<String, dynamic>> maps = await db.query(
      'Items',
      where: 'parentId = ?',
      whereArgs: [parentId],
    );

    // If no results with new schema, fall back to legacy file type
    if (maps.isEmpty) {
      maps = await db.query(
        'Items',
        where: 'itemType = ?',
        whereArgs: [ItemType.buildFileType(parentId)],
      );
    }

    return List.generate(maps.length, (index) {
      return Item.fromMap(maps[index]);
    });
  }

  /// Get only subfolders within a parent folder
  Future<List<Item>> getSubfolders(int parentId) async {
    Database db = await database;
    List<Map<String, dynamic>> maps = await db.query(
      'Items',
      where: 'type = ? AND parentId = ?',
      whereArgs: ['folder', parentId],
    );

    return List.generate(maps.length, (index) {
      return Item.fromMap(maps[index]);
    });
  }

  /// Get only files within a parent folder
  Future<List<Item>> getFilesInFolder(int parentId) async {
    Database db = await database;
    List<Map<String, dynamic>> maps = await db.query(
      'Items',
      where: 'type = ? AND parentId = ?',
      whereArgs: ['file', parentId],
    );

    // If no results with new schema, fall back to legacy
    if (maps.isEmpty) {
      maps = await db.query(
        'Items',
        where: 'itemType = ?',
        whereArgs: [ItemType.buildFileType(parentId)],
      );
    }

    return List.generate(maps.length, (index) {
      return Item.fromMap(maps[index]);
    });
  }

  /// Delete a folder and all its contents recursively
  Future<int> deleteFolderRecursive(int folderId) async {
    Database db = await database;

    // Get all items in this folder
    final items = await getItemsInFolder(folderId);

    // Recursively delete subfolders
    for (var item in items) {
      if (item.isFolder && item.id != null) {
        await deleteFolderRecursive(item.id!);
      }
    }

    // Delete all items in this folder
    await db.delete('Items', where: 'parentId = ?', whereArgs: [folderId]);

    // Delete the folder itself
    return await db.delete('Items', where: 'id = ?', whereArgs: [folderId]);
  }

  // ========== TAG MANAGEMENT METHODS ==========

  /// Create a new tag
  Future<int> createTag(Tag tag) async {
    Database db = await database;
    return await db.insert('Tags', tag.toMap());
  }

  /// Get all tags
  Future<List<Tag>> getAllTags() async {
    Database db = await database;
    final maps = await db.query('Tags', orderBy: 'name ASC');
    return List.generate(maps.length, (index) => Tag.fromMap(maps[index]));
  }

  /// Get tag by ID
  Future<Tag?> getTagById(int id) async {
    Database db = await database;
    final maps = await db.query('Tags', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Tag.fromMap(maps.first);
  }

  /// Get tag by name
  Future<Tag?> getTagByName(String name) async {
    Database db = await database;
    final maps = await db.query('Tags', where: 'name = ?', whereArgs: [name]);
    if (maps.isEmpty) return null;
    return Tag.fromMap(maps.first);
  }

  /// Update a tag
  Future<int> updateTag(Tag tag) async {
    Database db = await database;
    return await db.update(
      'Tags',
      tag.toMap(),
      where: 'id = ?',
      whereArgs: [tag.id],
    );
  }

  /// Delete a tag
  Future<int> deleteTag(int tagId) async {
    Database db = await database;
    // ItemTags will be auto-deleted due to CASCADE
    return await db.delete('Tags', where: 'id = ?', whereArgs: [tagId]);
  }

  /// Add a tag to an item
  Future<int> addTagToItem(int itemId, int tagId) async {
    Database db = await database;
    return await db.insert('ItemTags', {
      'itemId': itemId,
      'tagId': tagId,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  /// Remove a tag from an item
  Future<int> removeTagFromItem(int itemId, int tagId) async {
    Database db = await database;
    return await db.delete(
      'ItemTags',
      where: 'itemId = ? AND tagId = ?',
      whereArgs: [itemId, tagId],
    );
  }

  /// Get all tags for a specific item
  Future<List<Tag>> getTagsForItem(int itemId) async {
    Database db = await database;
    final maps = await db.rawQuery(
      '''
      SELECT Tags.* FROM Tags
      INNER JOIN ItemTags ON Tags.id = ItemTags.tagId
      WHERE ItemTags.itemId = ?
      ORDER BY Tags.name ASC
    ''',
      [itemId],
    );
    return List.generate(maps.length, (index) => Tag.fromMap(maps[index]));
  }

  /// Get all items with a specific tag
  Future<List<Item>> getItemsByTag(int tagId) async {
    Database db = await database;
    final maps = await db.rawQuery(
      '''
      SELECT Items.* FROM Items
      INNER JOIN ItemTags ON Items.id = ItemTags.itemId
      WHERE ItemTags.tagId = ?
      ORDER BY Items.itemPosition ASC
    ''',
      [tagId],
    );
    return List.generate(maps.length, (index) => Item.fromMap(maps[index]));
  }

  /// Get all items with multiple tags (AND logic - must have all tags)
  Future<List<Item>> getItemsByMultipleTags(List<int> tagIds) async {
    if (tagIds.isEmpty) return [];

    Database db = await database;
    final placeholders = List.filled(tagIds.length, '?').join(',');
    final maps = await db.rawQuery(
      '''
      SELECT Items.* FROM Items
      WHERE Items.id IN (
        SELECT itemId FROM ItemTags
        WHERE tagId IN ($placeholders)
        GROUP BY itemId
        HAVING COUNT(DISTINCT tagId) = ?
      )
      ORDER BY Items.itemPosition ASC
    ''',
      [...tagIds, tagIds.length],
    );
    return List.generate(maps.length, (index) => Item.fromMap(maps[index]));
  }

  /// Get count of items for each tag
  Future<Map<int, int>> getTagCounts() async {
    Database db = await database;
    final maps = await db.rawQuery('''
      SELECT tagId, COUNT(*) as count
      FROM ItemTags
      GROUP BY tagId
    ''');

    final counts = <int, int>{};
    for (var map in maps) {
      counts[map['tagId'] as int] = map['count'] as int;
    }
    return counts;
  }

  /// Search tags by name
  Future<List<Tag>> searchTags(String query) async {
    Database db = await database;
    final maps = await db.query(
      'Tags',
      where: 'LOWER(name) LIKE ?',
      whereArgs: ['%${query.toLowerCase()}%'],
      orderBy: 'name ASC',
    );
    return List.generate(maps.length, (index) => Tag.fromMap(maps[index]));
  }

  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}

/// Constants for Item Types
class ItemType {
  /// Type for main folders/collections
  static const String mainFolder = 'MainFolder';

  /// Prefix for file items
  static const String filePrefix = 'File';

  /// Private constructor to prevent instantiation
  ItemType._();

  /// Build itemType string for a file with parent ID
  static String buildFileType(int parentId) {
    return 'File w?=1 p?=$parentId';
  }

  /// Check if itemType represents a main folder
  static bool isMainFolder(String itemType) {
    return itemType == mainFolder;
  }

  /// Check if itemType represents a file
  static bool isFile(String itemType) {
    return itemType.startsWith(filePrefix);
  }

  /// Extract parent ID from file itemType string
  /// Returns null if not a file type or parsing fails
  static int? extractParentId(String itemType) {
    if (!isFile(itemType)) return null;

    // Parse "File w?=1 p?={id}" format
    final regex = RegExp(r'p\?=(\d+)');
    final match = regex.firstMatch(itemType);

    if (match != null && match.groupCount >= 1) {
      return int.tryParse(match.group(1)!);
    }

    return null;
  }
}

class Item {
  int? id;
  String itemName;
  String itemType; // Legacy field - kept for backward compatibility
  String? itemPath;
  int pos;
  String? type; // New: 'folder' or 'file'
  int? parentId; // New: null for root folders, ID for nested items

  Item({
    this.id,
    required this.itemName,
    required this.itemType,
    this.itemPath,
    required this.pos,
    this.type,
    this.parentId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'itemName': itemName,
      'itemType': itemType,
      'itemPath': itemPath,
      'itemPosition': pos,
      'type': type,
      'parentId': parentId,
    };
  }

  factory Item.fromMap(Map<String, dynamic> map) {
    return Item(
      id: map['id'],
      itemName: map['itemName'],
      itemType: map['itemType'],
      itemPath: map['itemPath'],
      pos: map['itemPosition'],
      type: map['type'],
      parentId: map['parentId'],
    );
  }

  Item update({
    String? itemName,
    String? itemType,
    String? itemPath,
    int? itemPosition,
    String? type,
    int? parentId,
  }) {
    return Item(
      id: id,
      itemName: itemName ?? this.itemName,
      itemType: itemType ?? this.itemType,
      itemPath: itemPath ?? this.itemPath,
      pos: itemPosition ?? pos,
      type: type ?? this.type,
      parentId: parentId ?? this.parentId,
    );
  }

  /// Check if this item is a folder
  bool get isFolder => type == 'folder' || ItemType.isMainFolder(itemType);

  /// Check if this item is a file
  bool get isFile => type == 'file' || ItemType.isFile(itemType);

  /// Check if this is a root-level folder
  bool get isRootFolder => isFolder && parentId == null;

  /// Check if this is a nested folder
  bool get isNestedFolder => isFolder && parentId != null;
}

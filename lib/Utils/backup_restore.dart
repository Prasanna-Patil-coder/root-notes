import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:path_provider/path_provider.dart';

import '../DataBase/db_helper.dart';
import '../DataBase/item.dart';
import '../DataBase/tag.dart';
import 'app_logger.dart';

/// Utility class for backing up and restoring the database
class BackupRestore {
  static final BackupRestore _instance = BackupRestore._internal();
  factory BackupRestore() => _instance;
  BackupRestore._internal();

  final DatabaseHelper _db = DatabaseHelper();

  /// Create a backup of the database as a JSON file in a ZIP archive
  /// Returns the path to the created backup file
  Future<String> createBackup() async {
    try {
      AppLogger.info('Starting database backup');

      // Get all data from database
      final items = await _db.getAllItems();
      final tags = await _db.getAllTags();

      // Get tag associations for all items
      final Map<int, List<int>> itemTagsMap = {};
      for (var item in items) {
        if (item.id != null) {
          final itemTags = await _db.getTagsForItem(item.id!);
          itemTagsMap[item.id!] = itemTags.map((tag) => tag.id!).toList();
        }
      }

      // Create backup data structure
      final backupData = {
        'version': 1,
        'timestamp': DateTime.now().toIso8601String(),
        'items': items.map((item) => item.toMap()).toList(),
        'tags': tags.map((tag) => tag.toMap()).toList(),
        'itemTags': itemTagsMap.map(
          (key, value) => MapEntry(key.toString(), value),
        ),
        'metadata': {
          'itemCount': items.length,
          'tagCount': tags.length,
          'appVersion': '1.0.0',
        },
      };

      // Convert to JSON
      final jsonString = const JsonEncoder.withIndent('  ').convert(backupData);

      // Create backup directory
      final backupDir = await _getBackupDirectory();
      final timestamp = DateTime.now()
          .toIso8601String()
          .replaceAll(':', '-')
          .split('.')[0];
      final backupFileName = 'root_notes_backup_$timestamp';

      // Write JSON to temporary file
      final jsonFile = File('${backupDir.path}/$backupFileName.json');
      await jsonFile.writeAsString(jsonString);

      // Create ZIP archive
      final encoder = ZipFileEncoder();
      final zipPath = '${backupDir.path}/$backupFileName.zip';
      encoder.create(zipPath);
      encoder.addFile(jsonFile);
      encoder.close();

      // Delete temporary JSON file
      await jsonFile.delete();

      AppLogger.info('Backup created successfully: $zipPath');
      return zipPath;
    } catch (e, stackTrace) {
      AppLogger.error(
        'Failed to create backup',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Restore database from a backup file
  /// Returns true if successful, false otherwise
  Future<bool> restoreFromBackup(String backupPath) async {
    try {
      AppLogger.info('Starting database restore from: $backupPath');

      final backupFile = File(backupPath);
      if (!await backupFile.exists()) {
        AppLogger.error('Backup file not found');
        return false;
      }

      // Extract ZIP file
      final bytes = await backupFile.readAsBytes();
      final archive = ZipDecoder().decodeBytes(bytes);

      // Find JSON file in archive
      ArchiveFile? jsonArchiveFile;
      for (var file in archive) {
        if (file.name.endsWith('.json')) {
          jsonArchiveFile = file;
          break;
        }
      }

      if (jsonArchiveFile == null) {
        AppLogger.error('No JSON file found in backup');
        return false;
      }

      // Read JSON content
      final jsonString = utf8.decode(jsonArchiveFile.content as List<int>);
      final backupData = json.decode(jsonString) as Map<String, dynamic>;

      // Validate backup data
      if (!_validateBackupData(backupData)) {
        AppLogger.error('Invalid backup data structure');
        return false;
      }

      // Clear existing database
      await _clearDatabase();

      // Restore items
      final items = (backupData['items'] as List)
          .map((itemMap) => Item.fromMap(itemMap))
          .toList();
      for (var item in items) {
        await _db.insertItem(item);
      }

      // Restore tags
      if (backupData.containsKey('tags')) {
        final tags = (backupData['tags'] as List)
            .map((tagMap) => Tag.fromMap(tagMap))
            .toList();
        for (var tag in tags) {
          await _db.createTag(tag);
        }
      }

      // Restore item-tag associations
      if (backupData.containsKey('itemTags')) {
        final itemTagsMap = backupData['itemTags'] as Map<String, dynamic>;
        for (var entry in itemTagsMap.entries) {
          final itemId = int.parse(entry.key);
          final tagIds = (entry.value as List).cast<int>();
          for (var tagId in tagIds) {
            await _db.addTagToItem(itemId, tagId);
          }
        }
      }

      AppLogger.info('Database restored successfully');
      return true;
    } catch (e, stackTrace) {
      AppLogger.error(
        'Failed to restore backup',
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  /// Get list of available backup files
  Future<List<File>> getAvailableBackups() async {
    try {
      final backupDir = await _getBackupDirectory();
      if (!await backupDir.exists()) {
        return [];
      }

      final files = backupDir
          .listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('.zip'))
          .toList();

      // Sort by modification date (newest first)
      files.sort(
        (a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()),
      );

      return files;
    } catch (e) {
      AppLogger.error('Failed to get backup list', error: e);
      return [];
    }
  }

  /// Delete a backup file
  Future<bool> deleteBackup(String backupPath) async {
    try {
      final file = File(backupPath);
      if (await file.exists()) {
        await file.delete();
        AppLogger.info('Backup deleted: $backupPath');
        return true;
      }
      return false;
    } catch (e) {
      AppLogger.error('Failed to delete backup', error: e);
      return false;
    }
  }

  /// Get the backup directory
  Future<Directory> _getBackupDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    final backupDir = Directory('${appDir.path}/backups');
    if (!await backupDir.exists()) {
      await backupDir.create(recursive: true);
    }
    return backupDir;
  }

  /// Validate backup data structure
  bool _validateBackupData(Map<String, dynamic> data) {
    if (!data.containsKey('version') || !data.containsKey('items')) {
      return false;
    }

    // Check if items is a list
    if (data['items'] is! List) {
      return false;
    }

    return true;
  }

  /// Clear all data from the database
  Future<void> _clearDatabase() async {
    AppLogger.warning('Clearing all database data');

    // Get all items and delete them
    final items = await _db.getAllItems();
    for (var item in items) {
      if (item.id != null) {
        await _db.deleteFileItem(item.itemName);
      }
    }

    // Get all tags and delete them
    final tags = await _db.getAllTags();
    for (var tag in tags) {
      if (tag.id != null) {
        await _db.deleteTag(tag.id!);
      }
    }
  }

  /// Get backup file info
  Future<Map<String, dynamic>?> getBackupInfo(String backupPath) async {
    try {
      final backupFile = File(backupPath);
      if (!await backupFile.exists()) {
        return null;
      }

      // Extract ZIP file
      final bytes = await backupFile.readAsBytes();
      final archive = ZipDecoder().decodeBytes(bytes);

      // Find JSON file in archive
      ArchiveFile? jsonArchiveFile;
      for (var file in archive) {
        if (file.name.endsWith('.json')) {
          jsonArchiveFile = file;
          break;
        }
      }

      if (jsonArchiveFile == null) {
        return null;
      }

      // Read JSON content
      final jsonString = utf8.decode(jsonArchiveFile.content as List<int>);
      final backupData = json.decode(jsonString) as Map<String, dynamic>;

      return {
        'timestamp': backupData['timestamp'],
        'itemCount':
            backupData['metadata']?['itemCount'] ??
            (backupData['items'] as List).length,
        'tagCount': backupData['metadata']?['tagCount'] ?? 0,
        'version': backupData['version'],
        'fileSize': await backupFile.length(),
      };
    } catch (e) {
      AppLogger.error('Failed to get backup info', error: e);
      return null;
    }
  }

  /// Get total size of all backups
  Future<int> getTotalBackupSize() async {
    try {
      final backups = await getAvailableBackups();
      int totalSize = 0;
      for (var backup in backups) {
        totalSize += await backup.length();
      }
      return totalSize;
    } catch (e) {
      AppLogger.error('Failed to get total backup size', error: e);
      return 0;
    }
  }

  /// Format file size for display
  static String formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

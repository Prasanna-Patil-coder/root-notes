import 'dart:io';

import 'package:permission_handler/permission_handler.dart';
import 'package:root_notes/DataBase/item.dart';
import 'package:root_notes/Utils/app_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../DataBase/db_helper.dart';

class FileOperations {
  Future<bool> copyAllContentSeparate() async {
    AppLogger.userAction('Copy all content');
    var status = await Permission.manageExternalStorage.status;

    if (status != PermissionStatus.granted) {
      status = await Permission.manageExternalStorage.request();
      if (status != PermissionStatus.granted) {
        AppLogger.warning('Storage permission denied for copy operation');
        return false;
      }
    }

    try {
      List<Item> raw = await DatabaseHelper().getAllItems();
      List<Item> items = raw.where((item) => item.itemPath != null).toList();
      AppLogger.info('Starting copy of ${items.length} files');

      int successCount = 0;
      int failCount = 0;

      for (Item item in items) {
        try {
          List<Item> add = await DatabaseHelper().getItemsByID(
            int.parse(item.itemType.split("p?=").last),
          );
          await copyFile(
            item.itemPath!,
            add.first.itemName,
            "${item.itemName}.${item.itemPath?.split(".").last}",
          );
          successCount++;
        } catch (e) {
          AppLogger.error('Failed to copy item: ${item.itemName}', error: e);
          failCount++;
        }
      }

      AppLogger.info(
        'Copy operation completed: $successCount succeeded, $failCount failed',
      );
      return failCount == 0;
    } catch (e, stackTrace) {
      AppLogger.error(
        'Copy operation failed',
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  Future<bool> moveAllContentSeparate() async {
    AppLogger.userAction('Move all content');
    var status = await Permission.manageExternalStorage.status;

    if (status != PermissionStatus.granted) {
      status = await Permission.manageExternalStorage.request();
      if (status != PermissionStatus.granted) {
        AppLogger.warning('Storage permission denied for move operation');
        return false;
      }
    }

    try {
      List<Item> raw = await DatabaseHelper().getAllItems();
      List<Item> items = raw.where((item) => item.itemPath != null).toList();
      AppLogger.info('Starting move of ${items.length} files');

      int successCount = 0;
      int failCount = 0;

      for (Item item in items) {
        try {
          List<Item> add = await DatabaseHelper().getItemsByID(
            int.parse(item.itemType.split("p?=").last),
          );
          await moveFile(
            item.itemPath!,
            add.first.itemName,
            "${item.itemName}.${item.itemPath?.split(".").last}",
          );
          successCount++;
        } catch (e) {
          AppLogger.error('Failed to move item: ${item.itemName}', error: e);
          failCount++;
        }
      }

      AppLogger.info(
        'Move operation completed: $successCount succeeded, $failCount failed',
      );
      return failCount == 0;
    } catch (e, stackTrace) {
      AppLogger.error(
        'Move operation failed',
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  Future<void> moveFile(
    String sourcePath,
    String additionalPath,
    String destination,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final exportRoot = prefs.getString('export_root') ?? '/storage/emulated/0/Easy Notes';
      
      File sourceFile = File(sourcePath);

      // Check if source exists
      if (!await sourceFile.exists()) {
        AppLogger.warning('Source file not found: $sourcePath');
        throw FileSystemException('Source file not found', sourcePath);
      }

      File destinationFile = File(
        "$exportRoot/$additionalPath/$destination",
      );

      await destinationFile.parent.create(recursive: true);

      // Try rename first (faster if same volume)
      try {
        await sourceFile.rename(destinationFile.path);
        AppLogger.fileOperation(
          'Move (rename)',
          destinationFile.path,
          success: true,
        );
      } catch (e) {
        // If rename fails (cross-volume), copy then delete
        AppLogger.debug('Rename failed, using copy+delete method');
        List<int> content = await sourceFile.readAsBytes();
        await destinationFile.writeAsBytes(content);
        await sourceFile.delete();
        AppLogger.fileOperation(
          'Move (copy+delete)',
          destinationFile.path,
          success: true,
        );
      }
    } catch (e) {
      AppLogger.error('Error moving file: $sourcePath', error: e);
      rethrow;
    }
  }

  Future<void> copyFile(
    String sourcePath,
    String additionalPath,
    String destination,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final exportRoot = prefs.getString('export_root') ?? '/storage/emulated/0/Easy Notes';
      
      File sourceFile = File(sourcePath);

      // Check if source exists
      if (!await sourceFile.exists()) {
        AppLogger.warning('Source file not found: $sourcePath');
        throw FileSystemException('Source file not found', sourcePath);
      }

      File destinationFile = File(
        "$exportRoot/$additionalPath/$destination",
      );

      await destinationFile.parent.create(recursive: true);

      List<int> content = await sourceFile.readAsBytes();
      await destinationFile.writeAsBytes(content);

      AppLogger.fileOperation('Copy', destinationFile.path, success: true);
    } catch (e) {
      AppLogger.error('Error copying file: $sourcePath', error: e);
      rethrow;
    }
  }
}

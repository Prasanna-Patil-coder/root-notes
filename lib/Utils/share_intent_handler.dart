import 'dart:io';

import 'package:file_share_intent/file_share_intent.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import '../DataBase/db_helper.dart';
import '../DataBase/item.dart';
import 'app_logger.dart';

/// Utility class for handling shared intents (files shared to the app)
class ShareIntentHandler {
  static final ShareIntentHandler _instance = ShareIntentHandler._internal();
  factory ShareIntentHandler() => _instance;
  ShareIntentHandler._internal();

  final DatabaseHelper _db = DatabaseHelper();

  /// Initialize share intent listeners
  /// Returns a stream of shared media files
  Stream<List<SharedMediaFile>> getSharedMediaStream() {
    return FileShareIntent.instance.getMediaStream();
  }

  /// Get initial shared media (when app was opened via share)
  Future<List<SharedMediaFile>> getInitialSharedMedia() async {
    return FileShareIntent.instance.getInitialMedia();
  }

  /// Reset the initial shared media
  void resetInitialSharedMedia() {
    FileShareIntent.instance.reset();
  }

  /// Process shared files and show collection selector dialog
  Future<void> handleSharedFiles(
    BuildContext context,
    List<SharedMediaFile> sharedFiles,
  ) async {
    if (sharedFiles.isEmpty) return;

    AppLogger.info('Handling ${sharedFiles.length} shared file(s)');

    // Filter for valid file paths
    final validFiles = sharedFiles
        .where((file) => file.path.isNotEmpty)
        .toList();

    if (validFiles.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No valid files to import'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    // Show collection selector dialog
    final selectedCollection = await _showCollectionSelector(context);

    if (selectedCollection == null) {
      AppLogger.info('User cancelled file import');
      return;
    }

    // Import files to selected collection
    if (context.mounted) {
      await _importFilesToCollection(context, validFiles, selectedCollection);
    }
  }

  /// Show dialog to select a collection
  Future<Item?> _showCollectionSelector(BuildContext context) async {
    // Get all root folders
    final folders = await _db.getRootFolders();

    if (!context.mounted) return null;

    if (folders.isEmpty) {
      // No collections yet, show error
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please create a collection first'),
          backgroundColor: Colors.orange,
        ),
      );
      return null;
    }

    return await showDialog<Item>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Collection'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: folders.length,
            itemBuilder: (context, index) {
              final folder = folders[index];
              return ListTile(
                leading: const Icon(Icons.folder, color: Colors.amber),
                title: Text(folder.itemName),
                onTap: () => Navigator.pop(context, folder),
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
  }

  /// Import files to a collection
  Future<void> _importFilesToCollection(
    BuildContext context,
    List<SharedMediaFile> files,
    Item collection,
  ) async {
    if (collection.id == null) return;

    int successCount = 0;
    int errorCount = 0;

    // Show progress dialog
    if (context.mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          content: Row(
            children: [
              const CircularProgressIndicator(),
              const SizedBox(width: 16),
              Text('Importing ${files.length} file(s)...'),
            ],
          ),
        ),
      );
    }

    try {
      for (var sharedFile in files) {
        try {
          final originalFile = File(sharedFile.path);

          // Check if file exists
          if (!await originalFile.exists()) {
            AppLogger.warning('Shared file does not exist: ${sharedFile.path}');
            errorCount++;
            continue;
          }

          // Copy file to app's documents directory
          final copiedFile = await _copyFileToAppDirectory(originalFile);

          // Get file name
          final fileName = path.basenameWithoutExtension(copiedFile.path);

          // Get current item count in collection
          final existingItems = await _db.getItemsInFolder(collection.id!);

          // Create new item
          final newItem = Item(
            itemName: fileName,
            itemType: ItemType.buildFileType(collection.id!),
            itemPath: copiedFile.path,
            pos: existingItems.length,
            type: 'file',
            parentId: collection.id,
          );

          await _db.insertItem(newItem);
          successCount++;

          AppLogger.info('Imported file: $fileName to ${collection.itemName}');
        } catch (e) {
          AppLogger.error(
            'Failed to import file: ${sharedFile.path}',
            error: e,
          );
          errorCount++;
        }
      }
    } finally {
      // Close progress dialog
      if (context.mounted) {
        Navigator.pop(context);
      }
    }

    // Show result
    if (context.mounted) {
      final message = successCount > 0
          ? 'Imported $successCount file(s) to ${collection.itemName}'
          : 'Failed to import files';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: successCount > 0 ? Colors.green : Colors.red,
          action: errorCount > 0
              ? SnackBarAction(
                  label: '$errorCount failed',
                  textColor: Colors.white,
                  onPressed: () {},
                )
              : null,
        ),
      );
    }
  }

  /// Copy file to app's documents directory
  Future<File> _copyFileToAppDirectory(File sourceFile) async {
    final appDir = await getApplicationDocumentsDirectory();
    final importDir = Directory('${appDir.path}/imported_files');

    if (!await importDir.exists()) {
      await importDir.create(recursive: true);
    }

    final fileName = path.basename(sourceFile.path);
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final newFileName = '${timestamp}_$fileName';
    final destinationPath = '${importDir.path}/$newFileName';

    return await sourceFile.copy(destinationPath);
  }

  /// Check if a file is a PDF
  bool isPdfFile(String filePath) {
    final extension = path.extension(filePath).toLowerCase();
    return extension == '.pdf';
  }

  /// Get file type description
  String getFileTypeDescription(String filePath) {
    final extension = path.extension(filePath).toLowerCase();
    switch (extension) {
      case '.pdf':
        return 'PDF Document';
      case '.txt':
        return 'Text File';
      case '.doc':
      case '.docx':
        return 'Word Document';
      case '.jpg':
      case '.jpeg':
      case '.png':
        return 'Image File';
      default:
        return 'File';
    }
  }
}

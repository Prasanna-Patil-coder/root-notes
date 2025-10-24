import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../Utils/app_logger.dart';
import '../Utils/path_utils.dart';
import '../Utils/permission_handler.dart';

class PickFile {
  List<String> nonUnPaths = [];
  final AppPermissionHandler _permissionHandler = AppPermissionHandler();
  final PathUtils _pathUtils = PathUtils();

  Future<String> pickFile(BuildContext context) async {
    cleanCache();

    // Use centralized permission handler
    final hasPermission = await _permissionHandler.checkAndRequestPermission(
      context,
      'File Picker',
    );

    if (!hasPermission) {
      return 'Permission denied';
    }

    FilePickerResult? result = await FilePicker.platform.pickFiles();
    String filePath = '';
    if (result != null) {
      filePath = result.files.single.path!;

      // Validate and normalize the path
      final validation = await _pathUtils.validatePath(filePath);
      if (!validation.isValid) {
        AppLogger.error('Invalid file path: ${validation.errorMessage}');
        return 'Invalid file: ${validation.errorMessage}';
      }

      filePath = validation.normalizedPath!;
    }
    return await makedir(filePath.split("/").last);
  }

  Future<String> searchForFile(String file) async {
    for (var path in nonUnPaths) {
      if (path.endsWith(file)) {
        file = path;
        return file;
      }
    }
    return file;
  }

  Future<void> buildFile() async {
    try {
      String directoryPath = "/storage/emulated/0/";

      List<FileSystemEntity> mainFiles = Directory(
        directoryPath,
      ).listSync(recursive: false);

      for (FileSystemEntity file in mainFiles) {
        if (file is! Directory) {
          continue;
        }

        if (file.path.startsWith("/storage/emulated/0/Android")) {
          List<FileSystemEntity> unMainPath = Directory(
            '/storage/emulated/0/Android/media',
          ).listSync(recursive: true);
          for (var path in unMainPath) {
            nonUnPaths.add(path.path);
          }
        } else {
          List<FileSystemEntity> subMainPath = Directory(
            file.path,
          ).listSync(recursive: true);
          for (var files in subMainPath) {
            nonUnPaths.add(files.path);
          }
        }
      }

      // List<String> pdfFiles = nonUnPaths.where((fileName) => fileName.endsWith('.pdf')).toList();
    } catch (e) {
      AppLogger.error('Error searching for file', error: e);
    }
  }

  Future<String> makedir(dynamic file) async {
    bool isDone = false;
    List<FileSystemEntity> media = Directory(
      '/storage/emulated/0/Android/media',
    ).listSync(recursive: true);
    for (var path in media) {
      if (path.path.endsWith(file)) {
        file = path.path;
        isDone = true;
        break;
      }
    }

    if (isDone) {
      return file;
    }

    List<FileSystemEntity> download = Directory(
      "/storage/emulated/0/Download",
    ).listSync(recursive: true);
    for (var path in download) {
      if (path.path.endsWith(file)) {
        file = path.path;
        isDone = true;
        break;
      }
    }

    if (isDone) return file;

    List<FileSystemEntity> document = Directory(
      (await getApplicationDocumentsDirectory()).path,
    ).listSync(recursive: true);
    for (var path in document) {
      if (path.path.endsWith(file)) {
        file = path.path;
        isDone = true;
        break;
      }
    }

    return file;
  }

  Future<void> cleanCache() async {
    var cachePath = await getApplicationCacheDirectory();
    try {
      Directory("${cachePath.path}/file_picker").deleteSync(recursive: true);
      AppLogger.info('Cache cleaned: ${cachePath.path}');
    } catch (e) {
      AppLogger.error('Error cleaning cache', error: e);
    }
  }
}

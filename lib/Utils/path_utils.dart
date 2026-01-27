import 'dart:io';

import 'package:path/path.dart' as path;

import 'app_logger.dart';

/// Utility class for robust path handling and validation
class PathUtils {
  static final PathUtils _instance = PathUtils._internal();
  factory PathUtils() => _instance;
  PathUtils._internal();

  /// Characters not allowed in filenames across platforms
  static const List<String> _illegalChars = [
    '<', '>', ':', '"', '/', '\\', '|', '?', '*',
    '\x00', // null character
  ];

  /// Normalize a file path
  String normalizePath(String filePath) {
    try {
      // Normalize path separators
      String normalized = path.normalize(filePath);

      // Convert to absolute if possible
      if (!path.isAbsolute(normalized)) {
        try {
          normalized = path.absolute(normalized);
        } catch (e) {
          AppLogger.warning('Could not convert to absolute path: $filePath');
        }
      }

      return normalized;
    } catch (e) {
      AppLogger.error('Error normalizing path', error: e);
      return filePath;
    }
  }

  /// Sanitize filename by removing illegal characters
  String sanitizeFileName(String fileName) {
    if (fileName.isEmpty) return 'unnamed';

    String sanitized = fileName;

    // Remove illegal characters
    for (var char in _illegalChars) {
      sanitized = sanitized.replaceAll(char, '_');
    }

    // Remove leading/trailing dots and spaces
    sanitized = sanitized.trim();
    sanitized = sanitized.replaceAll(RegExp(r'^\.+'), '');
    sanitized = sanitized.replaceAll(RegExp(r'\.+$'), '');

    // Ensure filename is not empty after sanitization
    if (sanitized.isEmpty) {
      sanitized = 'unnamed';
    }

    // Limit filename length (255 bytes is common limit)
    if (sanitized.length > 200) {
      final extension = path.extension(sanitized);
      final nameWithoutExt = path.basenameWithoutExtension(sanitized);
      sanitized =
          '${nameWithoutExt.substring(0, 200 - extension.length)}$extension';
    }

    return sanitized;
  }

  /// Check if file exists at the given path
  Future<bool> fileExists(String filePath) async {
    try {
      final file = File(filePath);
      return await file.exists();
    } catch (e) {
      AppLogger.error('Error checking file existence', error: e);
      return false;
    }
  }

  /// Check if directory exists at the given path
  Future<bool> directoryExists(String dirPath) async {
    try {
      final dir = Directory(dirPath);
      return await dir.exists();
    } catch (e) {
      AppLogger.error('Error checking directory existence', error: e);
      return false;
    }
  }

  /// Validate path and check existence
  Future<PathValidationResult> validatePath(String filePath) async {
    // Check if path is empty
    if (filePath.isEmpty) {
      return PathValidationResult(
        isValid: false,
        errorMessage: 'Path is empty',
      );
    }

    // Normalize path
    final normalized = normalizePath(filePath);

    // Check if file exists
    final exists = await fileExists(normalized);

    if (!exists) {
      return PathValidationResult(
        isValid: false,
        errorMessage: 'File does not exist',
        normalizedPath: normalized,
      );
    }

    return PathValidationResult(isValid: true, normalizedPath: normalized);
  }

  /// Create a safe destination path
  Future<String> createSafeDestinationPath(
    String directory,
    String fileName,
  ) async {
    // Sanitize filename
    final safeFileName = sanitizeFileName(fileName);

    // Normalize directory path
    final normalizedDir = normalizePath(directory);

    // Combine paths
    String destinationPath = path.join(normalizedDir, safeFileName);

    // Handle file conflicts by adding number suffix
    if (await fileExists(destinationPath)) {
      final extension = path.extension(safeFileName);
      final nameWithoutExt = path.basenameWithoutExtension(safeFileName);

      int counter = 1;
      do {
        final newFileName = '$nameWithoutExt($counter)$extension';
        destinationPath = path.join(normalizedDir, newFileName);
        counter++;
      } while (await fileExists(destinationPath) && counter < 1000);
    }

    return destinationPath;
  }

  /// Validate and normalize multiple paths
  Future<List<PathValidationResult>> validatePaths(
    List<String> filePaths,
  ) async {
    final results = <PathValidationResult>[];

    for (var filePath in filePaths) {
      final result = await validatePath(filePath);
      results.add(result);
    }

    return results;
  }

  /// Get file extension safely
  String getFileExtension(String filePath) {
    try {
      return path.extension(filePath).toLowerCase();
    } catch (e) {
      AppLogger.warning('Error getting file extension: $filePath');
      return '';
    }
  }

  /// Check if filename contains illegal characters
  bool hasIllegalCharacters(String fileName) {
    for (var char in _illegalChars) {
      if (fileName.contains(char)) {
        return true;
      }
    }
    return false;
  }

  /// Get parent directory path
  String getParentDirectory(String filePath) {
    try {
      return path.dirname(filePath);
    } catch (e) {
      AppLogger.error('Error getting parent directory', error: e);
      return '';
    }
  }

  /// Ensure directory exists, create if not
  Future<bool> ensureDirectoryExists(String dirPath) async {
    try {
      final dir = Directory(dirPath);
      if (!await dir.exists()) {
        await dir.create(recursive: true);
        AppLogger.info('Created directory: $dirPath');
      }
      return true;
    } catch (e) {
      AppLogger.error('Failed to create directory', error: e);
      return false;
    }
  }

  /// Get readable file size
  String getReadableFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  /// Batch validate files and return summary
  Future<PathValidationSummary> validatePathsBatch(
    List<String> filePaths,
  ) async {
    int validCount = 0;
    int invalidCount = 0;
    int missingCount = 0;
    final List<String> validPaths = [];
    final List<String> invalidPaths = [];

    for (var filePath in filePaths) {
      final result = await validatePath(filePath);

      if (result.isValid) {
        validCount++;
        validPaths.add(result.normalizedPath!);
      } else {
        invalidCount++;
        invalidPaths.add(filePath);

        if (result.errorMessage == 'File does not exist') {
          missingCount++;
        }
      }
    }

    return PathValidationSummary(
      totalCount: filePaths.length,
      validCount: validCount,
      invalidCount: invalidCount,
      missingCount: missingCount,
      validPaths: validPaths,
      invalidPaths: invalidPaths,
    );
  }
}

/// Result of path validation
class PathValidationResult {
  final bool isValid;
  final String? errorMessage;
  final String? normalizedPath;

  PathValidationResult({
    required this.isValid,
    this.errorMessage,
    this.normalizedPath,
  });
}

/// Summary of batch path validation
class PathValidationSummary {
  final int totalCount;
  final int validCount;
  final int invalidCount;
  final int missingCount;
  final List<String> validPaths;
  final List<String> invalidPaths;

  PathValidationSummary({
    required this.totalCount,
    required this.validCount,
    required this.invalidCount,
    required this.missingCount,
    required this.validPaths,
    required this.invalidPaths,
  });

  bool get hasInvalid => invalidCount > 0;
  bool get hasMissing => missingCount > 0;
  String get summary =>
      'Total: $totalCount, Valid: $validCount, Invalid: $invalidCount, Missing: $missingCount';
}

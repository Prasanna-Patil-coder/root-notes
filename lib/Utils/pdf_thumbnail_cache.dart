import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfx/pdfx.dart';

import 'app_logger.dart';

/// Utility class for generating and caching PDF thumbnails
class PdfThumbnailCache {
  // Singleton pattern
  static final PdfThumbnailCache _instance = PdfThumbnailCache._internal();
  factory PdfThumbnailCache() => _instance;
  PdfThumbnailCache._internal();

  // In-memory cache for quick access
  final Map<String, Uint8List> _memoryCache = {};

  // Maximum memory cache size (in number of thumbnails)
  static const int _maxMemoryCacheSize = 50;

  /// Get cache directory for thumbnails
  Future<Directory> _getCacheDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    final cacheDir = Directory('${appDir.path}/thumbnails');
    if (!await cacheDir.exists()) {
      await cacheDir.create(recursive: true);
    }
    return cacheDir;
  }

  /// Generate cache key from file path
  String _getCacheKey(String filePath) {
    return filePath.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_');
  }

  /// Get cached thumbnail file path
  Future<File> _getCachedFile(String filePath) async {
    final cacheDir = await _getCacheDirectory();
    final cacheKey = _getCacheKey(filePath);
    return File('${cacheDir.path}/$cacheKey.png');
  }

  /// Generate thumbnail from PDF file
  Future<Uint8List?> _generateThumbnail(String pdfPath) async {
    try {
      AppLogger.info(
        'Generating PDF thumbnail for: $pdfPath',
        tag: 'Thumbnail',
      );

      // Open PDF document
      final document = await PdfDocument.openFile(pdfPath);

      // Get first page
      final page = await document.getPage(1);

      // Render page as image (300x400 thumbnail)
      final pageImage = await page.render(
        width: page.width * 2, // 2x for better quality
        height: page.height * 2,
        format: PdfPageImageFormat.png,
      );

      // Clean up
      await page.close();
      await document.close();

      if (pageImage != null) {
        AppLogger.info('Thumbnail generated successfully');
        return pageImage.bytes;
      }

      return null;
    } catch (e) {
      AppLogger.error('Failed to generate thumbnail', error: e);
      return null;
    }
  }

  /// Get thumbnail for PDF file (with caching)
  Future<Uint8List?> getThumbnail(String pdfPath) async {
    // Check memory cache first
    if (_memoryCache.containsKey(pdfPath)) {
      AppLogger.debug('Thumbnail loaded from memory cache');
      return _memoryCache[pdfPath];
    }

    // Check disk cache
    final cachedFile = await _getCachedFile(pdfPath);
    if (await cachedFile.exists()) {
      try {
        final bytes = await cachedFile.readAsBytes();
        _addToMemoryCache(pdfPath, bytes);
        AppLogger.debug('Thumbnail loaded from disk cache');
        return bytes;
      } catch (e) {
        AppLogger.warning('Failed to read cached thumbnail: $e');
      }
    }

    // Generate new thumbnail
    final thumbnail = await _generateThumbnail(pdfPath);
    if (thumbnail != null) {
      // Save to disk cache
      try {
        await cachedFile.writeAsBytes(thumbnail);
        AppLogger.debug('Thumbnail saved to disk cache');
      } catch (e) {
        AppLogger.warning('Failed to save thumbnail to disk: $e');
      }

      // Add to memory cache
      _addToMemoryCache(pdfPath, thumbnail);
    }

    return thumbnail;
  }

  /// Add thumbnail to memory cache with size limit
  void _addToMemoryCache(String key, Uint8List data) {
    // Remove oldest entry if cache is full
    if (_memoryCache.length >= _maxMemoryCacheSize) {
      final firstKey = _memoryCache.keys.first;
      _memoryCache.remove(firstKey);
    }
    _memoryCache[key] = data;
  }

  /// Clear all caches
  Future<void> clearCache() async {
    AppLogger.info('Clearing PDF thumbnail cache');

    // Clear memory cache
    _memoryCache.clear();

    // Clear disk cache
    try {
      final cacheDir = await _getCacheDirectory();
      if (await cacheDir.exists()) {
        await cacheDir.delete(recursive: true);
        await cacheDir.create(recursive: true);
      }
      AppLogger.info('Cache cleared successfully');
    } catch (e) {
      AppLogger.error('Failed to clear disk cache', error: e);
    }
  }

  /// Get cache size (number of cached thumbnails on disk)
  Future<int> getCacheSize() async {
    try {
      final cacheDir = await _getCacheDirectory();
      if (await cacheDir.exists()) {
        final files = cacheDir.listSync();
        return files.length;
      }
    } catch (e) {
      AppLogger.error('Failed to get cache size', error: e);
    }
    return 0;
  }
}

/// Widget to display PDF thumbnail with loading state
class PdfThumbnailWidget extends StatefulWidget {
  final String pdfPath;
  final double width;
  final double height;

  const PdfThumbnailWidget({
    required this.pdfPath,
    this.width = 60,
    this.height = 80,
    super.key,
  });

  @override
  State<PdfThumbnailWidget> createState() => _PdfThumbnailWidgetState();
}

class _PdfThumbnailWidgetState extends State<PdfThumbnailWidget> {
  Uint8List? _thumbnailData;
  bool _isLoading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _loadThumbnail();
  }

  Future<void> _loadThumbnail() async {
    try {
      // Check if file exists
      final file = File(widget.pdfPath);
      if (!await file.exists()) {
        setState(() {
          _hasError = true;
          _isLoading = false;
        });
        return;
      }

      final thumbnail = await PdfThumbnailCache().getThumbnail(widget.pdfPath);
      if (mounted) {
        setState(() {
          _thumbnailData = thumbnail;
          _isLoading = false;
          _hasError = thumbnail == null;
        });
      }
    } catch (e) {
      AppLogger.error('Error loading thumbnail', error: e);
      if (mounted) {
        setState(() {
          _hasError = true;
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.grey[300]!, width: 1),
      ),
      child: _isLoading
          ? Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Theme.of(context).primaryColor,
                ),
              ),
            )
          : _hasError || _thumbnailData == null
          ? Icon(Icons.picture_as_pdf, size: 32, color: Colors.grey[400])
          : ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Image.memory(
                _thumbnailData!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Icon(
                    Icons.picture_as_pdf,
                    size: 32,
                    color: Colors.grey[400],
                  );
                },
              ),
            ),
    );
  }
}

import 'package:flutter/foundation.dart';

/// Simple logger utility for the app
/// Currently uses print() but can be extended to use Crashlytics or other services
class AppLogger {
  static const String _tag = 'RootNotes';

  /// Log info message
  static void info(String message, {String? tag}) {
    _log('INFO', tag ?? _tag, message);
  }

  /// Log warning message
  static void warning(String message, {String? tag}) {
    _log('WARN', tag ?? _tag, message);
  }

  /// Log error message with optional error object and stack trace
  static void error(
    String message, {
    Object? error,
    StackTrace? stackTrace,
    String? tag,
  }) {
    _log('ERROR', tag ?? _tag, message);
    if (error != null) {
      debugPrint('  Error: $error');
    }
    if (stackTrace != null) {
      debugPrint('  StackTrace: $stackTrace');
    }
  }

  /// Log debug message (only in debug mode)
  static void debug(String message, {String? tag}) {
    if (kDebugMode) {
      _log('DEBUG', tag ?? _tag, message);
    }
  }

  static void _log(String level, String tag, String message) {
    final timestamp = DateTime.now().toIso8601String();
    debugPrint('[$timestamp] [$level] [$tag] $message');
  }

  /// Log file operation
  static void fileOperation(
    String operation,
    String path, {
    bool success = true,
  }) {
    final status = success ? 'SUCCESS' : 'FAILED';
    info('File operation: $operation on $path - $status', tag: 'FileOps');
  }

  /// Log database operation
  static void dbOperation(String operation, {int? count, bool success = true}) {
    final status = success ? 'SUCCESS' : 'FAILED';
    final countStr = count != null ? ' (count: $count)' : '';
    info('DB operation: $operation$countStr - $status', tag: 'Database');
  }

  /// Log user action
  static void userAction(String action, {Map<String, dynamic>? params}) {
    final paramsStr = params != null ? ' with params: $params' : '';
    info('User action: $action$paramsStr', tag: 'UserAction');
  }
}

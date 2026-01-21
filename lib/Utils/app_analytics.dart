import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_logger.dart';

/// Simple analytics tracker for app usage
/// Can be extended with Firebase Analytics or other services
class AppAnalytics {
  static final AppAnalytics _instance = AppAnalytics._internal();
  factory AppAnalytics() => _instance;
  AppAnalytics._internal();

  static const String _prefKeySessionCount = 'analytics_session_count';
  static const String _prefKeyFirstLaunch = 'analytics_first_launch';
  static const String _prefKeyLastLaunch = 'analytics_last_launch';
  static const String _prefKeyTotalFiles = 'analytics_total_files';
  static const String _prefKeyTotalCollections = 'analytics_total_collections';

  bool _isEnabled = true;
  int _sessionCount = 0;
  DateTime? _firstLaunchDate;
  DateTime? _lastLaunchDate;

  /// Initialize analytics
  Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      _sessionCount = prefs.getInt(_prefKeySessionCount) ?? 0;

      final firstLaunchStr = prefs.getString(_prefKeyFirstLaunch);
      if (firstLaunchStr != null) {
        _firstLaunchDate = DateTime.parse(firstLaunchStr);
      }

      final lastLaunchStr = prefs.getString(_prefKeyLastLaunch);
      if (lastLaunchStr != null) {
        _lastLaunchDate = DateTime.parse(lastLaunchStr);
      }

      AppLogger.info('Analytics initialized: Session #$_sessionCount');
    } catch (e) {
      AppLogger.error('Failed to initialize analytics', error: e);
    }
  }

  /// Track app launch/session start
  Future<void> trackSessionStart() async {
    if (!_isEnabled) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();

      _sessionCount++;
      await prefs.setInt(_prefKeySessionCount, _sessionCount);

      // Set first launch if not set
      if (_firstLaunchDate == null) {
        _firstLaunchDate = now;
        await prefs.setString(_prefKeyFirstLaunch, now.toIso8601String());
        AppLogger.info('First app launch tracked');
      }

      // Update last launch
      _lastLaunchDate = now;
      await prefs.setString(_prefKeyLastLaunch, now.toIso8601String());

      AppLogger.info('Session start tracked: #$_sessionCount');
    } catch (e) {
      AppLogger.error('Failed to track session start', error: e);
    }
  }

  /// Track user action/event
  void trackEvent(String eventName, {Map<String, dynamic>? parameters}) {
    if (!_isEnabled) return;

    if (kDebugMode) {
      final paramsStr = parameters != null ? ' with params: $parameters' : '';
      AppLogger.info('Analytics Event: $eventName$paramsStr', tag: 'Analytics');
    }

    // In production, send to analytics service here
    // Example: FirebaseAnalytics.instance.logEvent(name: eventName, parameters: parameters);
  }

  /// Track screen view
  void trackScreenView(String screenName) {
    if (!_isEnabled) return;

    trackEvent('screen_view', parameters: {'screen_name': screenName});
  }

  /// Track file operation
  void trackFileOperation(String operation, {String? fileType}) {
    if (!_isEnabled) return;

    trackEvent(
      'file_operation',
      parameters: {
        'operation': operation,
        if (fileType != null) 'file_type': fileType,
      },
    );
  }

  /// Track collection operation
  void trackCollectionOperation(String operation) {
    if (!_isEnabled) return;

    trackEvent('collection_operation', parameters: {'operation': operation});
  }

  /// Track search
  void trackSearch(String searchQuery, int resultsCount) {
    if (!_isEnabled) return;

    trackEvent(
      'search',
      parameters: {
        'query_length': searchQuery.length,
        'results_count': resultsCount,
      },
    );
  }

  /// Track tag operation
  void trackTagOperation(String operation) {
    if (!_isEnabled) return;

    trackEvent('tag_operation', parameters: {'operation': operation});
  }

  /// Track backup/restore
  void trackBackupRestore(String operation, {bool? success}) {
    if (!_isEnabled) return;

    trackEvent(
      'backup_restore',
      parameters: {
        'operation': operation,
        if (success != null) 'success': success,
      },
    );
  }

  /// Track share intent
  void trackShareIntent(int fileCount) {
    if (!_isEnabled) return;

    trackEvent('share_intent', parameters: {'file_count': fileCount});
  }

  /// Update total counts
  Future<void> updateCounts({int? totalFiles, int? totalCollections}) async {
    if (!_isEnabled) return;

    try {
      final prefs = await SharedPreferences.getInstance();

      if (totalFiles != null) {
        await prefs.setInt(_prefKeyTotalFiles, totalFiles);
      }

      if (totalCollections != null) {
        await prefs.setInt(_prefKeyTotalCollections, totalCollections);
      }
    } catch (e) {
      AppLogger.error('Failed to update analytics counts', error: e);
    }
  }

  /// Get analytics summary
  Future<AnalyticsSummary> getSummary() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      return AnalyticsSummary(
        sessionCount: _sessionCount,
        firstLaunchDate: _firstLaunchDate,
        lastLaunchDate: _lastLaunchDate,
        totalFiles: prefs.getInt(_prefKeyTotalFiles) ?? 0,
        totalCollections: prefs.getInt(_prefKeyTotalCollections) ?? 0,
      );
    } catch (e) {
      AppLogger.error('Failed to get analytics summary', error: e);
      return AnalyticsSummary(
        sessionCount: 0,
        totalFiles: 0,
        totalCollections: 0,
      );
    }
  }

  /// Enable/disable analytics
  void setEnabled(bool enabled) {
    _isEnabled = enabled;
    AppLogger.info('Analytics ${enabled ? "enabled" : "disabled"}');
  }

  /// Check if this is first launch
  bool get isFirstLaunch => _firstLaunchDate == null;

  /// Get days since first launch
  int? get daysSinceFirstLaunch {
    if (_firstLaunchDate == null) return null;
    return DateTime.now().difference(_firstLaunchDate!).inDays;
  }

  /// Get session count
  int get sessionCount => _sessionCount;
}

/// Analytics summary data
class AnalyticsSummary {
  final int sessionCount;
  final DateTime? firstLaunchDate;
  final DateTime? lastLaunchDate;
  final int totalFiles;
  final int totalCollections;

  AnalyticsSummary({
    required this.sessionCount,
    this.firstLaunchDate,
    this.lastLaunchDate,
    required this.totalFiles,
    required this.totalCollections,
  });

  String get formattedFirstLaunch {
    if (firstLaunchDate == null) return 'Never';
    return '${firstLaunchDate!.year}-${firstLaunchDate!.month.toString().padLeft(2, '0')}-${firstLaunchDate!.day.toString().padLeft(2, '0')}';
  }

  String get formattedLastLaunch {
    if (lastLaunchDate == null) return 'Never';
    return '${lastLaunchDate!.year}-${lastLaunchDate!.month.toString().padLeft(2, '0')}-${lastLaunchDate!.day.toString().padLeft(2, '0')}';
  }

  int get daysSinceFirstLaunch {
    if (firstLaunchDate == null) return 0;
    return DateTime.now().difference(firstLaunchDate!).inDays;
  }
}

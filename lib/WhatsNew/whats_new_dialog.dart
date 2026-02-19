import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class WhatsNewDialog {
  static const String _lastVersionKey = 'last_shown_version';

  /// Shows the "What's New" dialog if the app version has changed
  /// Returns true if dialog was shown, false otherwise
  static Future<bool> showIfNeeded(BuildContext context) async {
    final packageInfo = await PackageInfo.fromPlatform();
    final currentVersion = packageInfo.version;

    final prefs = await SharedPreferences.getInstance();
    final lastShownVersion = prefs.getString(_lastVersionKey);

    // Show dialog if version changed or first launch
    if (lastShownVersion != currentVersion) {
      if (context.mounted) {
        await _showDialog(context, currentVersion);
        await prefs.setString(_lastVersionKey, currentVersion);
        return true;
      }
    }

    return false;
  }

  static Future<void> _showDialog(BuildContext context, String version) async {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(
                Icons.celebration,
                color: Theme.of(context).colorScheme.primary,
                size: 28,
              ),
              const SizedBox(width: 12),
              const Text('What\'s New'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Version $version',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 16),
                _buildFeatureItem(
                  context,
                  Icons.search,
                  'Search & Filter',
                  'Quickly find collections and files with real-time search',
                ),
                _buildFeatureItem(
                  context,
                  Icons.checklist,
                  'Batch Operations',
                  'Select and delete multiple items at once with long-press',
                ),
                _buildFeatureItem(
                  context,
                  Icons.navigation,
                  'Breadcrumb Navigation',
                  'Easy navigation with clickable breadcrumb trail',
                ),
                _buildFeatureItem(
                  context,
                  Icons.dark_mode,
                  'Dark Mode',
                  'System, Light, and Dark themes with persistent settings',
                ),
                _buildFeatureItem(
                  context,
                  Icons.settings,
                  'Settings Page',
                  'Customize theme, sort order, and export preferences',
                ),
                _buildFeatureItem(
                  context,
                  Icons.file_copy,
                  'File Operations',
                  'Copy and move all content with organized folder structure',
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Got it!'),
            ),
          ],
        );
      },
    );
  }

  static Widget _buildFeatureItem(
    BuildContext context,
    IconData icon,
    String title,
    String description,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              size: 20,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 13,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../Utils/pdf_thumbnail_cache.dart';
import 'analytics_settings_page.dart';
import 'backup_restore_page.dart';
import 'tags_management_page.dart';

class SettingsPage extends StatefulWidget {
  final Function(ThemeMode) onThemeChanged;
  final ThemeMode currentThemeMode;

  const SettingsPage({
    super.key,
    required this.onThemeChanged,
    required this.currentThemeMode,
  });

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late ThemeMode _themeMode;
  String _sortOrder = 'alphabetical'; // alphabetical or position
  String _collectionSortOrder = 'alphabetical';
  String _exportRoot = '/storage/emulated/0/Easy Notes';
  String _appVersion = '';
  String _appName = '';
  int _thumbnailCacheSize = 0;
  bool _isLoadingCache = false;

  @override
  void initState() {
    super.initState();
    _themeMode = widget.currentThemeMode;
    _loadPreferences();
    _loadAppInfo();
    _loadCacheSize();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _sortOrder = prefs.getString('notes_sort_order') ?? 'alphabetical';
      _collectionSortOrder =
          prefs.getString('collection_sort_order') ?? 'alphabetical';
      _exportRoot =
          prefs.getString('export_root') ?? '/storage/emulated/0/Easy Notes';
    });
  }

  Future<void> _loadAppInfo() async {
    final packageInfo = await PackageInfo.fromPlatform();
    setState(() {
      _appName = packageInfo.appName;
      _appVersion = packageInfo.version;
    });
  }

  Future<void> _saveThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('theme_mode', mode.toString());
    setState(() {
      _themeMode = mode;
    });
    widget.onThemeChanged(mode);
  }

  Future<void> _saveSortOrder(String order) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('notes_sort_order', order);
    setState(() {
      _sortOrder = order;
    });
  }

  Future<void> _saveCollectionSortOrder(String order) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('collection_sort_order', order);
    setState(() {
      _collectionSortOrder = order;
    });
  }

  Future<void> _saveExportRoot(String path) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('export_root', path);
    setState(() {
      _exportRoot = path;
    });
  }

  Future<void> _loadCacheSize() async {
    final size = await PdfThumbnailCache().getCacheSize();
    if (mounted) {
      setState(() {
        _thumbnailCacheSize = size;
      });
    }
  }

  Future<void> _clearThumbnailCache() async {
    setState(() {
      _isLoadingCache = true;
    });

    try {
      await PdfThumbnailCache().clearCache();
      await _loadCacheSize();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Thumbnail cache cleared successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to clear cache: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingCache = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          // Theme Section
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              'Appearance',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.brightness_6),
            title: const Text('Theme'),
            subtitle: Text(_getThemeModeLabel(_themeMode)),
          ),
          RadioGroup<ThemeMode>(
            groupValue: _themeMode,
            onChanged: (ThemeMode? value) {
              if (value != null) _saveThemeMode(value);
            },
            child: Column(
              children: [
                ListTile(
                  title: const Text('System'),
                  leading: Radio<ThemeMode>(value: ThemeMode.system),
                  onTap: () => _saveThemeMode(ThemeMode.system),
                ),
                ListTile(
                  title: const Text('Light'),
                  leading: Radio<ThemeMode>(value: ThemeMode.light),
                  onTap: () => _saveThemeMode(ThemeMode.light),
                ),
                ListTile(
                  title: const Text('Dark'),
                  leading: Radio<ThemeMode>(value: ThemeMode.dark),
                  onTap: () => _saveThemeMode(ThemeMode.dark),
                ),
              ],
            ),
          ),
          const Divider(),

          // Sort Order Section
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              'Sorting',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.sort_by_alpha),
            title: const Text('Collections Sort Order'),
            subtitle: Text(
              _collectionSortOrder == 'alphabetical'
                  ? 'Alphabetical'
                  : 'By Position',
            ),
          ),
          RadioGroup<String>(
            groupValue: _collectionSortOrder,
            onChanged: (String? value) {
              if (value != null) _saveCollectionSortOrder(value);
            },
            child: Column(
              children: [
                ListTile(
                  title: const Text('Alphabetical'),
                  leading: Radio<String>(value: 'alphabetical'),
                  onTap: () => _saveCollectionSortOrder('alphabetical'),
                ),
                ListTile(
                  title: const Text('By Position'),
                  leading: Radio<String>(value: 'position'),
                  onTap: () => _saveCollectionSortOrder('position'),
                ),
              ],
            ),
          ),
          const Divider(),

          ListTile(
            leading: const Icon(Icons.sort),
            title: const Text('Notes Sort Order'),
            subtitle: Text(
              _sortOrder == 'alphabetical' ? 'Alphabetical' : 'By Position',
            ),
          ),
          RadioGroup<String>(
            groupValue: _sortOrder,
            onChanged: (String? value) {
              if (value != null) _saveSortOrder(value);
            },
            child: Column(
              children: [
                ListTile(
                  title: const Text('Alphabetical'),
                  leading: Radio<String>(value: 'alphabetical'),
                  onTap: () => _saveSortOrder('alphabetical'),
                ),
                ListTile(
                  title: const Text('By Position'),
                  leading: Radio<String>(value: 'position'),
                  onTap: () => _saveSortOrder('position'),
                ),
              ],
            ),
          ),
          const Divider(),

          // Organization Section
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              'Organization',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.label),
            title: const Text('Manage Tags'),
            subtitle: const Text('Create and organize tags'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const TagsManagementPage(),
                ),
              );
            },
          ),
          const Divider(),

          // Export Section
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              'File Operations',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.folder),
            title: const Text('Default Export Root'),
            subtitle: Text(_exportRoot),
            trailing: const Icon(Icons.edit),
            onTap: () => _showEditExportRootDialog(),
          ),
          ListTile(
            leading: const Icon(Icons.backup),
            title: const Text('Backup & Restore'),
            subtitle: const Text('Backup and restore your data'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const BackupRestorePage(),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.image),
            title: const Text('Thumbnail Cache'),
            subtitle: Text(
              _thumbnailCacheSize == 0
                  ? 'No cached thumbnails'
                  : '$_thumbnailCacheSize cached thumbnail(s)',
            ),
            trailing: _isLoadingCache
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : _thumbnailCacheSize > 0
                ? TextButton(
                    onPressed: _clearThumbnailCache,
                    child: const Text('Clear'),
                  )
                : null,
            onTap: _thumbnailCacheSize > 0 ? _clearThumbnailCache : null,
          ),
          const Divider(),

          // About Section
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              'About',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.bar_chart),
            title: const Text('Usage Statistics'),
            subtitle: const Text('View app usage data'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AnalyticsSettingsPage(),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.info),
            title: const Text('App Version'),
            subtitle: Text(
              _appVersion.isEmpty ? 'Loading...' : 'Version $_appVersion',
            ),
          ),
          ListTile(
            leading: const Icon(Icons.app_registration),
            title: const Text('App Name'),
            subtitle: Text(_appName.isEmpty ? 'Loading...' : _appName),
          ),
        ],
      ),
    );
  }

  String _getThemeModeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.system:
        return 'System';
      case ThemeMode.light:
        return 'Light';
      case ThemeMode.dark:
        return 'Dark';
    }
  }

  void _showEditExportRootDialog() {
    final TextEditingController controller = TextEditingController(
      text: _exportRoot,
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Export Root'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Export Root Path',
            hintText: '/storage/emulated/0/Easy Notes',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final newPath = controller.text.trim();
              if (newPath.isNotEmpty) {
                _saveExportRoot(newPath);
              }
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

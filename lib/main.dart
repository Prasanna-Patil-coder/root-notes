import 'dart:async';

import 'package:file_share_intent/file_share_intent.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dart:io';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'HomePage/home_view.dart';
import 'Utils/app_analytics.dart';
import 'Utils/app_logger.dart';
import 'Utils/share_intent_handler.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Platform.isWindows || Platform.isLinux) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  // Initialize analytics
  await AppAnalytics().initialize();
  await AppAnalytics().trackSessionStart();

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  ThemeMode _themeMode = ThemeMode.system;
  final ShareIntentHandler _shareIntentHandler = ShareIntentHandler();
  StreamSubscription? _intentDataStreamSubscription;
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    _loadThemeMode();
    _initShareIntentListeners();
  }

  @override
  void dispose() {
    _intentDataStreamSubscription?.cancel();
    super.dispose();
  }

  void _initShareIntentListeners() {
    // Listen for shared files while app is running
    _intentDataStreamSubscription = _shareIntentHandler
        .getSharedMediaStream()
        .listen(
          (List<SharedMediaFile> files) {
            if (files.isNotEmpty) {
              AppLogger.info(
                'Received ${files.length} shared file(s) while running',
              );
              _handleSharedFiles(files);
            }
          },
          onError: (err) {
            AppLogger.error('Error receiving shared files', error: err);
          },
        );

    // Check for shared files when app is opened via share
    _shareIntentHandler.getInitialSharedMedia().then((
      List<SharedMediaFile> files,
    ) {
      if (files.isNotEmpty) {
        AppLogger.info('Received ${files.length} shared file(s) on app start');
        _handleSharedFiles(files);
        _shareIntentHandler.resetInitialSharedMedia();
      }
    });
  }

  void _handleSharedFiles(List<SharedMediaFile> files) {
    // Use a post-frame callback to ensure context is available
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = _navigatorKey.currentContext;
      if (context != null) {
        _shareIntentHandler.handleSharedFiles(context, files);
      }
    });
  }

  Future<void> _loadThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final themeModeString = prefs.getString('theme_mode');
    if (themeModeString != null) {
      setState(() {
        _themeMode = _parseThemeMode(themeModeString);
      });
    }
  }

  ThemeMode _parseThemeMode(String themeModeString) {
    switch (themeModeString) {
      case 'ThemeMode.light':
        return ThemeMode.light;
      case 'ThemeMode.dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  void _updateThemeMode(ThemeMode mode) {
    setState(() {
      _themeMode = mode;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'Root Notes',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      themeMode: _themeMode,
      home: HomePageView(
        onThemeChanged: _updateThemeMode,
        currentThemeMode: _themeMode,
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}

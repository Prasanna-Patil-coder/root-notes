import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import 'app_logger.dart';

/// Centralized permission handling utility
class AppPermissionHandler {
  static final AppPermissionHandler _instance =
      AppPermissionHandler._internal();
  factory AppPermissionHandler() => _instance;
  AppPermissionHandler._internal();

  /// Request storage permission with rationale
  Future<bool> requestStoragePermission(BuildContext context) async {
    AppLogger.info('Requesting storage permission');

    final status = await Permission.storage.status;

    if (status.isGranted) {
      AppLogger.info('Storage permission already granted');
      return true;
    }

    if (status.isDenied) {
      // Show rationale before requesting
      if (!context.mounted) return false;
      final shouldRequest = await _showRationaleDialog(
        context,
        'Storage Permission Required',
        'This app needs access to your device storage to save and open files.',
      );

      if (!shouldRequest) {
        AppLogger.info('User declined permission request');
        return false;
      }

      // Request permission
      final result = await Permission.storage.request();

      if (result.isGranted) {
        AppLogger.info('Storage permission granted');
        return true;
      } else if (result.isPermanentlyDenied) {
        if (context.mounted) {
          await _showPermanentlyDeniedDialog(context, 'Storage');
        }
        return false;
      } else {
        AppLogger.warning('Storage permission denied');
        return false;
      }
    }

    if (status.isPermanentlyDenied) {
      if (context.mounted) {
        await _showPermanentlyDeniedDialog(context, 'Storage');
      }
      return false;
    }

    // For Android 13+, try manageExternalStorage
    if (await _shouldRequestManageExternalStorage()) {
      if (context.mounted) {
        return await _requestManageExternalStorage(context);
      }
    }

    return false;
  }

  /// Request manage external storage permission (Android 11+)
  Future<bool> requestManageExternalStoragePermission(
    BuildContext context,
  ) async {
    AppLogger.info('Requesting manage external storage permission');

    final status = await Permission.manageExternalStorage.status;

    if (status.isGranted) {
      AppLogger.info('Manage external storage permission already granted');
      return true;
    }

    if (status.isDenied) {
      if (!context.mounted) return false;
      final shouldRequest = await _showRationaleDialog(
        context,
        'Full Storage Access Required',
        'To manage all files on your device, this app needs full storage access.',
      );

      if (!shouldRequest) return false;

      final result = await Permission.manageExternalStorage.request();

      if (result.isGranted) {
        AppLogger.info('Manage external storage permission granted');
        return true;
      } else if (result.isPermanentlyDenied) {
        if (context.mounted) {
          await _showPermanentlyDeniedDialog(context, 'Full Storage');
        }
        return false;
      } else {
        AppLogger.warning('Manage external storage permission denied');
        return false;
      }
    }

    if (status.isPermanentlyDenied) {
      if (context.mounted) {
        await _showPermanentlyDeniedDialog(context, 'Full Storage');
      }
      return false;
    }

    return false;
  }

  /// Check if all required permissions are granted
  Future<bool> hasRequiredPermissions() async {
    final storageStatus = await Permission.storage.status;
    final manageStorageStatus = await Permission.manageExternalStorage.status;

    // On Android 11+, prefer manageExternalStorage
    if (await _shouldRequestManageExternalStorage()) {
      return manageStorageStatus.isGranted;
    }

    return storageStatus.isGranted;
  }

  /// Show rationale dialog before requesting permission
  Future<bool> _showRationaleDialog(
    BuildContext context,
    String title,
    String message,
  ) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Not Now'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Continue'),
          ),
        ],
      ),
    );

    return result ?? false;
  }

  /// Show dialog when permission is permanently denied
  Future<void> _showPermanentlyDeniedDialog(
    BuildContext context,
    String permissionName,
  ) async {
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Permission Required'),
        content: Text(
          '$permissionName permission has been permanently denied. '
          'Please enable it in app settings to use this feature.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              openAppSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  /// Check if should request manageExternalStorage (Android 11+)
  Future<bool> _shouldRequestManageExternalStorage() async {
    // This is a simplified check - in production you'd check Android version
    try {
      final status = await Permission.manageExternalStorage.status;
      return !status.isGranted; // Only if supported and not granted
    } catch (e) {
      return false; // Not supported on this device
    }
  }

  /// Request manage external storage with rationale
  Future<bool> _requestManageExternalStorage(BuildContext context) async {
    if (!context.mounted) return false;
    final shouldRequest = await _showRationaleDialog(
      context,
      'Full Storage Access',
      'For the best experience, this app needs access to all files on your device.',
    );

    if (!shouldRequest) return false;

    final result = await Permission.manageExternalStorage.request();

    if (result.isGranted) {
      AppLogger.info('Manage external storage permission granted');
      return true;
    } else if (result.isPermanentlyDenied) {
      if (context.mounted) {
        await _showPermanentlyDeniedDialog(context, 'Full Storage');
      }
      return false;
    }

    return false;
  }

  /// Request all necessary permissions
  Future<bool> requestAllPermissions(BuildContext context) async {
    AppLogger.info('Requesting all necessary permissions');

    // Try manage external storage first (Android 11+)
    if (await _shouldRequestManageExternalStorage()) {
      if (!context.mounted) return false;
      final hasManageStorage = await requestManageExternalStoragePermission(
        context,
      );
      if (hasManageStorage) return true;
    }

    // Fall back to regular storage permission
    if (!context.mounted) return false;
    return await requestStoragePermission(context);
  }

  /// Show permission denied message
  void showPermissionDeniedMessage(BuildContext context, String feature) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature requires storage permission'),
        backgroundColor: Colors.orange,
        action: SnackBarAction(
          label: 'Grant',
          textColor: Colors.white,
          onPressed: () => requestAllPermissions(context),
        ),
      ),
    );
  }

  /// Check and request permission if needed
  Future<bool> checkAndRequestPermission(
    BuildContext context,
    String feature,
  ) async {
    final hasPermission = await hasRequiredPermissions();

    if (hasPermission) return true;

    AppLogger.warning('Permission not granted for: $feature');

    // Request permission
    if (!context.mounted) return false;
    final granted = await requestAllPermissions(context);

    if (!granted && context.mounted) {
      showPermissionDeniedMessage(context, feature);
    }

    return granted;
  }
}

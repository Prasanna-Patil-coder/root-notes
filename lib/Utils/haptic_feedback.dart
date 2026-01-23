import 'package:flutter/services.dart';

/// Centralized haptic feedback system for the app
class AppHaptics {
  AppHaptics._(); // Private constructor to prevent instantiation

  /// Light tap feedback - for subtle interactions
  /// Use for: checkbox toggles, list item taps, minor UI feedback
  static Future<void> light() async {
    await HapticFeedback.lightImpact();
  }

  /// Medium tap feedback - for standard interactions
  /// Use for: button presses, FAB taps, modal opens
  static Future<void> medium() async {
    await HapticFeedback.mediumImpact();
  }

  /// Heavy tap feedback - for important actions
  /// Use for: delete confirmations, important warnings
  static Future<void> heavy() async {
    await HapticFeedback.heavyImpact();
  }

  /// Selection changed feedback - for picker-like interactions
  /// Use for: segmented button switches, radio button changes
  static Future<void> selection() async {
    await HapticFeedback.selectionClick();
  }

  /// Vibrate feedback - for errors and critical actions
  /// Use for: errors, destructive actions confirmed
  static Future<void> vibrate() async {
    await HapticFeedback.vibrate();
  }

  /// Success feedback - double light tap
  /// Use for: successful saves, completions
  static Future<void> success() async {
    await light();
    await Future.delayed(const Duration(milliseconds: 50));
    await light();
  }

  /// Error feedback - single heavy tap
  /// Use for: validation errors, failed operations
  static Future<void> error() async {
    await heavy();
  }

  /// Long press feedback - for entering special modes
  /// Use for: long press to enter selection mode
  static Future<void> longPress() async {
    await mediumImpact();
    await Future.delayed(const Duration(milliseconds: 100));
    await selectionClick();
  }

  // Convenience aliases
  static Future<void> lightImpact() => light();
  static Future<void> mediumImpact() => medium();
  static Future<void> heavyImpact() => heavy();
  static Future<void> selectionClick() => selection();
}

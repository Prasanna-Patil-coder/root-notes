// A reusable, pretty bottom sheet wrapper with blur, rounded corners,
// safe-area padding, and a custom drag handle. Wrap your sheet content
// with this widget and set showModalBottomSheet backgroundColor to
// Colors.transparent and showDragHandle to false.

import 'dart:ui';

import 'package:flutter/material.dart';

class FancyBottomSheet extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;

  const FancyBottomSheet({super.key, required this.child, this.padding});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final baseColor = theme.colorScheme.surface;

    // Slightly translucent container color for a glass effect
    final containerColor = isDark
        ? baseColor.withValues(alpha: 0.85)
        : baseColor.withValues(alpha: 0.9);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.only(left: 12, right: 12, bottom: 12),
        child: ClipRRect(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
            bottomLeft: Radius.circular(16),
            bottomRight: Radius.circular(16),
          ),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: containerColor,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.15),
                    blurRadius: 24,
                    spreadRadius: 0,
                    offset: const Offset(0, -8),
                  ),
                ],
                border: Border(
                  top: BorderSide(
                    color: theme.colorScheme.outlineVariant.withValues(
                      alpha: 0.4,
                    ),
                    width: 0.8,
                  ),
                ),
              ),
              child: _Frame(padding: padding, child: child),
            ),
          ),
        ),
      ),
    );
  }
}

class _Frame extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;

  const _Frame({required this.child, this.padding});

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.of(context).viewInsets;
    final effectivePadding =
        padding ?? const EdgeInsets.fromLTRB(20, 12, 20, 20);
    final resolvedPadding = effectivePadding.resolve(
      Directionality.of(context),
    );

    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      padding: resolvedPadding.copyWith(
        bottom: resolvedPadding.bottom + viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _DragHandle(),
          const SizedBox(height: 8),
          Flexible(fit: FlexFit.loose, child: child),
        ],
      ),
    );
  }
}

class _DragHandle extends StatelessWidget {
  const _DragHandle();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Container(
        width: 36,
        height: 4,
        decoration: BoxDecoration(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.25),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

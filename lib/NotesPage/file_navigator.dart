import 'package:flutter/material.dart';

import '../DataBase/item.dart';

/// Represents a single breadcrumb in the navigation path
class BreadcrumbItem {
  final String label;
  final int? id; // null for root/home

  const BreadcrumbItem(this.label, this.id);
}

class FileNavigator {
  /// Creates a breadcrumb navigation bar from a list of crumb items
  ///
  /// Example: [BreadcrumbItem('Home', null), BreadcrumbItem('Work', 5)]
  /// Renders: Home > Work
  List<Widget> buildBreadcrumbs(
    BuildContext context,
    List<BreadcrumbItem> crumbs,
  ) {
    List<Widget> widgets = [];

    for (int i = 0; i < crumbs.length; i++) {
      final crumb = crumbs[i];
      final isLast = i == crumbs.length - 1;

      // Add the breadcrumb button
      widgets.add(
        TextButton(
          onPressed: isLast
              ? null // Disable for current page
              : () {
                  // Navigate back by the number of screens needed
                  int popCount = crumbs.length - i - 1;
                  for (int j = 0; j < popCount; j++) {
                    Navigator.pop(context);
                  }
                },
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            crumb.label,
            style: TextStyle(
              fontSize: 14,
              color: isLast
                  ? Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.6)
                  : Theme.of(context).colorScheme.primary,
              fontWeight: isLast ? FontWeight.normal : FontWeight.w500,
            ),
          ),
        ),
      );

      // Add separator arrow if not the last item
      if (!isLast) {
        widgets.add(
          Icon(
            Icons.arrow_forward_ios,
            size: 12,
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: 0.4),
          ),
        );
      }
    }

    return widgets;
  }

  /// Creates breadcrumb navigation with drag-and-drop support
  /// Allows dragging items onto breadcrumbs to move them to that folder
  List<Widget> buildDraggableBreadcrumbs(
    BuildContext context,
    List<BreadcrumbItem> crumbs, {
    required Function(Item draggedItem, int? targetFolderId) onDrop,
    required int currentFolderId,
  }) {
    List<Widget> widgets = [];

    for (int i = 0; i < crumbs.length; i++) {
      final crumb = crumbs[i];
      final isLast = i == crumbs.length - 1;

      // Create the breadcrumb button
      Widget breadcrumbButton = TextButton(
        onPressed: isLast
            ? null // Disable for current page
            : () {
                // Navigate back by the number of screens needed
                int popCount = crumbs.length - i - 1;
                for (int j = 0; j < popCount; j++) {
                  Navigator.pop(context);
                }
              },
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Text(
          crumb.label,
          style: TextStyle(
            fontSize: 14,
            color: isLast
                ? Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6)
                : Theme.of(context).colorScheme.primary,
            fontWeight: isLast ? FontWeight.normal : FontWeight.w500,
          ),
        ),
      );

      // Wrap breadcrumb in DragTarget if it's not the current page
      // and if it represents a navigable folder
      if (!isLast) {
        widgets.add(
          DragTarget<Item>(
            onWillAcceptWithDetails: (details) {
              final draggedItem = details.data;
              // Don't accept if no ID or if it's the same as target
              if (draggedItem.id == null) return false;
              if (draggedItem.id == crumb.id) return false;
              // Don't accept if dropping in current folder (user can just drop on folder items)
              if (crumb.id == currentFolderId) return false;
              return true;
            },
            onAcceptWithDetails: (details) {
              onDrop(details.data, crumb.id);
            },
            builder: (context, candidateData, rejectedData) {
              final bool isHovering = candidateData.isNotEmpty;

              return Container(
                decoration: BoxDecoration(
                  color: isHovering
                      ? Theme.of(
                          context,
                        ).colorScheme.primaryContainer.withValues(alpha: 0.3)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: isHovering
                      ? Border.all(
                          color: Theme.of(context).colorScheme.primary,
                          width: 2.0,
                        )
                      : null,
                ),
                child: breadcrumbButton,
              );
            },
          ),
        );
      } else {
        // For the last (current) breadcrumb, just add it directly
        widgets.add(breadcrumbButton);
      }

      // Add separator arrow if not the last item
      if (!isLast) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: Icon(
              Icons.arrow_forward_ios,
              size: 12,
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: 0.4),
            ),
          ),
        );
      }
    }

    return widgets;
  }

  /// Legacy method for backward compatibility
  /// Creates breadcrumbs: Home > [Current Page]
  @Deprecated('Use buildBreadcrumbs with BreadcrumbItem list instead')
  List<Widget> getCurrentState(int wardNo, BuildContext context) {
    List<Widget> items = [];

    for (int i = 0; i < wardNo; i++) {
      if (i == 0) {
        items.addAll([
          TextButton(
            onPressed: () {
              Navigator.pop(context);
            },
            child: const Text("Home Page"),
          ),
          const Icon(Icons.arrow_forward_ios, size: 15),
        ]);
      }
    }
    return items;
  }
}

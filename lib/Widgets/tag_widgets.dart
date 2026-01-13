import 'package:flutter/material.dart';

import '../DataBase/db_helper.dart';
import '../DataBase/tag.dart';
import '../Utils/app_logger.dart';

/// Widget to display tags for an item as chips
class ItemTagsWidget extends StatelessWidget {
  final int itemId;
  final List<Tag> tags;
  final VoidCallback? onChanged;
  final bool compact;

  const ItemTagsWidget({
    required this.itemId,
    required this.tags,
    this.onChanged,
    this.compact = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    if (tags.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: tags.map((tag) {
        return Chip(
          label: Text(
            tag.name,
            style: TextStyle(color: Colors.white, fontSize: compact ? 10 : 12),
          ),
          backgroundColor: tag.color,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: compact ? VisualDensity.compact : null,
          padding: compact ? EdgeInsets.zero : null,
        );
      }).toList(),
    );
  }
}

/// Dialog to manage tags for an item
class TagSelectorDialog extends StatefulWidget {
  final int itemId;
  final String itemName;

  const TagSelectorDialog({
    required this.itemId,
    required this.itemName,
    super.key,
  });

  @override
  State<TagSelectorDialog> createState() => _TagSelectorDialogState();
}

class _TagSelectorDialogState extends State<TagSelectorDialog> {
  final DatabaseHelper _databaseHelper = DatabaseHelper();
  List<Tag> _allTags = [];
  Set<int> _selectedTagIds = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTags();
  }

  Future<void> _loadTags() async {
    setState(() => _isLoading = true);

    try {
      final allTags = await _databaseHelper.getAllTags();
      final itemTags = await _databaseHelper.getTagsForItem(widget.itemId);

      if (mounted) {
        setState(() {
          _allTags = allTags;
          _selectedTagIds = itemTags.map((tag) => tag.id!).toSet();
          _isLoading = false;
        });
      }
    } catch (e) {
      AppLogger.error('Failed to load tags', error: e);
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _toggleTag(Tag tag) async {
    if (tag.id == null) return;

    try {
      if (_selectedTagIds.contains(tag.id)) {
        // Remove tag
        await _databaseHelper.removeTagFromItem(widget.itemId, tag.id!);
        setState(() => _selectedTagIds.remove(tag.id));
        AppLogger.info('Tag removed from item');
      } else {
        // Add tag
        await _databaseHelper.addTagToItem(widget.itemId, tag.id!);
        setState(() => _selectedTagIds.add(tag.id!));
        AppLogger.info('Tag added to item');
      }
    } catch (e) {
      AppLogger.error('Failed to toggle tag', error: e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to update tag'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _createNewTag() async {
    final controller = TextEditingController();
    Color selectedColor = TagColors.getRandomColor();

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Create Tag'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                decoration: const InputDecoration(
                  labelText: 'Tag Name',
                  border: OutlineInputBorder(),
                ),
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 16),
              const Text('Choose Color:'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: TagColors.predefined.map((color) {
                  final isSelected = color == selectedColor;
                  return GestureDetector(
                    onTap: () => setDialogState(() => selectedColor = color),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected ? Colors.black : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: isSelected
                          ? const Icon(
                              Icons.check,
                              color: Colors.white,
                              size: 16,
                            )
                          : null,
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                final name = controller.text.trim();
                if (name.isEmpty) return;

                // Check if tag exists
                final existing = await _databaseHelper.getTagByName(name);
                if (existing != null) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Tag already exists'),
                        backgroundColor: Colors.orange,
                      ),
                    );
                  }
                  return;
                }

                if (context.mounted) {
                  Navigator.pop(context, true);
                }
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );

    if (result == true) {
      final name = controller.text.trim();
      try {
        final tag = Tag(name: name, color: selectedColor);
        final tagId = await _databaseHelper.createTag(tag);
        tag.id = tagId;

        // Auto-add to current item
        await _databaseHelper.addTagToItem(widget.itemId, tagId);

        await _loadTags();
      } catch (e) {
        AppLogger.error('Failed to create tag', error: e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Tags for ${widget.itemName}'),
      content: _isLoading
          ? const SizedBox(
              width: 200,
              height: 200,
              child: Center(child: CircularProgressIndicator()),
            )
          : _allTags.isEmpty
          ? SizedBox(
              width: 200,
              height: 200,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.label_outline,
                      size: 48,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No tags available',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            )
          : SizedBox(
              width: double.maxFinite,
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _allTags.length,
                itemBuilder: (context, index) {
                  final tag = _allTags[index];
                  final isSelected = _selectedTagIds.contains(tag.id);

                  return CheckboxListTile(
                    value: isSelected,
                    onChanged: (value) => _toggleTag(tag),
                    title: Text(tag.name),
                    secondary: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: tag.color,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.label,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  );
                },
              ),
            ),
      actions: [
        TextButton.icon(
          onPressed: _createNewTag,
          icon: const Icon(Icons.add),
          label: const Text('New Tag'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Done'),
        ),
      ],
    );
  }
}

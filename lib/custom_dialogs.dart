import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'NotesPage/file_picker.dart';
import 'Utils/haptic_feedback.dart';

class AddDialog extends StatefulWidget {
  final Function(String) onSave;

  const AddDialog({required this.onSave, super.key});

  @override
  AddDialogState createState() => AddDialogState();
}

class AddDialogState extends State<AddDialog>
    with SingleTickerProviderStateMixin {
  final TextEditingController _titleController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _isValid = false;
  late AnimationController _shakeController;

  @override
  void initState() {
    super.initState();
    _titleController.addListener(_validateInput);
    _shakeController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    // Auto-focus on field when sheet opens
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _focusNode.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  void _validateInput() {
    final isValid = _titleController.text.trim().isNotEmpty;
    if (isValid != _isValid) {
      setState(() => _isValid = isValid);
    }
  }

  void _handleSave() {
    if (!_isValid) {
      _shakeController.forward(from: 0);
      AppHaptics.error(); // Haptic feedback on error
      return;
    }

    AppHaptics.success(); // Haptic feedback on success
    widget.onSave(_titleController.text.trim());
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Decorative gradient icon
        Container(
          width: 64,
          height: 64,
          margin: const EdgeInsets.only(bottom: 24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF42A5F5), Color(0xFF1976D2)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.create_new_folder,
            color: Colors.white,
            size: 32,
          ),
        ),

        // Title
        Text(
          'Create Collection',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),

        // Input field with shake animation
        _ShakeWidget(
          controller: _shakeController,
          child: TextField(
            controller: _titleController,
            focusNode: _focusNode,
            decoration: InputDecoration(
              labelText: 'Collection Name',
              hintText: 'Enter a name for your collection',
              prefixIcon: const Icon(Icons.folder),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: theme.colorScheme.surfaceContainerHighest.withValues(
                alpha: 0.3,
              ),
            ),
            textCapitalization: TextCapitalization.words,
            onSubmitted: (_) => _handleSave(),
          ),
        ),

        const SizedBox(height: 24),

        // Action buttons
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Cancel'),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                onPressed: _isValid ? _handleSave : null,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.check),
                label: const Text('Create'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class AddNoteDialog extends StatefulWidget {
  final Function(String, String) onSave;
  final Function(String)? onCreateFolder;

  const AddNoteDialog({required this.onSave, this.onCreateFolder, super.key});

  @override
  AddNoteDialogState createState() => AddNoteDialogState();
}

class AddNoteDialogState extends State<AddNoteDialog>
    with SingleTickerProviderStateMixin {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _filenameController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _isCreatingFolder = false;
  bool _isValid = false;
  late AnimationController _switchController;

  @override
  void initState() {
    super.initState();
    _titleController.addListener(_validateInput);
    _filenameController.addListener(_validateInput);
    _switchController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _filenameController.dispose();
    _focusNode.dispose();
    _switchController.dispose();
    super.dispose();
  }

  void _validateInput() {
    final titleValid = _titleController.text.trim().isNotEmpty;
    final fileValid = _isCreatingFolder || _filenameController.text.isNotEmpty;
    final isValid = titleValid && fileValid;

    if (isValid != _isValid) {
      setState(() => _isValid = isValid);
    }
  }

  void _toggleMode(bool isFolder) {
    AppHaptics.selection(); // Haptic feedback on mode switch
    setState(() {
      _isCreatingFolder = isFolder;
      _filenameController.clear();
      _validateInput();
    });
    _switchController.forward(from: 0);
  }

  void _handleSave() {
    if (!_isValid) return;

    AppHaptics.success(); // Haptic feedback on success
    final title = _titleController.text.trim();
    if (_isCreatingFolder && widget.onCreateFolder != null) {
      widget.onCreateFolder!(title);
    } else {
      widget.onSave(title, _filenameController.text);
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Animated icon that changes based on mode
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, animation) {
              return ScaleTransition(
                scale: animation,
                child: FadeTransition(opacity: animation, child: child),
              );
            },
            child: Container(
              key: ValueKey(_isCreatingFolder),
              width: 64,
              height: 64,
              margin: const EdgeInsets.only(bottom: 24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: _isCreatingFolder
                      ? [const Color(0xFFFFB74D), const Color(0xFFF57C00)]
                      : [const Color(0xFF42A5F5), const Color(0xFF1976D2)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(
                _isCreatingFolder ? Icons.create_new_folder : Icons.note_add,
                color: Colors.white,
                size: 32,
              ),
            ),
          ),

          // Title
          Text(
            _isCreatingFolder ? 'Create Folder' : 'Add File',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),

          // Mode selector
          if (widget.onCreateFolder != null) ...[
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: false,
                  label: Text('File'),
                  icon: Icon(Icons.insert_drive_file),
                ),
                ButtonSegment(
                  value: true,
                  label: Text('Folder'),
                  icon: Icon(Icons.folder),
                ),
              ],
              selected: {_isCreatingFolder},
              onSelectionChanged: (Set<bool> selection) {
                _toggleMode(selection.first);
              },
              style: SegmentedButton.styleFrom(
                selectedBackgroundColor: theme.colorScheme.primaryContainer,
                selectedForegroundColor: theme.colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 24),
          ],

          // Name input
          TextField(
            controller: _titleController,
            focusNode: _focusNode,
            decoration: InputDecoration(
              labelText: _isCreatingFolder ? 'Folder Name' : 'File Name',
              hintText: 'Enter a name',
              prefixIcon: Icon(
                _isCreatingFolder ? Icons.folder : Icons.description,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: theme.colorScheme.surfaceContainerHighest.withValues(
                alpha: 0.3,
              ),
            ),
            textCapitalization: TextCapitalization.words,
          ),

          // File picker (only for files)
          if (!_isCreatingFolder) ...[
            const SizedBox(height: 16),
            AnimatedSize(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              child: Column(
                children: [
                  TextField(
                    readOnly: true,
                    controller: _filenameController,
                    decoration: InputDecoration(
                      labelText: 'Selected File',
                      hintText: 'Tap to select a PDF file',
                      prefixIcon: const Icon(Icons.picture_as_pdf),
                      suffixIcon: _filenameController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _filenameController.clear();
                                _validateInput();
                              },
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: theme.colorScheme.surfaceContainerHighest
                          .withValues(alpha: 0.3),
                    ),
                    onTap: () async {
                      final path = await PickFile().pickFile(context);
                      _filenameController.text = path;
                      _validateInput();
                    },
                  ),
                  if (_filenameController.text.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer.withValues(
                          alpha: 0.3,
                        ),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.5,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.check_circle,
                            color: theme.colorScheme.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'File selected',
                              style: TextStyle(
                                color: theme.colorScheme.onPrimaryContainer,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],

          const SizedBox(height: 24),

          // Action buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: _isValid ? _handleSave : null,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.check),
                  label: Text(_isCreatingFolder ? 'Create' : 'Add'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class EditDialog extends StatefulWidget {
  final String oldTitle;
  final Function(String, String) onEdit;

  const EditDialog({required this.oldTitle, required this.onEdit, super.key});

  @override
  EditDialogState createState() => EditDialogState();
}

class EditDialogState extends State<EditDialog>
    with SingleTickerProviderStateMixin {
  final TextEditingController _titleController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _isValid = true;
  bool _isChanged = false;
  late AnimationController _shakeController;

  @override
  void initState() {
    super.initState();
    _titleController.text = widget.oldTitle;
    _titleController.addListener(_validateInput);
    _shakeController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        _focusNode.requestFocus();
        // Select all text
        _titleController.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _titleController.text.length,
        );
      }
    });
  }

  @override
  void dispose() {
    _titleController.removeListener(_validateInput);
    _titleController.dispose();
    _focusNode.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  void _validateInput() {
    final trimmed = _titleController.text.trim();
    final isValid = trimmed.isNotEmpty;
    final isChanged = trimmed != widget.oldTitle;

    if (isValid != _isValid || isChanged != _isChanged) {
      setState(() {
        _isValid = isValid;
        _isChanged = isChanged;
      });
    }
  }

  void _handleSave() {
    if (!_isValid || !_isChanged) {
      _shakeController.forward(from: 0);
      AppHaptics.error(); // Haptic feedback on error
      return;
    }

    AppHaptics.success(); // Haptic feedback on success
    widget.onEdit(widget.oldTitle, _titleController.text.trim());
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Icon
        Container(
          width: 64,
          height: 64,
          margin: const EdgeInsets.only(bottom: 24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF42A5F5), Color(0xFF1976D2)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.edit, color: Colors.white, size: 32),
        ),

        // Title
        Text(
          'Rename',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),

        // Input with shake
        _ShakeWidget(
          controller: _shakeController,
          child: TextField(
            controller: _titleController,
            focusNode: _focusNode,
            decoration: InputDecoration(
              labelText: 'Name',
              hintText: 'Enter new name',
              prefixIcon: const Icon(Icons.edit),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: theme.colorScheme.surfaceContainerHighest.withValues(
                alpha: 0.3,
              ),
              errorText: !_isValid ? 'Name cannot be empty' : null,
              helperText: _isChanged
                  ? 'Name will be updated'
                  : 'No changes made',
            ),
            textCapitalization: TextCapitalization.words,
            onSubmitted: (_) => _handleSave(),
          ),
        ),

        const SizedBox(height: 24),

        // Action buttons
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Cancel'),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                onPressed: (_isValid && _isChanged) ? _handleSave : null,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.check),
                label: const Text('Save'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// Shake animation widget for error feedback
class _ShakeWidget extends StatelessWidget {
  final Widget child;
  final AnimationController controller;

  const _ShakeWidget({required this.child, required this.controller});

  @override
  Widget build(BuildContext context) {
    final Animation<double> offsetAnimation = Tween<double>(
      begin: 0.0,
      end: 24.0,
    ).chain(CurveTween(curve: Curves.elasticIn)).animate(controller);

    return AnimatedBuilder(
      animation: offsetAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(_calculateShake(offsetAnimation.value), 0),
          child: child,
        );
      },
      child: child,
    );
  }

  double _calculateShake(double value) {
    return math.sin(value * math.pi * 2) * 10;
  }
}

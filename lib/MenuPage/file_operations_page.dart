import 'package:flutter/material.dart';

import 'file_operations.dart';

class FileOperationPage extends StatelessWidget {
  const FileOperationPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('File Operation')),
      body: ListView(
        children: [
          ListTile(
            title: const Text('Copy PDFs'),
            subtitle: const Text('Copy all pdf in separate folder'),
            onTap: () {
              showCopyPDFDialog(context);
            },
          ),
          const Divider(),
          ListTile(
            title: const Text('Move PDFs'),
            subtitle: const Text('Move all pdf in separate folder'),
            onTap: () {
              showMovePDFDialog(context);
            },
          ),
        ],
      ),
    );
  }

  Future<void> showMovePDFDialog(BuildContext context) async {
    return showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text(
            'Move PDF',
            style: TextStyle(color: Colors.blue),
            textAlign: TextAlign.center,
          ),
          content: const Text(
            'Do you want to move all PDFs to a separate folder? \nThis Operation can not be reverse after done',
          ),
          actionsAlignment: MainAxisAlignment.spaceEvenly,
          actionsPadding: const EdgeInsets.symmetric(vertical: 10),
          actions: [
            TextButton(
              onPressed: () {
                // Perform the action when "Cancel" is pressed
                Navigator.of(context).pop();
              },
              child: const Text('Cancel'),
            ),
            const SizedBox(
              height: 30, // Adjust the height as needed
              child: VerticalDivider(
                width: 10,
                color: Colors.blueGrey,
                thickness: 1,
              ),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(context).pop(); // Close confirmation dialog

                // Show progress dialog
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (BuildContext context) {
                    return const AlertDialog(
                      content: Row(
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(width: 20),
                          Text('Moving PDFs...'),
                        ],
                      ),
                    );
                  },
                );

                // Perform the move operation
                bool success = await FileOperations().moveAllContentSeparate();

                // Close progress dialog
                if (context.mounted) {
                  Navigator.of(context).pop();

                  // Show result
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        success
                            ? 'PDFs moved successfully!'
                            : 'Failed to move PDFs. Check permissions.',
                      ),
                      backgroundColor: success ? Colors.green : Colors.red,
                    ),
                  );
                }
              },
              child: const Text('Move'),
            ),
          ],
        );
      },
    );
  }

  Future<void> showCopyPDFDialog(BuildContext context) async {
    return showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text(
            'Copy PDF',
            style: TextStyle(color: Colors.blue),
            textAlign: TextAlign.center,
          ),
          content: const Text(
            'Do you want to copy all PDFs to a separate folder?',
          ),
          actionsAlignment: MainAxisAlignment.spaceEvenly,
          actionsPadding: const EdgeInsets.symmetric(vertical: 10),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Cancel'),
            ),
            const SizedBox(
              height: 30, // Adjust the height as needed
              child: VerticalDivider(
                width: 10,
                color: Colors.blueGrey,
                thickness: 1,
              ),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(context).pop(); // Close confirmation dialog

                // Show progress dialog
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (BuildContext context) {
                    return const AlertDialog(
                      content: Row(
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(width: 20),
                          Text('Copying PDFs...'),
                        ],
                      ),
                    );
                  },
                );

                // Perform the copy operation
                bool success = await FileOperations().copyAllContentSeparate();

                // Close progress dialog
                if (context.mounted) {
                  Navigator.of(context).pop();

                  // Show result
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        success
                            ? 'PDFs copied successfully!'
                            : 'Failed to copy PDFs. Check permissions.',
                      ),
                      backgroundColor: success ? Colors.green : Colors.red,
                    ),
                  );
                }
              },
              child: const Text('Copy'),
            ),
          ],
        );
      },
    );
  }
}

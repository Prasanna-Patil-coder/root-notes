import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import '../Utils/fast_transfer_service.dart';

class FastTransferUI {
  static final FastTransferService _service = FastTransferService();

  static void showReceiveDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return const _ReceiveDialog();
      },
    );
  }

  static void showSendDialog(BuildContext context, String filePath) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return _SendDialog(filePath: filePath);
      },
    );
  }
}

class _ReceiveDialog extends StatefulWidget {
  const _ReceiveDialog();

  @override
  State<_ReceiveDialog> createState() => _ReceiveDialogState();
}

class _ReceiveDialogState extends State<_ReceiveDialog> {
  final FastTransferService _service = FastTransferService();
  bool _isAdvertising = false;
  String _status = "Starting receiver...";

  @override
  void initState() {
    super.initState();
    _startReceiver();
  }

  Future<void> _startReceiver() async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      const port = 8080; // Default port for fast transfer
      
      setState(() => _status = "Advertising on network...");
      await _service.advertiseDevice(Platform.localHostname, port);
      
      setState(() {
        _isAdvertising = true;
        _status = "Waiting for files...\nDevice name: \${Platform.localHostname}";
      });

      // Start accepting connections
      await _service.receiveFileNative(docs.path, port);
      
      if (mounted) {
        setState(() => _status = "Transfer complete!");
      }
    } catch (e) {
      if (mounted) {
        setState(() => _status = "Error: \$e");
      }
    }
  }

  @override
  void dispose() {
    _service.stopAdvertisement();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("Fast Receive"),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!_isAdvertising) const CircularProgressBinding(),
          if (_isAdvertising) const Icon(Icons.wifi_tethering, size: 48, color: Colors.blue),
          const SizedBox(height: 16),
          Text(_status, textAlign: TextAlign.center),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Cancel"),
        ),
      ],
    );
  }
}

class CircularProgressBinding extends StatelessWidget {
  const CircularProgressBinding({super.key});

  @override
  Widget build(BuildContext context) {
    return const CircularProgressIndicator();
  }
}

class _SendDialog extends StatefulWidget {
  final String filePath;
  const _SendDialog({required this.filePath});

  @override
  State<_SendDialog> createState() => _SendDialogState();
}

class _SendDialogState extends State<_SendDialog> {
  final FastTransferService _service = FastTransferService();
  List<dynamic> _peers = [];
  bool _isSearching = true;

  @override
  void initState() {
    super.initState();
    _discoverPeers();
  }

  Future<void> _discoverPeers() async {
    try {
      final peers = await _service.discoverPeers();
      if (mounted) {
        setState(() {
          _peers = peers;
          _isSearching = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  Future<void> _sendToPeer(dynamic peer) async {
    // Basic placeholder for actual IP extraction from peer service
    final ip = peer.host ?? '127.0.0.1';
    final port = peer.port ?? 8080;
    
    try {
      await _service.sendFileNative(widget.filePath, ip, port);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Transfer complete!")),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Transfer failed: \$e")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("Select Device"),
      content: SizedBox(
        width: double.maxFinite,
        height: 200,
        child: _isSearching
            ? const Center(child: CircularProgressIndicator())
            : _peers.isEmpty
                ? const Center(child: Text("No devices found"))
                : ListView.builder(
                    itemCount: _peers.length,
                    itemBuilder: (context, index) {
                      final peer = _peers[index];
                      return ListTile(
                        leading: const Icon(Icons.computer),
                        title: Text(peer.name ?? "Unknown Device"),
                        onTap: () => _sendToPeer(peer),
                      );
                    },
                  ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Cancel"),
        ),
      ],
    );
  }
}


import 'package:nsd/nsd.dart';
import '../src/rust/api/fast_transfer.dart';


class FastTransferService {
  Discovery? _discovery;
  Registration? _registration;

  // Discover peers on the local network (mDNS)
  Future<List<Service>> discoverPeers() async {
    if (_discovery == null) {
      _discovery = await startDiscovery('_fastshare._tcp');
    }
    return _discovery!.services;
  }

  // Advertise this device to others nearby
  Future<void> advertiseDevice(String deviceName, int port) async {
    if (_registration != null) {
      await stopAdvertisement();
    }
    _registration = await register(
      Service(
        name: deviceName,
        type: '_fastshare._tcp',
        port: port,
      ),
    );
  }

  Future<void> stopAdvertisement() async {
    if (_registration != null) {
      await unregister(_registration!);
      _registration = null;
    }
  }

  // Uses Rust SIMD hashing logic for speed checking
  Future<String> hashFileNative(String path) async {
    // FFI Call to SIMD blake3 hash
    return fastHashFile(path: path);
  }

  // High-Speed Multiplexed Transfer Sender
  Future<void> sendFileNative(
    String path,
    String targetIp,
    int port,
  ) async {
    // Initiates parallel TCP sockets and Mmap zero-copy read streams internally
    await startFastSender(
      filePath: path,
      targetIp: targetIp,
      targetPort: port,
    );
  }

  // High-Speed Receiver
  Future<void> receiveFileNative(
    String saveDir,
    int port,
  ) async {
    // Mounts server socket locally to accept multiplexed connections
    await startFastReceiver(
      saveDirectory: saveDir,
      port: port,
    );
  }
}

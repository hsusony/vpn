import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:encrypt/encrypt.dart' as enc;
import '../models/vpn_status.dart';
import '../services/vpn_service.dart';

class VpnProvider with ChangeNotifier {
  final VpnService _vpnService = VpnService();

  VpnStatus _status = VpnStatus(state: VpnConnectionState.disconnected);
  VpnStatus get status => _status;

  DateTime? _connectedSince;
  DateTime? get connectedSince => _connectedSince;

  // Store config
  String? _config;

  @visibleForTesting
  String? get config => _config;

  /// Completes when the saved config has been read.
  late final Future<void> loaded;

  // Encryption keys
  // Note: key length must be 32 chars for AES-256
  final _key = enc.Key.fromUtf8('MySecretKeyForVPNEncryption1234!');
  late final enc.Encrypter _encrypter;

  VpnProvider() {
    _encrypter = enc.Encrypter(enc.AES(_key));
    loaded = _loadConfig();
  }

  Future<void> _loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString('vpn_config');

    // A config saved while this was loading is newer
    if (stored == null || stored.isEmpty || _config != null) return;

    _config = _decode(stored);
    notifyListeners();
  }

  // Stored as "<iv>:<encrypted config>", both in base64
  String? _decode(String stored) {
    if (stored.contains('[Interface]')) return stored; // Old plaintext config

    try {
      final parts = stored.split(':');
      return _encrypter.decrypt64(parts[1], iv: enc.IV.fromBase64(parts[0]));
    } catch (e) {
      // Older versions did not save the IV, so their configs can't be read
      return null;
    }
  }

  Future<void> saveConfig(String config) async {
    _config = config;
    final prefs = await SharedPreferences.getInstance();
    
    final iv = enc.IV.fromSecureRandom(16);
    final encrypted = _encrypter.encrypt(config, iv: iv);
    await prefs.setString('vpn_config', '${iv.base64}:${encrypted.base64}');
    notifyListeners();
  }

  bool get hasConfig => _config != null && _config!.isNotEmpty;

  Future<void> toggleConnection() async {
    if (_status.state == VpnConnectionState.connected) {
      await disconnect();
    } else {
      await connect();
    }
  }

  Future<void> connect() async {
    if (!hasConfig) {
      _setStatus(VpnConnectionState.error, message: "No Config Found");
      return;
    }

    try {
      _setStatus(VpnConnectionState.connecting);

      await _vpnService.connect(_config!);

      _connectedSince = DateTime.now();
      _setStatus(
        VpnConnectionState.connected,
        message: "Securely Connected",
        ip: "Hidden",
      );
    } catch (e) {
      _setStatus(VpnConnectionState.error, message: e.toString());
      // Try to clean up if failed
      await _vpnService.disconnect();
    }
  }

  Future<void> disconnect() async {
    try {
      _setStatus(VpnConnectionState.disconnecting);

      await _vpnService.disconnect();

      _connectedSince = null;
      _setStatus(VpnConnectionState.disconnected, message: "Disconnected");
    } catch (e) {
      _setStatus(VpnConnectionState.error, message: e.toString());
    }
  }

  void _setStatus(VpnConnectionState state, {String? message, String? ip}) {
    _status = _status.copyWith(state: state, message: message, ipAddress: ip);
    notifyListeners();
  }
}

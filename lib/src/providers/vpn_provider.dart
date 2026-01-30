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

  // Encryption keys
  // Note: key length must be 32 chars for AES-256
  final _key = enc.Key.fromUtf8('MySecretKeyForVPNEncryption1234!');
  final _iv = enc.IV.fromLength(16);
  late final enc.Encrypter _encrypter;

  VpnProvider() {
    _encrypter = enc.Encrypter(enc.AES(_key));
    _loadConfig();
  }

  Future<void> _loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final encryptedString = prefs.getString('vpn_config');
    
    if (encryptedString != null && encryptedString.isNotEmpty) {
      try {
        _config = _encrypter.decrypt64(encryptedString, iv: _iv);
      } catch (e) {
        // Fallback for old plaintext config
        _config = encryptedString;
      }
    }
  }

  Future<void> saveConfig(String config) async {
    _config = config;
    final prefs = await SharedPreferences.getInstance();
    
    final encrypted = _encrypter.encrypt(config, iv: _iv);
    await prefs.setString('vpn_config', encrypted.base64);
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

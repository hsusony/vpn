import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/vpn_provider.dart';
import '../models/vpn_status.dart';
import 'setup_guide_screen.dart';
import 'auto_setup_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _showConfigDialog(BuildContext context, VpnProvider provider) {
    final TextEditingController controller = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Enter WireGuard Config"),
        content: TextField(
          controller: controller,
          maxLines: 10,
          decoration: const InputDecoration(
            hintText: "[Interface]\nPrivateKey=...\n...",
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              provider.saveConfig(controller.text);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text("Config Saved!")));
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vpnProvider = Provider.of<VpnProvider>(context);
    final status = vpnProvider.status;
    final isConnected = status.state == VpnConnectionState.connected;
    final isConnecting = status.state == VpnConnectionState.connecting;
    final isDisconnecting = status.state == VpnConnectionState.disconnecting;

    Color primaryColor = isConnected ? Colors.greenAccent : Colors.grey;
    if (status.state == VpnConnectionState.error) {
      primaryColor = Colors.redAccent;
    }

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      appBar: AppBar(
        title: const Text('Flutter Desktop VPN'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AutoSetupScreen()),
            ),
            icon: const Icon(Icons.auto_fix_high),
            tooltip: 'Auto Setup',
          ),
          IconButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SetupGuideScreen()),
            ),
            icon: const Icon(Icons.help_outline),
            tooltip: 'Server Setup Guide',
          ),
          IconButton(
            onPressed: () => _showConfigDialog(context, vpnProvider),
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Status Icon
            const Icon(Icons.shield_outlined, size: 48, color: Colors.white54),
            const SizedBox(height: 20),

            // Status Text
            Text(
              status.state.toString().split('.').last.toUpperCase(),
              style: TextStyle(
                color: primaryColor,
                fontSize: 24,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
            if (status.message != null)
              Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Text(
                  status.message!,
                  style: const TextStyle(color: Colors.white54),
                  textAlign: TextAlign.center,
                ),
              ),

            const SizedBox(height: 60),

            // Connection Button
            GestureDetector(
              onTap: (isConnecting || isDisconnecting)
                  ? null
                  : () => vpnProvider.toggleConnection(),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF2C2C2C),
                  border: Border.all(color: primaryColor, width: 4),
                  boxShadow: [
                    BoxShadow(
                      color: primaryColor.withValues(alpha: 0.3),
                      blurRadius: isConnected ? 30 : 10,
                      spreadRadius: isConnected ? 10 : 2,
                    ),
                  ],
                ),
                child: Center(
                  child: isConnecting || isDisconnecting
                      ? const CircularProgressIndicator()
                      : Icon(
                          Icons.power_settings_new,
                          size: 80,
                          color: primaryColor,
                        ),
                ),
              ),
            ),

            const SizedBox(height: 40),

            if (!vpnProvider.hasConfig)
              const Text(
                "Tap Settings ⚙️ to add VPN Config first",
                style: TextStyle(color: Colors.orangeAccent),
              ),

            // IP Info
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF2C2C2C),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.public, color: Colors.blueAccent),
                  const SizedBox(width: 12),
                  Text(
                    isConnected ? (status.ipAddress ?? "Hidden") : "IP Public",
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

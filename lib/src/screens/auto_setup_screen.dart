import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/ssh_service.dart';
import '../providers/vpn_provider.dart';

class AutoSetupScreen extends StatefulWidget {
  const AutoSetupScreen({super.key});

  @override
  State<AutoSetupScreen> createState() => _AutoSetupScreenState();
}

class _AutoSetupScreenState extends State<AutoSetupScreen> {
  final _ipController = TextEditingController();
  final _passController = TextEditingController();
  bool _isLoading = false;
  String _statusLog = "";

  void _addLog(String log) {
    setState(() {
      _statusLog += "\n> $log";
    });
  }

  Future<void> _startAutoSetup() async {
    if (_ipController.text.isEmpty || _passController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter IP and Password")),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _statusLog = "Starting connection...";
    });

    final ssh = SshService();
    try {
      _addLog("Connecting to ${_ipController.text}...");
      _addLog("Optimizing server setup & retrieving config (Fast Mode)...");

      final config = await ssh.setupServerAndGetConfig(
        host: _ipController.text.trim(),
        password: _passController.text,
      );

      _addLog("Config retrieved!");
      _addLog("Saving...");

      if (!mounted) return;
      await Provider.of<VpnProvider>(context, listen: false).saveConfig(config);
      if (!mounted) return;

      _addLog("Done! You can now go back and connect.");

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Setup Complete! Check Settings.")),
      );

      await Future.delayed(const Duration(seconds: 2));
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      _addLog("Error: $e");
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      appBar: AppBar(
        title: const Text("Auto Server Setup"),
        backgroundColor: Colors.transparent,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            const Text(
              "Magic Setup ✨",
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              "Enter your VPS details and we'll install everything for you.",
              style: TextStyle(color: Colors.white54),
            ),
            const SizedBox(height: 32),
            TextField(
              controller: _ipController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: "Server IP",
                prefixIcon: Icon(Icons.dns, color: Colors.blueAccent),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _passController,
              style: const TextStyle(color: Colors.white),
              obscureText: true,
              decoration: const InputDecoration(
                labelText: "Root Password",
                prefixIcon: Icon(Icons.lock, color: Colors.blueAccent),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _startAutoSetup,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueAccent,
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        "Start Configuration",
                        style: TextStyle(fontSize: 16, color: Colors.white),
                      ),
              ),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    _statusLog,
                    style: const TextStyle(
                      color: Colors.greenAccent,
                      fontFamily: 'Consolas',
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

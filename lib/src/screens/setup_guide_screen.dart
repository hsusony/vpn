import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SetupGuideScreen extends StatelessWidget {
  const SetupGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const String installCommand =
        "wget https://git.io/wireguard -O wireguard-install.sh && bash wireguard-install.sh";
    const String viewConfigCommand = "cat myvpn.conf";

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      appBar: AppBar(
        title: const Text("Server Setup Guide"),
        backgroundColor: Colors.transparent,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStep(
              number: "1",
              title: "Connect to VPS",
              content: "Open CMD and SSH into your server:",
              command: "ssh root@YOUR_SERVER_IP",
            ),
            _buildStep(
              number: "2",
              title: "Install WireGuard",
              content: "Run this command to auto-install:",
              command: installCommand,
            ),
            _buildStep(
              number: "3",
              title: "Get The Configuration",
              content: "After installation, run this to see the config:",
              command: viewConfigCommand,
            ),
            _buildStep(
              number: "4",
              title: "Copy & Paste",
              content:
                  "Copy the output (from [Interface] to Endpoint) and paste it in this app's settings.",
              command: "",
              isCommand: false,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep({
    required String number,
    required String title,
    required String content,
    required String command,
    bool isCommand = true,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF2C2C2C),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: Colors.blueAccent,
                child: Text(
                  number,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(content, style: const TextStyle(color: Colors.white70)),
          if (isCommand && command.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: SelectableText(
                      command,
                      style: const TextStyle(
                        fontFamily: 'Consolas',
                        color: Colors.greenAccent,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.copy,
                      color: Colors.white54,
                      size: 20,
                    ),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: command));
                    },
                    tooltip: "Copy Command",
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

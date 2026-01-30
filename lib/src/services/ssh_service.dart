import 'dart:async';
import 'dart:convert';
import 'package:dartssh2/dartssh2.dart';

class SshService {
  Future<String> setupServerAndGetConfig({
    required String host,
    required String password,
    String username = 'root',
  }) async {
    final socket = await SSHSocket.connect(
      host,
      22,
      timeout: const Duration(seconds: 10),
    );

    final client = SSHClient(
      socket,
      username: username,
      onPasswordRequest: () => password,
    );

    try {
      // Run everything in a single shell command to reduce latency and round-trips
      final output = await _runCommand(client, '''
# 1. ULTIMATE SPEED OPTIMIZATION - Maximum Performance
if ! grep -q "net.core.default_qdisc=fq" /etc/sysctl.conf; then
  cat >> /etc/sysctl.conf << 'EOF'
# ========== ULTRA SPEED CONFIG ==========
# TCP BBR v2 - Google's fastest algorithm
net.core.default_qdisc=fq
net.ipv4.tcp_congestion_control=bbr

# MASSIVE Buffer sizes (256MB) - for gigabit speeds
net.core.rmem_max=268435456
net.core.wmem_max=268435456
net.core.rmem_default=67108864
net.core.wmem_default=67108864
net.ipv4.tcp_rmem=4096 87380 268435456
net.ipv4.tcp_wmem=4096 65536 268435456
net.ipv4.udp_rmem_min=16384
net.ipv4.udp_wmem_min=16384

# Maximum connections and backlog
net.core.somaxconn=65535
net.core.netdev_max_backlog=65535
net.ipv4.tcp_max_syn_backlog=65535
net.ipv4.tcp_max_tw_buckets=2000000
net.ipv4.tcp_tw_reuse=1

# TCP Fast Open - instant connection
net.ipv4.tcp_fastopen=3

# Zero latency settings
net.ipv4.tcp_slow_start_after_idle=0
net.ipv4.tcp_mtu_probing=1
net.ipv4.tcp_timestamps=1
net.ipv4.tcp_sack=1
net.ipv4.tcp_window_scaling=1

# Disable Nagle for real-time speed
net.ipv4.tcp_low_latency=1

# Maximum packet lifetime
net.ipv4.tcp_fin_timeout=10
net.ipv4.tcp_keepalive_time=60
net.ipv4.tcp_keepalive_intvl=10
net.ipv4.tcp_keepalive_probes=6

# IP forwarding optimization
net.ipv4.ip_forward=1
net.ipv4.conf.all.forwarding=1
EOF
  sysctl -p > /dev/null 2>&1
fi

# 2. Check for existing config
CONF_FILE=\$(ls /root/*.conf 2>/dev/null | head -n 1)

if [ -z "\$CONF_FILE" ]; then
  # Not found, install WireGuard
  wget -q https://raw.githubusercontent.com/Nyr/wireguard-install/master/wireguard-install.sh -O wireguard-install.sh
  
  # Run install script with defaults
  printf "\\n\\n\\n" | bash wireguard-install.sh > /dev/null 2>&1
  
  # Check again
  CONF_FILE=\$(ls /root/*.conf 2>/dev/null | head -n 1)
fi

# 3. Optimize WireGuard Config for MAXIMUM Speed
if [ -n "\$CONF_FILE" ]; then
  # Use ultra-fast DNS
  sed -i 's/^DNS = .*/DNS = 1.1.1.1, 8.8.8.8, 1.0.0.1, 8.8.4.4/' "\$CONF_FILE"
  
  # MTU 1420 - optimal for WireGuard
  if ! grep -q "MTU" "\$CONF_FILE"; then
    sed -i '/^\\[Interface\\]/a MTU = 1420' "\$CONF_FILE"
  fi
  
  # PersistentKeepalive for stable connection
  if ! grep -q "PersistentKeepalive" "\$CONF_FILE"; then
    sed -i '/^\\[Peer\\]/a PersistentKeepalive = 25' "\$CONF_FILE"
  fi
fi

# 4. Server-Side Security Hardening (Military-Grade)
# Block all non-VPN traffic and enable strict firewall
if command -v ufw > /dev/null 2>&1; then
  ufw default deny incoming > /dev/null 2>&1
  ufw default allow outgoing > /dev/null 2>&1
  ufw allow 22/tcp > /dev/null 2>&1  # SSH
  ufw allow 51820/udp > /dev/null 2>&1  # WireGuard default port
  ufw --force enable > /dev/null 2>&1
elif command -v firewall-cmd > /dev/null 2>&1; then
  firewall-cmd --permanent --add-port=51820/udp > /dev/null 2>&1
  firewall-cmd --reload > /dev/null 2>&1
fi

# 5. Disable IPv6 to prevent leaks
if ! grep -q "net.ipv6.conf.all.disable_ipv6" /etc/sysctl.conf; then
  cat >> /etc/sysctl.conf << 'EOF'

# Disable IPv6 to prevent DNS/IP leaks
net.ipv6.conf.all.disable_ipv6=1
net.ipv6.conf.default.disable_ipv6=1
net.ipv6.conf.lo.disable_ipv6=1
EOF
  sysctl -p > /dev/null 2>&1
fi

# 6. Also update WireGuard server interface MTU
WG_INTERFACE=\$(wg show 2>/dev/null | head -n1 | awk '{print \$2}' | tr -d ':')
if [ -n "\$WG_INTERFACE" ]; then
  # Set server-side MTU
  ip link set dev "\$WG_INTERFACE" mtu 1420 2>/dev/null
  
  # Restart WireGuard to apply changes
  systemctl restart wg-quick@"\$WG_INTERFACE" 2>/dev/null || true
fi

if [ -n "\$CONF_FILE" ]; then
  cat "\$CONF_FILE"
else
  echo "VPN_SETUP_ERROR_NO_CONFIG"
fi
''');

      if (output.contains("VPN_SETUP_ERROR_NO_CONFIG") ||
          output.trim().isEmpty) {
        throw Exception(
          "Could not verify WireGuard installation or config file.",
        );
      }

      return output;
    } finally {
      client.close();
      await client.done;
    }
  }

  Future<String> _runCommand(SSHClient client, String command) async {
    final session = await client.execute(command);
    // Use decodeStream for better type compatibility
    final stdout = await utf8.decodeStream(session.stdout);
    return stdout;
  }
}

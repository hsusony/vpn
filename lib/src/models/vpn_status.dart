enum VpnConnectionState {
  disconnected,
  connecting,
  connected,
  disconnecting,
  error,
}

class VpnStatus {
  final VpnConnectionState state;
  final String? message;
  final String? ipAddress; // Simulated for now

  VpnStatus({
    this.state = VpnConnectionState.disconnected,
    this.message,
    this.ipAddress,
  });

  VpnStatus copyWith({
    VpnConnectionState? state,
    String? message,
    String? ipAddress,
  }) {
    return VpnStatus(
      state: state ?? this.state,
      message: message ?? this.message,
      ipAddress: ipAddress ?? this.ipAddress,
    );
  }
}

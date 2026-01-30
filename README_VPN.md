# Flutter Desktop VPN Project

## Setup Instructions

### 1. Prerequisites (Environment)
- **Visual Studio 2022** (with "Desktop development with C++" workload installed).
- **Flutter SDK** (Activated for Windows: `flutter config --enable-windows-desktop`).

### 2. VPN Backend (Critical)
Flutter is just the UI. To make this a REAL VPN, you need a backend engine.
The recommended approach is using **WireGuard**.

1.  Download the **WireGuard** Windows client from [wireguard.com](https://www.wireguard.com/install/).
2.  In a real production app, you would:
    -   Bundle the `wireguard.exe` or `wg-quick.exe` inside your app.
    -   Or use a library like `wireguard-dart` or C++ FFI.

### 3. Running the App
The current project contains a **Mock Service** (`vpn_service.dart`) that simulates connection delays so you can work on the UI immediately.

Run in terminal:
```bash
flutter run -d windows
```

### 4. Making it Real
To make it real, edit `lib/src/services/vpn_service.dart`:

```dart
// Example of real command execution
await Process.run('wireguard.exe', ['/installtunnelservice', 'config_path.conf']);
```

You will need Administrator privileges. To request Admin rights on startup, you must modify `windows/runner/runner.exe.manifest` in the `windows` folder.

## Folder Structure
- `lib/src/models`: Data structures (Status enums).
- `lib/src/providers`: App State (Connection logic).
- `lib/src/screens`: UI Screens.
- `lib/src/services`: System interactions (Shell commands).

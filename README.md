# Secure VPN

A Windows desktop client for [WireGuard](https://www.wireguard.com/), built with Flutter.

## Features

- Connect and disconnect a WireGuard tunnel with one button
- Paste an existing WireGuard config, or let **Auto Setup** configure a Linux server over SSH
- Built-in server setup guide

## Requirements

- Windows with [WireGuard](https://www.wireguard.com/install/) installed in `C:\Program Files\WireGuard`
- Administrator approval when connecting and disconnecting
- To build: the Flutter SDK (Dart 3.10.4 or newer) and Visual Studio 2022 with **Desktop development with C++**

## Run

```bash
flutter pub get
flutter run -d windows
```

Open **Settings** and paste your WireGuard config, then press the power button.

**Auto Setup** signs in to your server as `root` and changes its network settings, so use it only on a server you own.
To set a server up by hand, see [SERVER_SETUP.md](SERVER_SETUP.md) (Arabic).

## Test

```bash
flutter test
```

## Project structure

| Path | Contents |
|---|---|
| `lib/src/screens` | Home, Auto Setup and setup guide screens |
| `lib/src/providers` | Connection state and saved config |
| `lib/src/services` | WireGuard and SSH commands |
| `lib/src/models` | Connection status |

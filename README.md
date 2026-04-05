# DuckBot New

Native Android companion app for duck-cli

## Features

- **Home** — Status dashboard with quick action buttons, system info (battery, network, storage)
- **Tools** — Browse 40+ duck-cli tools by category (Android, Desktop, Web, Crypto, Grow, Memory, Agent, Cron, Skills, Workflow), search/filter
- **Install** — Step-by-step Termux bootstrap UI with copy-to-clipboard, progress tracking, installation verification
- **Connect** — Local/Remote/Tailscale connection manager, saved connections, auto-discovery of local duck-cli
- **Chat** — Command interface to duck-cli runtime with quick action buttons
- **Settings** — Telegram bot config, LM Studio connection, OpenClaw gateway, dark mode, notifications, about

## Installation

### From APK (pre-built)
Download `DuckBot-New.apk` from the releases section and install on your Android device.

### Build from source
```bash
git clone https://github.com/Franzferdinan51/DuckBot-New.git
cd DuckBot-New
flutter pub get
flutter build apk --debug
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

## Requirements

- Android 6.0+ (API 23)
- Termux (for native phone installation of duck-cli)
- duck-cli running locally (127.0.0.1:18789) or remotely

## Duck CLI Bootstrap (on phone)

Once Termux is installed, run:
```bash
curl -sSL https://git.io/duck-termux | bash
```

Or manually:
```bash
pkg update && pkg install nodejs git
git clone --depth=1 https://github.com/Franzferdinan51/duck-cli.git
cd duck-cli && npm install && npm run build
```

## Tech Stack

- Flutter 3.x / Dart
- Material Design 3
- Provider state management
- HTTP client for duck-cli gateway communication

## Related

- duck-cli: https://github.com/Franzferdinan51/duck-cli
- DuckBot-Go-Apple: https://github.com/Franzferdinan51/DuckBot-Go-Apple
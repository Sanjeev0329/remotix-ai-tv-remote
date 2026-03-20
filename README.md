# Samsung TV Remote (Flutter)

A Flutter mobile app that acts as a remote control for **Samsung Smart TVs (2016+)** running Tizen OS. The app connects over WiFi using the Samsung WebSocket Remote Control API.

## Requirements

- Phone and Samsung TV on the **same WiFi network**
- Samsung TV (2016 or newer, Tizen OS)
- Flutter SDK 3.0+

## Features

- **TV discovery**: Scan the network for Samsung TVs (mDNS)
- **Manual add**: Add a TV by IP if discovery doesn’t find it
- **Remote control**: Power, Volume, Channel, Navigation (D-pad), Home, Back, Mute

## Project structure (Clean / MVVM)

```
lib/
├── main.dart                 # App entry
├── app.dart                  # MaterialApp + Provider
├── core/
│   ├── constants/            # API endpoints, ports
│   └── theme/                # App theme
├── models/                   # Data models
│   ├── tv_device.dart
│   ├── connection_state.dart
│   └── remote_command.dart
├── services/                 # Business logic / API
│   ├── remote_service.dart   # WebSocket connection + send keys
│   └── tv_discovery_service.dart  # mDNS discovery
├── providers/                # State (ViewModel layer)
│   └── tv_remote_provider.dart
├── ui/
│   ├── screens/
│   │   ├── tv_list_screen.dart
│   │   └── remote_control_screen.dart
│   └── widgets/
│       ├── connection_status_indicator.dart
│       └── remote_button.dart
└── utils/
    └── logger.dart
```

## Run

```bash
flutter pub get
flutter run
```

## Samsung TV setup

1. On the TV: **Settings → General → External Device Manager → Device Connect Manager**
2. Set **Access Notification** to **First time only** (so the TV doesn’t ask every time)
3. Ensure the TV is on and connected to the same WiFi as the phone

## API

- **WebSocket**: `ws://TV_IP:8001/api/v2/channels/samsung.remote.control`
- Commands are sent as JSON, e.g. `KEY_VOLUP`, `KEY_HOME`, `KEY_ENTER` (see `remote_command.dart`).

## License

MIT

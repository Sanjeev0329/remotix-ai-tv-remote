# Remotix – AI Universal Smart TV Remote (Flutter)

A Flutter mobile app that acts as a remote control for Universal Smart TVs (2016+).
The app connects over Wi-Fi and supports Samsung TVs using the Samsung Smart TV WebSocket Remote API, with voice-enabled smart control.

## Requirements

- Phone and Samsung TV on the **same WiFi network**
- Smart TV (Samsung 2016+ recommended)
- Flutter SDK 3.0+

## Features

- **TTV discovery: Scan the network for devices (mDNS)
- **Manual add: Add a TV by IP if discovery fails
- **Remote control: Power, Volume, Channel, Navigation (D-pad), Home, Back, Mute
- **Voice control: Speak commands like “volume up”, “open YouTube”
- **Smart actions: Voice → command mapping (e.g., play song → search on YouTube)
- **Auto reconnect: Saves and reconnects to last connected TV

## Project structure (Clean / MVVM)

```
lib/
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
│   ├── tv_discovery_service.dart  # mDNS discovery
│   └── voice_command_service.dart # Voice → command logic
├── providers/                # State (ViewModel layer)
│   ├── tv_remote_provider.dart
│   └── voice_provider.dart
├── ui/
│   ├── screens/
│   │   ├── tv_list_screen.dart
│   │   └── remote_control_screen.dart
│   └── widgets/
│       ├── connection_status_indicator.dart
│       ├── remote_button.dart
│       └── circular_dpad.dart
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

## Notes
Notes

_Voice commands are simulated using search and navigation
_Works best on modern Smart TVs (2016+)
_Full universal support (LG, Android TV) is extendable

## License

MIT

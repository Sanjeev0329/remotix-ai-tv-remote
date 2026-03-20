/// Remote key commands supported by Samsung Tizen TV WebSocket API.
/// See Samsung remote control API for full key list.
class RemoteCommand {
  const RemoteCommand._(this.key);

  final String key;

  // Power & basic
  static const power = RemoteCommand._('KEY_POWER');
  static const powerOff = RemoteCommand._('KEY_POWEROFF');

  // Volume
  static const volumeUp = RemoteCommand._('KEY_VOLUP');
  static const volumeDown = RemoteCommand._('KEY_VOLDOWN');
  static const mute = RemoteCommand._('KEY_MUTE');

  // Channel
  static const channelUp = RemoteCommand._('KEY_CHUP');
  static const channelDown = RemoteCommand._('KEY_CHDOWN');

  // Navigation
  static const up = RemoteCommand._('KEY_UP');
  static const down = RemoteCommand._('KEY_DOWN');
  static const left = RemoteCommand._('KEY_LEFT');
  static const right = RemoteCommand._('KEY_RIGHT');
  static const enter = RemoteCommand._('KEY_ENTER');

  // System
  static const home = RemoteCommand._('KEY_HOME');
  /// Many Samsung TVs respond to KEY_RETURN as the effective back/navigation key.
  /// Keep KEY_BACK available as well (some models/apps may prefer it).
  static const back = RemoteCommand._('KEY_RETURN');
  static const backAlt = RemoteCommand._('KEY_BACK');
  static const exit = RemoteCommand._('KEY_EXIT');
  static const menu = RemoteCommand._('KEY_MENU');
  static const info = RemoteCommand._('KEY_INFO');

  /// JSON payload for WebSocket as per Samsung API.
  Map<String, dynamic> toJson() {
    return {
      'method': 'ms.remote.control',
      'params': {
        'Cmd': 'Click',
        'DataOfCmd': key,
        'Option': 'false',
        'TypeOfRemote': 'SendRemoteKey',
      },
    };
  }
}

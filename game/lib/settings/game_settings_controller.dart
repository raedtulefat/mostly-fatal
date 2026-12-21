import 'package:mostly_fatal/settings/settings_storage.dart';

enum GameSettingToggle {
  cardSounds(true),
  developerMode(true),
  promptBanner(false),
  debugEnabled(true),
  debugInfoText(true),
  debugRenderCounter(true),
  debugGameLogs(true),
  debugGameboardOutline(true),
  debugScreenTiles(true);

  const GameSettingToggle(this.defaultValue);
  final bool defaultValue;
}

class GameSettingsController {
  GameSettingsController(this._storage);

  final SettingsStorage _storage;
  // Only explicit choices belong in storage. Other settings follow the game.
  final Map<GameSettingToggle, bool> _overrides = {};
  bool _loaded = false;

  Future<void> load() async {
    if (_loaded) {
      return;
    }
    final raw = await _storage.load();
    _overrides.clear();
    for (final entry in raw.entries) {
      final toggle = _toggleForKey(entry.key);
      if (toggle == null) {
        continue;
      }
      _overrides[toggle] = entry.value;
    }
    _loaded = true;
  }

  bool get(GameSettingToggle key) => _overrides[key] ?? key.defaultValue;

  Future<void> set(GameSettingToggle key, bool value) async {
    _overrides[key] = value;
    await _storage.save(_serialize());
  }

  Map<GameSettingToggle, bool> snapshot() {
    return Map<GameSettingToggle, bool>.unmodifiable({
      for (final key in GameSettingToggle.values) key: get(key),
    });
  }

  Map<String, bool> _serialize() {
    return <String, bool>{
      for (final entry in _overrides.entries) entry.key.name: entry.value,
    };
  }

  GameSettingToggle? _toggleForKey(String key) {
    for (final toggle in GameSettingToggle.values) {
      if (toggle.name == key) {
        return toggle;
      }
    }
    return null;
  }
}

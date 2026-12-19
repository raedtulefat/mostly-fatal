import 'package:shared_preferences/shared_preferences.dart';

enum PiProvider {
  qwen,
  openai,
}

class PiModelPrefs {
  static const String _kProviderKey = 'pi.provider';
  static const String _kOllamaModelIdKey = 'pi.model.ollama';
  static const String _kOpenAiCodexModelIdKey = 'pi.model.openaiCodex';

  static Future<PiProvider?> loadProvider() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kProviderKey);
    return switch (raw) {
      'qwen' => PiProvider.qwen,
      'openai' => PiProvider.openai,
      _ => null,
    };
  }

  static Future<void> saveProvider(PiProvider provider) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = switch (provider) {
      PiProvider.qwen => 'qwen',
      PiProvider.openai => 'openai',
    };
    await prefs.setString(_kProviderKey, raw);
  }

  static Future<String?> loadOllamaModelId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kOllamaModelIdKey);
  }

  static Future<void> saveOllamaModelId(String modelId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kOllamaModelIdKey, modelId);
  }

  static Future<String?> loadOpenAiCodexModelId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kOpenAiCodexModelIdKey);
  }

  static Future<void> saveOpenAiCodexModelId(String modelId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kOpenAiCodexModelIdKey, modelId);
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kProviderKey);
  }
}

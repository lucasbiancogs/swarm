import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as path;

class PreferencesService {
  static String get _preferencesPath {
    final home = Platform.environment['HOME'] ?? '/';
    return path.join(home, '.terminal_wrapper', 'preferences.json');
  }

  static Future<void> _ensureDirectory() async {
    final file = File(_preferencesPath);
    final dir = file.parent;
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
  }

  static Future<Map<String, dynamic>> _loadPreferences() async {
    try {
      final file = File(_preferencesPath);
      if (await file.exists()) {
        final content = await file.readAsString();
        return jsonDecode(content) as Map<String, dynamic>;
      }
    } catch (_) {}
    return {};
  }

  static Future<void> _savePreferences(Map<String, dynamic> prefs) async {
    await _ensureDirectory();
    final file = File(_preferencesPath);
    const encoder = JsonEncoder.withIndent('  ');
    await file.writeAsString(encoder.convert(prefs));
  }

  static Future<String?> getSelectedThemeName() async {
    final prefs = await _loadPreferences();
    return prefs['selectedTheme'] as String?;
  }

  static Future<void> setSelectedThemeName(String themeName) async {
    final prefs = await _loadPreferences();
    prefs['selectedTheme'] = themeName;
    await _savePreferences(prefs);
  }
}

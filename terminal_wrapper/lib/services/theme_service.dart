import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as path;
import '../models/terminal_theme.dart';
import '../themes/builtin_themes.dart';

class ThemeService {
  static String get _themesDirectory {
    final home = Platform.environment['HOME'] ?? '/';
    return path.join(home, '.terminal_wrapper', 'themes');
  }

  static Future<void> ensureThemesDirectory() async {
    final dir = Directory(_themesDirectory);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
  }

  static Future<String> exportTheme(TerminalTheme theme) async {
    await ensureThemesDirectory();

    final fileName = '${theme.name.toLowerCase().replaceAll(' ', '_')}.json';
    final filePath = path.join(_themesDirectory, fileName);
    final file = File(filePath);

    const encoder = JsonEncoder.withIndent('  ');
    final jsonString = encoder.convert(theme.toJson());
    await file.writeAsString(jsonString);

    return filePath;
  }

  static Future<TerminalTheme?> importTheme(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        return null;
      }

      final jsonString = await file.readAsString();
      final json = jsonDecode(jsonString) as Map<String, dynamic>;
      return TerminalTheme.fromJson(json);
    } catch (e) {
      return null;
    }
  }

  static Future<List<TerminalTheme>> loadCustomThemes() async {
    await ensureThemesDirectory();

    final dir = Directory(_themesDirectory);
    final themes = <TerminalTheme>[];

    await for (final entity in dir.list()) {
      if (entity is File && entity.path.endsWith('.json')) {
        final theme = await importTheme(entity.path);
        if (theme != null) {
          themes.add(theme);
        }
      }
    }

    return themes;
  }

  static Future<List<TerminalTheme>> loadAllThemes() async {
    final customThemes = await loadCustomThemes();
    return [...BuiltinThemes.all, ...customThemes];
  }

  static Future<void> deleteTheme(String themeName) async {
    final fileName = '${themeName.toLowerCase().replaceAll(' ', '_')}.json';
    final filePath = path.join(_themesDirectory, fileName);
    final file = File(filePath);

    if (await file.exists()) {
      await file.delete();
    }
  }

  static String get themesDirectoryPath => _themesDirectory;

  static Future<TerminalTheme?> findThemeByName(String name) async {
    // Check builtin themes first
    for (final theme in BuiltinThemes.all) {
      if (theme.name == name) {
        return theme;
      }
    }

    // Check custom themes
    final customThemes = await loadCustomThemes();
    for (final theme in customThemes) {
      if (theme.name == name) {
        return theme;
      }
    }

    return null;
  }
}

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../models/terminal_theme.dart' as app;
import '../services/theme_service.dart';
import '../themes/builtin_themes.dart';

class ThemeSelector extends StatefulWidget {
  final app.TerminalTheme currentTheme;
  final ValueChanged<app.TerminalTheme> onThemeChanged;

  const ThemeSelector({
    super.key,
    required this.currentTheme,
    required this.onThemeChanged,
  });

  @override
  State<ThemeSelector> createState() => _ThemeSelectorState();
}

class _ThemeSelectorState extends State<ThemeSelector> {
  List<app.TerminalTheme> _customThemes = [];

  @override
  void initState() {
    super.initState();
    _loadCustomThemes();
  }

  Future<void> _loadCustomThemes() async {
    final themes = await ThemeService.loadCustomThemes();
    setState(() {
      _customThemes = themes;
    });
  }

  List<app.TerminalTheme> get _allThemes => [...BuiltinThemes.all, ..._customThemes];

  Future<void> _exportCurrentTheme() async {
    try {
      final filePath = await ThemeService.exportTheme(widget.currentTheme);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Theme exported to: $filePath'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }

  Future<void> _importTheme() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result != null && result.files.single.path != null) {
        final theme = await ThemeService.importTheme(result.files.single.path!);
        if (theme != null) {
          await _loadCustomThemes();
          widget.onThemeChanged(theme);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Theme "${theme.name}" imported')),
            );
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Invalid theme file')),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Import failed: $e')),
        );
      }
    }
  }

  Future<void> _openThemesFolder() async {
    final path = ThemeService.themesDirectoryPath;
    await ThemeService.ensureThemesDirectory();
    // Open in Finder on macOS
    await Process.run('open', [path]);
  }

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<dynamic>(
      tooltip: 'Theme Options',
      icon: const Icon(Icons.palette_outlined, size: 20),
      onSelected: (value) {
        if (value is app.TerminalTheme) {
          widget.onThemeChanged(value);
        } else if (value == 'export') {
          _exportCurrentTheme();
        } else if (value == 'import') {
          _importTheme();
        } else if (value == 'open_folder') {
          _openThemesFolder();
        } else if (value == 'reload') {
          _loadCustomThemes();
        }
      },
      itemBuilder: (context) {
        return [
          // Theme selection section
          const PopupMenuItem<void>(
            enabled: false,
            height: 30,
            child: Text(
              'THEMES',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
          ),
          ..._allThemes.map((theme) {
            final isBuiltin = BuiltinThemes.all.any((t) => t.name == theme.name);
            return PopupMenuItem<app.TerminalTheme>(
              value: theme,
              child: Row(
                children: [
                  Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: theme.background,
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Center(
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: theme.foreground,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(theme.name),
                  ),
                  if (!isBuiltin)
                    const Icon(Icons.folder_outlined, size: 14, color: Colors.grey),
                  if (theme.name == widget.currentTheme.name) ...[
                    const SizedBox(width: 8),
                    const Icon(Icons.check, size: 16),
                  ],
                ],
              ),
            );
          }),
          const PopupMenuDivider(),
          // Actions section
          const PopupMenuItem<void>(
            enabled: false,
            height: 30,
            child: Text(
              'ACTIONS',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
          ),
          const PopupMenuItem<String>(
            value: 'export',
            child: Row(
              children: [
                Icon(Icons.download_outlined, size: 18),
                SizedBox(width: 12),
                Text('Export Current Theme'),
              ],
            ),
          ),
          const PopupMenuItem<String>(
            value: 'import',
            child: Row(
              children: [
                Icon(Icons.upload_outlined, size: 18),
                SizedBox(width: 12),
                Text('Import Theme...'),
              ],
            ),
          ),
          const PopupMenuItem<String>(
            value: 'open_folder',
            child: Row(
              children: [
                Icon(Icons.folder_open_outlined, size: 18),
                SizedBox(width: 12),
                Text('Open Themes Folder'),
              ],
            ),
          ),
          const PopupMenuItem<String>(
            value: 'reload',
            child: Row(
              children: [
                Icon(Icons.refresh, size: 18),
                SizedBox(width: 12),
                Text('Reload Themes'),
              ],
            ),
          ),
        ];
      },
    );
  }
}

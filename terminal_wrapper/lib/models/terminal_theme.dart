import 'package:flutter/material.dart';

class TerminalTheme {
  final String name;

  // Core colors
  final Color background;
  final Color foreground;
  final Color cursor;
  final Color selection;

  // UI accent colors
  final Color primary;
  final Color secondary;
  final Color accent;
  final Color border;

  // Semantic colors
  final Color error;
  final Color warning;
  final Color success;
  final Color info;

  // Text variations
  final Color mutedText;
  final Color brightText;

  // Additional UI colors
  final Color surface;
  final Color overlay;

  final String fontFamily;
  final double fontSize;

  const TerminalTheme({
    required this.name,
    required this.background,
    required this.foreground,
    required this.cursor,
    required this.selection,
    required this.primary,
    required this.secondary,
    required this.accent,
    required this.border,
    required this.error,
    required this.warning,
    required this.success,
    required this.info,
    required this.mutedText,
    required this.brightText,
    required this.surface,
    required this.overlay,
    this.fontFamily = 'Menlo',
    this.fontSize = 14.0,
  });

  // Convert Color to hex string (e.g., "#FF5555")
  static String _colorToHex(Color color) {
    final r = (color.r * 255).round().toRadixString(16).padLeft(2, '0');
    final g = (color.g * 255).round().toRadixString(16).padLeft(2, '0');
    final b = (color.b * 255).round().toRadixString(16).padLeft(2, '0');
    return '#${r.toUpperCase()}${g.toUpperCase()}${b.toUpperCase()}';
  }

  // Parse hex string to Color (supports "#RGB", "#RRGGBB", "#AARRGGBB")
  static Color _hexToColor(String hex) {
    hex = hex.replaceFirst('#', '');
    if (hex.length == 3) {
      hex = hex.split('').map((c) => '$c$c').join();
    }
    if (hex.length == 6) {
      hex = 'FF$hex';
    }
    final value = int.parse(hex, radix: 16);
    return Color.from(
      alpha: ((value >> 24) & 0xFF) / 255.0,
      red: ((value >> 16) & 0xFF) / 255.0,
      green: ((value >> 8) & 0xFF) / 255.0,
      blue: (value & 0xFF) / 255.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'background': _colorToHex(background),
      'foreground': _colorToHex(foreground),
      'cursor': _colorToHex(cursor),
      'selection': _colorToHex(selection),
      'primary': _colorToHex(primary),
      'secondary': _colorToHex(secondary),
      'accent': _colorToHex(accent),
      'border': _colorToHex(border),
      'error': _colorToHex(error),
      'warning': _colorToHex(warning),
      'success': _colorToHex(success),
      'info': _colorToHex(info),
      'mutedText': _colorToHex(mutedText),
      'brightText': _colorToHex(brightText),
      'surface': _colorToHex(surface),
      'overlay': _colorToHex(overlay),
      'fontFamily': fontFamily,
      'fontSize': fontSize,
    };
  }

  factory TerminalTheme.fromJson(Map<String, dynamic> json) {
    return TerminalTheme(
      name: json['name'] as String,
      background: _hexToColor(json['background'] as String),
      foreground: _hexToColor(json['foreground'] as String),
      cursor: _hexToColor(json['cursor'] as String),
      selection: _hexToColor(json['selection'] as String),
      primary: _hexToColor(json['primary'] as String),
      secondary: _hexToColor(json['secondary'] as String),
      accent: _hexToColor(json['accent'] as String),
      border: _hexToColor(json['border'] as String),
      error: _hexToColor(json['error'] as String),
      warning: _hexToColor(json['warning'] as String),
      success: _hexToColor(json['success'] as String),
      info: _hexToColor(json['info'] as String),
      mutedText: _hexToColor(json['mutedText'] as String),
      brightText: _hexToColor(json['brightText'] as String),
      surface: _hexToColor(json['surface'] as String),
      overlay: _hexToColor(json['overlay'] as String),
      fontFamily: json['fontFamily'] as String? ?? 'Menlo',
      fontSize: (json['fontSize'] as num?)?.toDouble() ?? 14.0,
    );
  }

  TerminalTheme copyWith({
    String? name,
    Color? background,
    Color? foreground,
    Color? cursor,
    Color? selection,
    Color? primary,
    Color? secondary,
    Color? accent,
    Color? border,
    Color? error,
    Color? warning,
    Color? success,
    Color? info,
    Color? mutedText,
    Color? brightText,
    Color? surface,
    Color? overlay,
    String? fontFamily,
    double? fontSize,
  }) {
    return TerminalTheme(
      name: name ?? this.name,
      background: background ?? this.background,
      foreground: foreground ?? this.foreground,
      cursor: cursor ?? this.cursor,
      selection: selection ?? this.selection,
      primary: primary ?? this.primary,
      secondary: secondary ?? this.secondary,
      accent: accent ?? this.accent,
      border: border ?? this.border,
      error: error ?? this.error,
      warning: warning ?? this.warning,
      success: success ?? this.success,
      info: info ?? this.info,
      mutedText: mutedText ?? this.mutedText,
      brightText: brightText ?? this.brightText,
      surface: surface ?? this.surface,
      overlay: overlay ?? this.overlay,
      fontFamily: fontFamily ?? this.fontFamily,
      fontSize: fontSize ?? this.fontSize,
    );
  }
}

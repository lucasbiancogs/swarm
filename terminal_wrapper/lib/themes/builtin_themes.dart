import 'package:flutter/material.dart';
import '../models/terminal_theme.dart';

class BuiltinThemes {
  static const TerminalTheme dark = TerminalTheme(
    name: 'Dark',
    background: Color(0xFF1E1E1E),
    foreground: Color(0xFFD4D4D4),
    cursor: Color(0xFFAEAFAD),
    selection: Color(0xFF264F78),
    primary: Color(0xFF569CD6),
    secondary: Color(0xFF4EC9B0),
    accent: Color(0xFFC586C0),
    border: Color(0xFF3C3C3C),
    error: Color(0xFFF14C4C),
    warning: Color(0xFFCCA700),
    success: Color(0xFF89D185),
    info: Color(0xFF3794FF),
    mutedText: Color(0xFF6A6A6A),
    brightText: Color(0xFFFFFFFF),
    surface: Color(0xFF252526),
    overlay: Color(0xFF2D2D2D),
  );

  static const TerminalTheme light = TerminalTheme(
    name: 'Light',
    background: Color(0xFFFFFFFF),
    foreground: Color(0xFF333333),
    cursor: Color(0xFF000000),
    selection: Color(0xFFADD6FF),
    primary: Color(0xFF0066B8),
    secondary: Color(0xFF16825D),
    accent: Color(0xFFAF00DB),
    border: Color(0xFFE5E5E5),
    error: Color(0xFFE51400),
    warning: Color(0xFFBF8803),
    success: Color(0xFF388A34),
    info: Color(0xFF1A85FF),
    mutedText: Color(0xFF717171),
    brightText: Color(0xFF000000),
    surface: Color(0xFFF3F3F3),
    overlay: Color(0xFFEAEAEA),
  );

  static List<TerminalTheme> get all => [dark, light];
}

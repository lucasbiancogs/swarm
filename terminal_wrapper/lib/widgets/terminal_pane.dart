import 'package:flutter/material.dart';
import 'package:xterm/xterm.dart';
import '../models/terminal_theme.dart' as app;
import '../models/terminal_session.dart';

class TerminalPane extends StatelessWidget {
  final app.TerminalTheme theme;
  final bool isFocused;
  final VoidCallback? onFocusRequest;
  final TerminalSession session;

  const TerminalPane({
    super.key,
    required this.theme,
    required this.session,
    this.isFocused = false,
    this.onFocusRequest,
  });

  TerminalTheme _buildXtermTheme() {
    final t = theme;
    return TerminalTheme(
      cursor: t.cursor,
      selection: t.selection.withValues(alpha: 0.5),
      foreground: t.foreground,
      background: t.background,
      black: t.surface,
      red: t.error,
      green: t.success,
      yellow: t.warning,
      blue: t.info,
      magenta: t.accent,
      cyan: t.secondary,
      white: t.foreground,
      brightBlack: t.mutedText,
      brightRed: t.error,
      brightGreen: t.success,
      brightYellow: t.warning,
      brightBlue: t.primary,
      brightMagenta: t.accent,
      brightCyan: t.secondary,
      brightWhite: t.brightText,
      searchHitBackground: t.selection,
      searchHitBackgroundCurrent: t.primary,
      searchHitForeground: t.background,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => onFocusRequest?.call(),
      child: Container(
        decoration: BoxDecoration(
          color: theme.background,
          border: isFocused
              ? Border.all(color: theme.primary, width: 2)
              : Border.all(color: theme.border, width: 1),
        ),
        child: TerminalView(
          session.terminal,
          controller: session.terminalController,
          theme: _buildXtermTheme(),
          textStyle: TerminalStyle(
            fontFamily: theme.fontFamily,
            fontSize: theme.fontSize,
          ),
          autofocus: isFocused,
          onSecondaryTapDown: (details, offset) {},
        ),
      ),
    );
  }
}

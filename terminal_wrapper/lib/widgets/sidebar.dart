import 'package:flutter/material.dart';
import '../models/terminal_theme.dart' as app;
import '../models/terminal_status.dart';
import 'bee_sprite.dart';

class Sidebar extends StatelessWidget {
  final app.TerminalTheme theme;
  final List<TerminalInfo> terminals;
  final String? focusedTerminalId;
  final ValueChanged<String>? onTerminalSelected;
  final double width;

  const Sidebar({
    super.key,
    required this.theme,
    required this.terminals,
    this.focusedTerminalId,
    this.onTerminalSelected,
    this.width = 220,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      color: theme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          Expanded(
            child: ListView.builder(
              itemCount: terminals.length,
              itemBuilder: (context, index) {
                final terminal = terminals[index];
                return _TerminalListItem(
                  theme: theme,
                  terminal: terminal,
                  isFocused: terminal.id == focusedTerminalId,
                  onTap: () => onTerminalSelected?.call(terminal.id),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: theme.border, width: 1)),
      ),
      child: Row(
        children: [
          Text(
            'TERMINALS',
            style: TextStyle(
              color: theme.mutedText,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const Spacer(),
          Text(
            '${terminals.length}',
            style: TextStyle(color: theme.mutedText, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _TerminalListItem extends StatelessWidget {
  final app.TerminalTheme theme;
  final TerminalInfo terminal;
  final bool isFocused;
  final VoidCallback? onTap;

  const _TerminalListItem({
    required this.theme,
    required this.terminal,
    required this.isFocused,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isFocused ? theme.selection : Colors.transparent,
          border: Border(
            left: BorderSide(
              color: isFocused ? theme.primary : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Row(
          children: [
            _buildStatusIndicator(),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    terminal.workingDirectory.isEmpty
                        ? '~'
                        : terminal.workingDirectory,
                    style: TextStyle(
                      color: isFocused ? theme.foreground : theme.mutedText,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (terminal.currentProcess.isNotEmpty &&
                      !_isShell(terminal.currentProcess))
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        terminal.currentProcess,
                        style: TextStyle(
                          color: terminal.status == TerminalStatus.running
                              ? theme.warning
                              : theme.mutedText,
                          fontSize: 11,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _isShell(String process) {
    final shells = [
      'zsh',
      'bash',
      'sh',
      'fish',
      'tcsh',
      'ksh',
      '-zsh',
      '-bash',
      'login',
    ];
    final baseName = process.split('/').last;
    return shells.contains(baseName.toLowerCase());
  }

  Widget _buildStatusIndicator() {
    return BeeSprite(status: terminal.status, size: 40);
  }
}

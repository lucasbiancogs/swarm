import 'dart:io';

class ShellService {
  static String getDefaultShell() {
    // Try to get shell from environment
    final shell = Platform.environment['SHELL'];
    if (shell != null && shell.isNotEmpty) {
      return shell;
    }

    // Fallback to common shells
    if (File('/bin/zsh').existsSync()) {
      return '/bin/zsh';
    }
    if (File('/bin/bash').existsSync()) {
      return '/bin/bash';
    }

    // Last resort
    return '/bin/sh';
  }

  static String getShellName(String shellPath) {
    return shellPath.split('/').last;
  }

  static Map<String, String> getEnvironment() {
    final env = Map<String, String>.from(Platform.environment);

    // Set TERM to xterm-256color for proper color support
    env['TERM'] = 'xterm-256color';

    // Set COLORTERM for true color support
    env['COLORTERM'] = 'truecolor';

    return env;
  }

  static String getHomeDirectory() {
    return Platform.environment['HOME'] ?? '/';
  }
}

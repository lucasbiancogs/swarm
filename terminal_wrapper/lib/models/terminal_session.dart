import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:xterm/xterm.dart';
import 'package:flutter_pty/flutter_pty.dart';
import 'terminal_status.dart';
import '../services/shell_service.dart';

typedef TerminalInfoCallback = void Function(TerminalInfo info);

class TerminalSession {
  final String id;
  final TerminalInfoCallback? onInfoChanged;

  late final Terminal terminal;
  late final TerminalController terminalController;
  Pty? _pty;
  Timer? _statusTimer;
  StreamSubscription? _ptyOutputSubscription;
  bool _isDisposed = false;

  String _workingDirectory = '';
  String _currentProcess = '';
  TerminalStatus _status = TerminalStatus.idle;

  DateTime? _lastOutputTime;
  static const _idleThreshold = Duration(milliseconds: 300);

  TerminalSession({
    required this.id,
    String? initialDirectory,
    this.onInfoChanged,
  }) {
    terminal = Terminal(maxLines: 10000);
    terminalController = TerminalController();
    _workingDirectory = ShellService.getHomeDirectory();
    _startPty(initialDirectory);
    _startStatusPolling();
  }

  void _startStatusPolling() {
    _statusTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      _updateProcessInfo();
    });
  }

  Future<void> _updateProcessInfo() async {
    if (_isDisposed || _pty == null) return;

    try {
      final pid = _pty!.pid;

      final result = await Process.run('ps', [
        '-o', 'comm=,state=',
        '-p', pid.toString(),
      ]);

      if (result.exitCode == 0) {
        final output = result.stdout.toString().trim();
        if (output.isNotEmpty) {
          final parts = output.split(RegExp(r'\s+'));
          final processName = parts.isNotEmpty ? parts[0] : '';

          final childResult = await Process.run('pgrep', ['-P', pid.toString()]);
          String fgProcess = processName;

          if (childResult.exitCode == 0) {
            final childPids =
                childResult.stdout.toString().trim().split('\n').where((s) => s.isNotEmpty);
            if (childPids.isNotEmpty) {
              final lastChildPid = childPids.last;
              final childNameResult = await Process.run('ps', ['-o', 'comm=', '-p', lastChildPid]);
              if (childNameResult.exitCode == 0) {
                final childName = childNameResult.stdout.toString().trim();
                if (childName.isNotEmpty) {
                  fgProcess = childName;
                }
              }
            }
          }

          final cwdResult = await Process.run('lsof', ['-p', pid.toString(), '-Fn']);
          if (cwdResult.exitCode == 0) {
            final lines = cwdResult.stdout.toString().split('\n');
            for (final line in lines) {
              if (line.startsWith('n') && line.contains('/') && !line.contains('->')) {
                final path = line.substring(1);
                if (await Directory(path).exists()) {
                  _workingDirectory = path;
                  break;
                }
              }
            }
          }

          final now = DateTime.now();
          final isRecentOutput =
              _lastOutputTime != null && now.difference(_lastOutputTime!) < _idleThreshold;

          final newStatus = isRecentOutput ? TerminalStatus.running : TerminalStatus.idle;
          final isShell = _isShellProcess(fgProcess);

          final effectiveStatus = !isShell ? TerminalStatus.running : newStatus;

          if (_currentProcess != fgProcess ||
              _status != effectiveStatus) {
            _currentProcess = fgProcess;
            _status = effectiveStatus;
            _notifyInfoChanged();
          }
        }
      }
    } catch (e) {
      // Silently handle errors in process detection
    }
  }

  bool _isShellProcess(String name) {
    final shells = ['zsh', 'bash', 'sh', 'fish', 'tcsh', 'ksh', '-zsh', '-bash', 'login'];
    final baseName = name.split('/').last;
    return shells.contains(baseName.toLowerCase());
  }

  void _notifyInfoChanged() {
    if (_isDisposed) return;

    final home = Platform.environment['HOME'] ?? '';
    var displayDir = _workingDirectory;
    if (home.isNotEmpty && displayDir.startsWith(home)) {
      displayDir = '~${displayDir.substring(home.length)}';
    }

    onInfoChanged?.call(TerminalInfo(
      id: id,
      workingDirectory: displayDir,
      currentProcess: _currentProcess,
      status: _status,
    ));
  }

  void _parseOscSequences(String data) {
    final oscPattern = RegExp(r'\x1b\]([02]);([^\x07\x1b]*?)(?:\x07|\x1b\\)');
    for (final match in oscPattern.allMatches(data)) {
      final title = match.group(2);
      if (title != null && title.isNotEmpty) {
        if (title.contains(':')) {
          final parts = title.split(':');
          if (parts.length >= 2) {
            final possiblePath = parts.last.trim();
            if (possiblePath.startsWith('/') || possiblePath.startsWith('~')) {
              _workingDirectory = possiblePath;
            }
          }
        }
      }
    }
  }

  void _startPty(String? initialDirectory) {
    final shell = ShellService.getDefaultShell();
    final env = ShellService.getEnvironment();
    final workingDirectory = initialDirectory ?? ShellService.getHomeDirectory();

    _pty = Pty.start(
      shell,
      arguments: ['-l'],
      environment: env,
      workingDirectory: workingDirectory,
    );

    _ptyOutputSubscription = _pty!.output.cast<List<int>>().transform(const Utf8Decoder()).listen(
      (data) {
        if (!_isDisposed) {
          _lastOutputTime = DateTime.now();
          _parseOscSequences(data);
          terminal.write(data);
        }
      },
      onError: (error) {
        if (!_isDisposed) {
          terminal.write('\r\n[PTY Error: $error]\r\n');
        }
      },
      onDone: () {
        if (!_isDisposed) {
          terminal.write('\r\n[Process exited]\r\n');
        }
      },
    );

    terminal.onOutput = (data) {
      _pty?.write(const Utf8Encoder().convert(data));
    };

    terminal.onResize = (width, height, pixelWidth, pixelHeight) {
      _pty?.resize(height, width);
    };

    Future.delayed(const Duration(milliseconds: 100), () {
      if (!_isDisposed) {
        _notifyInfoChanged();
      }
    });
  }

  void dispose() {
    _isDisposed = true;
    _statusTimer?.cancel();
    _ptyOutputSubscription?.cancel();
    _pty?.kill();
    terminalController.dispose();
  }
}

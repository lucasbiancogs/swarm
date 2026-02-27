enum TerminalStatus {
  idle,
  running,
  notification,
}

class TerminalInfo {
  final String id;
  final String workingDirectory;
  final String currentProcess;
  final TerminalStatus status;

  const TerminalInfo({
    required this.id,
    required this.workingDirectory,
    required this.currentProcess,
    required this.status,
  });

  String get displayName {
    final dir = _shortenPath(workingDirectory);
    if (currentProcess.isEmpty || _isShell(currentProcess)) {
      return dir;
    }
    return '$dir — $currentProcess';
  }

  String _shortenPath(String path) {
    if (path.isEmpty) return '~';

    // Replace home directory with ~
    final home = const String.fromEnvironment('HOME', defaultValue: '');
    if (home.isNotEmpty && path.startsWith(home)) {
      path = '~${path.substring(home.length)}';
    }

    // If path is too long, show only last 2-3 components
    final parts = path.split('/').where((p) => p.isNotEmpty).toList();
    if (parts.length > 3) {
      return '.../${parts.sublist(parts.length - 2).join('/')}';
    }

    return path.isEmpty ? '~' : path;
  }

  bool _isShell(String process) {
    final shells = ['zsh', 'bash', 'sh', 'fish', 'tcsh', 'ksh', '-zsh', '-bash'];
    return shells.contains(process.toLowerCase());
  }

  TerminalInfo copyWith({
    String? id,
    String? workingDirectory,
    String? currentProcess,
    TerminalStatus? status,
  }) {
    return TerminalInfo(
      id: id ?? this.id,
      workingDirectory: workingDirectory ?? this.workingDirectory,
      currentProcess: currentProcess ?? this.currentProcess,
      status: status ?? this.status,
    );
  }
}

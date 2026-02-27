import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'models/terminal_theme.dart' as app;
import 'models/terminal_session.dart';
import 'models/terminal_status.dart';
import 'services/preferences_service.dart';
import 'services/theme_service.dart';
import 'themes/builtin_themes.dart';
import 'widgets/sidebar.dart';
import 'widgets/split_layout.dart';
import 'widgets/theme_selector.dart';

class TerminalApp extends StatefulWidget {
  const TerminalApp({super.key});

  @override
  State<TerminalApp> createState() => _TerminalAppState();
}

class _TerminalAppState extends State<TerminalApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  app.TerminalTheme _currentTheme = BuiltinThemes.dark;
  late PaneNode _rootNode;
  String? _focusedPaneId;
  int _paneCounter = 0;
  bool _isLoading = true;
  bool _sidebarOpen = true;
  double _fontSize = 14.0;

  static const double _minFontSize = 8.0;
  static const double _maxFontSize = 32.0;

  app.TerminalTheme get _effectiveTheme =>
      _currentTheme.copyWith(fontSize: _fontSize);

  // Track terminal info
  final Map<String, TerminalInfo> _terminalInfos = {};
  // Session registry — owns all terminal lifecycle state
  final Map<String, TerminalSession> _sessions = {};

  @override
  void initState() {
    super.initState();
    final firstPaneId = _generatePaneId();
    _rootNode = PaneNode(id: firstPaneId);
    _focusedPaneId = firstPaneId;
    _createSession(firstPaneId);
    _loadPersistedTheme();
  }

  @override
  void dispose() {
    for (final session in _sessions.values) {
      session.dispose();
    }
    super.dispose();
  }

  Future<void> _loadPersistedTheme() async {
    final savedThemeName = await PreferencesService.getSelectedThemeName();

    if (savedThemeName != null) {
      final theme = await ThemeService.findThemeByName(savedThemeName);
      if (theme != null) {
        setState(() {
          _currentTheme = theme;
          _fontSize = theme.fontSize;
          _isLoading = false;
        });
        return;
      }
    }

    // Default to dark theme
    setState(() {
      _currentTheme = BuiltinThemes.dark;
      _fontSize = BuiltinThemes.dark.fontSize;
      _isLoading = false;
    });
  }

  Future<void> _setTheme(app.TerminalTheme theme) async {
    setState(() {
      _currentTheme = theme;
      _fontSize = theme.fontSize;
    });
    await PreferencesService.setSelectedThemeName(theme.name);
  }

  String _generatePaneId() {
    _paneCounter++;
    return 'pane_$_paneCounter';
  }

  void _createSession(String id, {String? initialDirectory}) {
    final session = TerminalSession(
      id: id,
      initialDirectory: initialDirectory,
      onInfoChanged: _onInfoChanged,
    );
    _sessions[id] = session;
    _terminalInfos[id] = TerminalInfo(
      id: id,
      workingDirectory: '~',
      currentProcess: '',
      status: TerminalStatus.idle,
    );
  }

  void _zoomIn() {
    setState(() {
      _fontSize = (_fontSize + 1).clamp(_minFontSize, _maxFontSize);
    });
  }

  void _zoomOut() {
    setState(() {
      _fontSize = (_fontSize - 1).clamp(_minFontSize, _maxFontSize);
    });
  }

  void _toggleSidebar() {
    setState(() {
      _sidebarOpen = !_sidebarOpen;
    });
  }

  void _splitPane(SplitDirection direction) {
    if (_focusedPaneId == null) return;

    setState(() {
      _rootNode = _splitNodeById(_rootNode, _focusedPaneId!, direction);
    });
  }

  PaneNode _splitNodeById(
    PaneNode node,
    String targetId,
    SplitDirection direction,
  ) {
    if (node.id == targetId && node.isLeaf) {
      // Split this node
      final newPaneId = _generatePaneId();
      _focusedPaneId = newPaneId;

      // Inherit working directory from the pane being split
      final sourceInfo = _terminalInfos[targetId];
      final inheritedDir = sourceInfo?.workingDirectory ?? '~';

      // Resolve the display path back to absolute for PTY initialization
      final home = Platform.environment['HOME'] ?? '';
      String absoluteDir;
      if (inheritedDir.startsWith('~')) {
        absoluteDir = inheritedDir.replaceFirst('~', home);
      } else {
        absoluteDir = inheritedDir;
      }
      _createSession(newPaneId, initialDirectory: absoluteDir);
      return PaneNode(
        id: node.id,
        splitDirection: direction,
        children: [
          PaneNode(id: targetId, flex: 1.0),
          PaneNode(id: newPaneId, flex: 1.0),
        ],
      );
    }

    if (!node.isLeaf) {
      return node.copyWith(
        children: node.children!
            .map((child) => _splitNodeById(child, targetId, direction))
            .toList(),
      );
    }

    return node;
  }

  Future<void> _closePane() async {
    if (_focusedPaneId == null) return;

    // Count total panes
    final paneCount = _countPanes(_rootNode);
    if (paneCount <= 1) {
      // Don't close the last pane
      return;
    }

    final closedPaneId = _focusedPaneId!;
    final info = _terminalInfos[closedPaneId];

    // Check if there's a running process (non-shell)
    if (info != null && info.status == TerminalStatus.running) {
      final processName = info.currentProcess;
      final dialogContext = _navigatorKey.currentContext;
      if (dialogContext == null) return;
      final confirmed = await showDialog<bool>(
        context: dialogContext,
        barrierColor: Colors.black54,
        builder: (context) => AlertDialog(
          backgroundColor: _effectiveTheme.surface,
          title: Text(
            'Terminate Process?',
            style: TextStyle(color: _effectiveTheme.foreground, fontSize: 16),
          ),
          content: Text(
            '"$processName" is still running. Do you want to terminate it and close this pane?',
            style: TextStyle(color: _effectiveTheme.mutedText, fontSize: 14),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text('Cancel', style: TextStyle(color: _effectiveTheme.mutedText)),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(foregroundColor: _effectiveTheme.error),
              child: const Text('Terminate'),
            ),
          ],
        ),
      );

      if (confirmed != true) return;
    }

    final closedSession = _sessions[closedPaneId];
    setState(() {
      final result = _removeNodeById(_rootNode, closedPaneId);
      if (result != null) {
        _rootNode = result.node;
        _focusedPaneId = result.newFocusId ?? _findFirstLeaf(_rootNode);
        _terminalInfos.remove(closedPaneId);
        _sessions.remove(closedPaneId);
      }
    });
    // Dispose after setState so the widget unmounts before the controller is disposed
    closedSession?.dispose();
  }

  int _countPanes(PaneNode node) {
    if (node.isLeaf) return 1;
    return node.children!.fold(0, (sum, child) => sum + _countPanes(child));
  }

  String? _findFirstLeaf(PaneNode node) {
    if (node.isLeaf) return node.id;
    for (final child in node.children!) {
      final result = _findFirstLeaf(child);
      if (result != null) return result;
    }
    return null;
  }

  ({PaneNode node, String? newFocusId})? _removeNodeById(
    PaneNode node,
    String targetId,
  ) {
    if (node.isLeaf) {
      if (node.id == targetId) {
        return null; // This node should be removed
      }
      return (node: node, newFocusId: null);
    }

    final newChildren = <PaneNode>[];
    String? newFocusId;

    for (final child in node.children!) {
      if (child.isLeaf && child.id == targetId) {
        continue; // Skip this child (remove it)
      }

      if (child.isLeaf) {
        newChildren.add(child);
        newFocusId ??= child.id;
      } else {
        final result = _removeNodeById(child, targetId);
        if (result != null) {
          newChildren.add(result.node);
          newFocusId ??= result.newFocusId;
        }
      }
    }

    if (newChildren.isEmpty) {
      return null;
    }

    if (newChildren.length == 1) {
      // Collapse single child
      return (node: newChildren.first, newFocusId: newFocusId);
    }

    return (node: node.copyWith(children: newChildren), newFocusId: newFocusId);
  }

  void _navigatePane(AxisDirection direction) {
    if (_focusedPaneId == null) return;

    final panes = _collectPanes(_rootNode);
    if (panes.length <= 1) return;

    final currentIndex = panes.indexWhere((p) => p == _focusedPaneId);
    if (currentIndex == -1) return;

    // Simple navigation: cycle through panes
    int nextIndex;
    switch (direction) {
      case AxisDirection.left:
      case AxisDirection.up:
        nextIndex = (currentIndex - 1 + panes.length) % panes.length;
        break;
      case AxisDirection.right:
      case AxisDirection.down:
        nextIndex = (currentIndex + 1) % panes.length;
        break;
    }

    setState(() {
      _focusedPaneId = panes[nextIndex];
    });
  }

  List<String> _collectPanes(PaneNode node) {
    if (node.isLeaf) return [node.id];
    return node.children!.expand(_collectPanes).toList();
  }

  List<TerminalInfo> _getTerminalInfoList() {
    final paneIds = _collectPanes(_rootNode);
    return paneIds.map((id) {
      return _terminalInfos[id] ??
          TerminalInfo(
            id: id,
            workingDirectory: '~',
            currentProcess: '',
            status: TerminalStatus.idle,
          );
    }).toList();
  }

  void _onInfoChanged(TerminalInfo info) {
    setState(() {
      _terminalInfos[info.id] = info;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Container(
          color: BuiltinThemes.dark.background,
        ),
      );
    }

    return MaterialApp(
      title: 'Terminal',
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: _effectiveTheme.background,
      ),
      home: Shortcuts(
        shortcuts: {
          // Toggle sidebar: Cmd+B
          LogicalKeySet(LogicalKeyboardKey.meta, LogicalKeyboardKey.keyB):
              const _ToggleSidebarIntent(),
          // Split horizontal: Cmd+E
          LogicalKeySet(LogicalKeyboardKey.meta, LogicalKeyboardKey.keyE):
              const _SplitHorizontalIntent(),
          // Split vertical: Cmd+D
          LogicalKeySet(LogicalKeyboardKey.meta, LogicalKeyboardKey.keyD):
              const _SplitVerticalIntent(),
          // Close pane: Cmd+W
          LogicalKeySet(LogicalKeyboardKey.meta, LogicalKeyboardKey.keyW):
              const _ClosePaneIntent(),
          // Navigate left: Cmd+Option+Left
          LogicalKeySet(
            LogicalKeyboardKey.meta,
            LogicalKeyboardKey.alt,
            LogicalKeyboardKey.arrowLeft,
          ): const _NavigateLeftIntent(),
          // Navigate right: Cmd+Option+Right
          LogicalKeySet(
            LogicalKeyboardKey.meta,
            LogicalKeyboardKey.alt,
            LogicalKeyboardKey.arrowRight,
          ): const _NavigateRightIntent(),
          // Navigate up: Cmd+Option+Up
          LogicalKeySet(
            LogicalKeyboardKey.meta,
            LogicalKeyboardKey.alt,
            LogicalKeyboardKey.arrowUp,
          ): const _NavigateUpIntent(),
          // Navigate down: Cmd+Option+Down
          LogicalKeySet(
            LogicalKeyboardKey.meta,
            LogicalKeyboardKey.alt,
            LogicalKeyboardKey.arrowDown,
          ): const _NavigateDownIntent(),
          // Zoom in: Cmd+=
          LogicalKeySet(LogicalKeyboardKey.meta, LogicalKeyboardKey.equal):
              const _ZoomInIntent(),
          // Zoom out: Cmd+-
          LogicalKeySet(LogicalKeyboardKey.meta, LogicalKeyboardKey.minus):
              const _ZoomOutIntent(),
        },
        child: Actions(
          actions: {
            _ToggleSidebarIntent: CallbackAction<_ToggleSidebarIntent>(
              onInvoke: (_) {
                _toggleSidebar();
                return null;
              },
            ),
            _SplitHorizontalIntent: CallbackAction<_SplitHorizontalIntent>(
              onInvoke: (_) {
                _splitPane(SplitDirection.horizontal);
                return null;
              },
            ),
            _SplitVerticalIntent: CallbackAction<_SplitVerticalIntent>(
              onInvoke: (_) {
                _splitPane(SplitDirection.vertical);
                return null;
              },
            ),
            _ClosePaneIntent: CallbackAction<_ClosePaneIntent>(
              onInvoke: (_) {
                _closePane();
                return null;
              },
            ),
            _NavigateLeftIntent: CallbackAction<_NavigateLeftIntent>(
              onInvoke: (_) {
                _navigatePane(AxisDirection.left);
                return null;
              },
            ),
            _NavigateRightIntent: CallbackAction<_NavigateRightIntent>(
              onInvoke: (_) {
                _navigatePane(AxisDirection.right);
                return null;
              },
            ),
            _NavigateUpIntent: CallbackAction<_NavigateUpIntent>(
              onInvoke: (_) {
                _navigatePane(AxisDirection.up);
                return null;
              },
            ),
            _NavigateDownIntent: CallbackAction<_NavigateDownIntent>(
              onInvoke: (_) {
                _navigatePane(AxisDirection.down);
                return null;
              },
            ),
            _ZoomInIntent: CallbackAction<_ZoomInIntent>(
              onInvoke: (_) {
                _zoomIn();
                return null;
              },
            ),
            _ZoomOutIntent: CallbackAction<_ZoomOutIntent>(
              onInvoke: (_) {
                _zoomOut();
                return null;
              },
            ),
          },
          child: Focus(
            autofocus: true,
            child: Scaffold(
              backgroundColor: _effectiveTheme.background,
              body: Column(
                children: [
                  _buildToolbar(),
                  Expanded(
                    child: Row(
                      children: [
                        if (_sidebarOpen)
                          Sidebar(
                            theme: _effectiveTheme,
                            terminals: _getTerminalInfoList(),
                            focusedTerminalId: _focusedPaneId,
                            onTerminalSelected: (id) {
                              setState(() {
                                _focusedPaneId = id;
                              });
                            },
                          ),
                        if (_sidebarOpen)
                          Container(
                            width: 1,
                            color: _effectiveTheme.border,
                          ),
                        Expanded(
                          child: SplitLayout(
                            theme: _effectiveTheme,
                            rootNode: _rootNode,
                            sessions: _sessions,
                            focusedPaneId: _focusedPaneId,
                            onPaneFocused: (id) {
                              setState(() {
                                _focusedPaneId = id;
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildToolbar() {
    return Container(
      height: 36,
      color: _effectiveTheme.surface,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          IconButton(
            icon: Icon(
              _sidebarOpen ? Icons.menu_open : Icons.menu,
              size: 18,
              color: _effectiveTheme.foreground,
            ),
            tooltip: 'Toggle Sidebar (Cmd+B)',
            onPressed: _toggleSidebar,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          ),
          const Spacer(),
          IconButton(
            icon: Icon(
              Icons.vertical_split,
              size: 18,
              color: _effectiveTheme.foreground,
            ),
            tooltip: 'Split Horizontal (Cmd+E)',
            onPressed: () => _splitPane(SplitDirection.horizontal),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          ),
          IconButton(
            icon: Icon(
              Icons.horizontal_split,
              size: 18,
              color: _effectiveTheme.foreground,
            ),
            tooltip: 'Split Vertical (Cmd+D)',
            onPressed: () => _splitPane(SplitDirection.vertical),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          ),
          IconButton(
            icon: Icon(Icons.close, size: 18, color: _effectiveTheme.foreground),
            tooltip: 'Close Pane (Cmd+W)',
            onPressed: _closePane,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          ),
          ThemeSelector(
            currentTheme: _effectiveTheme,
            onThemeChanged: _setTheme,
          ),
        ],
      ),
    );
  }
}

// Intent classes for keyboard shortcuts
class _ToggleSidebarIntent extends Intent {
  const _ToggleSidebarIntent();
}

class _SplitHorizontalIntent extends Intent {
  const _SplitHorizontalIntent();
}

class _SplitVerticalIntent extends Intent {
  const _SplitVerticalIntent();
}

class _ClosePaneIntent extends Intent {
  const _ClosePaneIntent();
}

class _NavigateLeftIntent extends Intent {
  const _NavigateLeftIntent();
}

class _NavigateRightIntent extends Intent {
  const _NavigateRightIntent();
}

class _NavigateUpIntent extends Intent {
  const _NavigateUpIntent();
}

class _NavigateDownIntent extends Intent {
  const _NavigateDownIntent();
}

class _ZoomInIntent extends Intent {
  const _ZoomInIntent();
}

class _ZoomOutIntent extends Intent {
  const _ZoomOutIntent();
}

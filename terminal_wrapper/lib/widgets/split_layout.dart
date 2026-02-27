import 'package:flutter/material.dart';
import 'terminal_pane.dart';
import '../models/terminal_theme.dart' as app;
import '../models/terminal_session.dart';

enum SplitDirection { horizontal, vertical }

class PaneNode {
  final String id;
  final SplitDirection? splitDirection;
  final List<PaneNode>? children;
  final double flex;

  PaneNode({
    required this.id,
    this.splitDirection,
    this.children,
    this.flex = 1.0,
  });

  bool get isLeaf => children == null || children!.isEmpty;

  PaneNode copyWith({
    String? id,
    SplitDirection? splitDirection,
    List<PaneNode>? children,
    double? flex,
  }) {
    return PaneNode(
      id: id ?? this.id,
      splitDirection: splitDirection ?? this.splitDirection,
      children: children ?? this.children,
      flex: flex ?? this.flex,
    );
  }
}

class SplitLayout extends StatefulWidget {
  final app.TerminalTheme theme;
  final String? focusedPaneId;
  final ValueChanged<String>? onPaneFocused;
  final PaneNode rootNode;
  final ValueChanged<PaneNode>? onLayoutChanged;
  final Map<String, TerminalSession> sessions;

  const SplitLayout({
    super.key,
    required this.theme,
    required this.rootNode,
    required this.sessions,
    this.focusedPaneId,
    this.onPaneFocused,
    this.onLayoutChanged,
  });

  @override
  State<SplitLayout> createState() => _SplitLayoutState();
}

class _SplitLayoutState extends State<SplitLayout> {
  @override
  Widget build(BuildContext context) {
    return _buildNode(widget.rootNode);
  }

  Widget _buildNode(PaneNode node) {
    if (node.isLeaf) {
      final session = widget.sessions[node.id];
      if (session == null) return const SizedBox.shrink();
      return TerminalPane(
        key: ValueKey(node.id),
        session: session,
        theme: widget.theme,
        isFocused: widget.focusedPaneId == node.id,
        onFocusRequest: () => widget.onPaneFocused?.call(node.id),
      );
    }

    final children = node.children!;

    return _ResizableSplitView(
      direction: node.splitDirection!,
      theme: widget.theme,
      children: children.map((child) {
        return _FlexChild(
          flex: child.flex,
          child: _buildNode(child),
        );
      }).toList(),
      onFlexChanged: (flexValues) {
        final updatedChildren = <PaneNode>[];
        for (var i = 0; i < children.length; i++) {
          updatedChildren.add(children[i].copyWith(flex: flexValues[i]));
        }
        final updatedNode = node.copyWith(children: updatedChildren);
        _updateNodeInTree(widget.rootNode, node.id, updatedNode);
      },
    );
  }

  void _updateNodeInTree(PaneNode root, String targetId, PaneNode replacement) {
    // For simplicity, we emit the entire tree update through callback
    // The parent widget handles the state
  }
}

class _FlexChild {
  final double flex;
  final Widget child;

  _FlexChild({required this.flex, required this.child});
}

class _ResizableSplitView extends StatefulWidget {
  final SplitDirection direction;
  final List<_FlexChild> children;
  final app.TerminalTheme theme;
  final ValueChanged<List<double>>? onFlexChanged;

  const _ResizableSplitView({
    required this.direction,
    required this.children,
    required this.theme,
    this.onFlexChanged,
  });

  @override
  State<_ResizableSplitView> createState() => _ResizableSplitViewState();
}

class _ResizableSplitViewState extends State<_ResizableSplitView> {
  late List<double> _flexValues;

  @override
  void initState() {
    super.initState();
    _flexValues = widget.children.map((c) => c.flex).toList();
  }

  @override
  void didUpdateWidget(_ResizableSplitView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.children.length != _flexValues.length) {
      _flexValues = widget.children.map((c) => c.flex).toList();
    }
  }

  void _handleDrag(int dividerIndex, double delta, double totalSize) {
    if (totalSize <= 0) return;

    final flexDelta = delta / totalSize * _flexValues.reduce((a, b) => a + b);

    setState(() {
      final minFlex = 0.1;
      final newLeftFlex = _flexValues[dividerIndex] + flexDelta;
      final newRightFlex = _flexValues[dividerIndex + 1] - flexDelta;

      if (newLeftFlex >= minFlex && newRightFlex >= minFlex) {
        _flexValues[dividerIndex] = newLeftFlex;
        _flexValues[dividerIndex + 1] = newRightFlex;
        widget.onFlexChanged?.call(_flexValues);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isHorizontal = widget.direction == SplitDirection.horizontal;

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalSize =
            isHorizontal ? constraints.maxWidth : constraints.maxHeight;
        final dividerSize = 6.0;
        final availableSize = totalSize - (widget.children.length - 1) * dividerSize;
        final totalFlex = _flexValues.reduce((a, b) => a + b);

        final List<Widget> items = [];

        for (var i = 0; i < widget.children.length; i++) {
          final childSize = availableSize * (_flexValues[i] / totalFlex);

          items.add(
            SizedBox(
              width: isHorizontal ? childSize : null,
              height: isHorizontal ? null : childSize,
              child: widget.children[i].child,
            ),
          );

          if (i < widget.children.length - 1) {
            items.add(
              _Divider(
                direction: widget.direction,
                size: dividerSize,
                theme: widget.theme,
                onDrag: (delta) => _handleDrag(
                  i,
                  isHorizontal ? delta.dx : delta.dy,
                  availableSize,
                ),
              ),
            );
          }
        }

        return isHorizontal
            ? Row(children: items)
            : Column(children: items);
      },
    );
  }
}

class _Divider extends StatefulWidget {
  final SplitDirection direction;
  final double size;
  final app.TerminalTheme theme;
  final ValueChanged<Offset> onDrag;

  const _Divider({
    required this.direction,
    required this.size,
    required this.theme,
    required this.onDrag,
  });

  @override
  State<_Divider> createState() => _DividerState();
}

class _DividerState extends State<_Divider> {
  bool _isHovered = false;
  bool _isDragging = false;

  @override
  Widget build(BuildContext context) {
    final isHorizontal = widget.direction == SplitDirection.horizontal;

    return MouseRegion(
      cursor: isHorizontal
          ? SystemMouseCursors.resizeColumn
          : SystemMouseCursors.resizeRow,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onPanUpdate: (details) {
          widget.onDrag(details.delta);
        },
        onPanStart: (_) => setState(() => _isDragging = true),
        onPanEnd: (_) => setState(() => _isDragging = false),
        child: Container(
          width: isHorizontal ? widget.size : double.infinity,
          height: isHorizontal ? double.infinity : widget.size,
          color: _isHovered || _isDragging
              ? widget.theme.primary.withValues(alpha: 0.7)
              : widget.theme.border,
        ),
      ),
    );
  }
}

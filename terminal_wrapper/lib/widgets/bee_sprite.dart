import 'package:flutter/material.dart';
import '../models/terminal_status.dart';

class BeeSprite extends StatefulWidget {
  final TerminalStatus status;
  final double size;

  const BeeSprite({super.key, required this.status, this.size = 24});

  @override
  State<BeeSprite> createState() => _BeeSpriteState();
}

class _BeeSpriteState extends State<BeeSprite>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  int _currentFrame = 0;

  // Sprite sheet layout: 256x256, 4x4 grid, each frame 64x64
  // Row 0: Down, Row 1: Right, Row 2: Left, Row 3: Up
  static const int _columns = 4;
  static const double _frameSize = 64;
  static const int _rightRow = 2;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    )..addStatusListener(_onFrameTick);
    _controller.forward();
  }

  @override
  void didUpdateWidget(BeeSprite oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.status != widget.status) {
      _currentFrame = 0;
    }
  }

  void _onFrameTick(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      setState(() {
        if (widget.status != TerminalStatus.idle) {
          // Idle / Notification: loop 4 frames on right row
          _currentFrame = (_currentFrame + 1) % _columns;
        }
      });
      _controller.forward(from: 0);
    }
  }

  String get _assetPath {
    switch (widget.status) {
      case TerminalStatus.idle:
      case TerminalStatus.running:
        return 'assets/sprites/Bee_Idle.png';
      case TerminalStatus.notification:
        return 'assets/sprites/Bee_Attack.png';
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final col = _currentFrame;
    final row = _rightRow;

    // Trim transparent padding around the bee within each 64x64 frame
    const cropPx = 18.0;
    const visibleSize = _frameSize - cropPx * 2;

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: visibleSize,
          height: visibleSize,
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned(
                left: -(col * _frameSize + cropPx),
                top: -(row * _frameSize + cropPx),
                child: Image.asset(
                  _assetPath,
                  width: _frameSize * _columns,
                  height: _frameSize * _columns,
                  filterQuality: FilterQuality.none,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

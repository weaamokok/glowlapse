import 'package:flutter/material.dart';

/// Shrinks its child a little while a finger is on it, so a tap is felt
/// before the next screen opens. For custom tappables; buttons that come
/// with their own ink keep it.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    required this.onTap,
    this.onLongPress,
    this.scale = .96,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scale;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _press(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null || widget.onLongPress != null;
    // With reduced motion the press is still shown, by a dim, not a move.
    final still = MediaQuery.disableAnimationsOf(context);
    final pressed = _down && enabled;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      onTapDown: enabled ? (_) => _press(true) : null,
      onTapUp: enabled ? (_) => _press(false) : null,
      onTapCancel: enabled ? () => _press(false) : null,
      child: still
          ? AnimatedOpacity(
              opacity: pressed ? .7 : 1,
              duration: const Duration(milliseconds: 80),
              child: widget.child,
            )
          : AnimatedScale(
              scale: pressed ? widget.scale : 1,
              duration: Duration(milliseconds: pressed ? 80 : 160),
              curve: Curves.easeOutCubic,
              child: widget.child,
            ),
    );
  }
}

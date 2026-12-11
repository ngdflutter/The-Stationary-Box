import 'package:flutter/material.dart';

/// Small spinner sized to sit inside a button (or in place of an icon button)
/// while the action it triggered is waiting for the API.
///
/// Use it together with a busy flag that also disables the button, so a
/// second tap cannot send the same request twice.
class ButtonLoader extends StatelessWidget {
  const ButtonLoader({
    Key? key,
    this.color = Colors.white,
    this.size = 20,
    this.strokeWidth = 2.4,
  }) : super(key: key);

  final Color color;
  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CircularProgressIndicator(
        strokeWidth: strokeWidth,
        valueColor: AlwaysStoppedAnimation<Color>(color),
      ),
    );
  }
}

/// Shows [child] normally and swaps it for a [ButtonLoader] while [loading],
/// keeping the button's size so the layout does not jump.
class LoadingSwap extends StatelessWidget {
  const LoadingSwap({
    Key? key,
    required this.loading,
    required this.child,
    this.color = Colors.white,
    this.size = 20,
  }) : super(key: key);

  final bool loading;
  final Widget child;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Opacity(opacity: loading ? 0 : 1, child: child),
        if (loading) ButtonLoader(color: color, size: size),
      ],
    );
  }
}

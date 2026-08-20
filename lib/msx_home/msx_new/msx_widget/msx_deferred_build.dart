import 'package:flutter/material.dart';

/// Defers building [child] to the next frame to reduce first-frame jank.
/// Optionally shows a [placeholder] until the real widget is mounted.
class MSXDeferredBuild extends StatefulWidget {
  const MSXDeferredBuild({super.key, required this.child, this.placeholder, this.delay = Duration.zero});

  final Widget child;
  final Widget? placeholder;
  final Duration delay;

  @override
  State<MSXDeferredBuild> createState() => MSX_DeferredBuildState();
}

class MSX_DeferredBuildState extends State<MSXDeferredBuild> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _ready = true);
      });
    } else {
      Future.delayed(widget.delay, () {
        if (mounted) setState(() => _ready = true);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _ready ? widget.child : (widget.placeholder ?? const SizedBox.shrink());
  }
}

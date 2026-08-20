import 'package:msx/msx_common/msx_common_export.dart';

///防抖的widget
class MSXDebounceWidget extends StatefulWidget {
  final Widget child;
  final VoidCallback onPressed;
  final Duration debounceDuration;

  const MSXDebounceWidget({
    required this.child,
    required this.onPressed,
    this.debounceDuration = const Duration(milliseconds: 800),
    Key? key,
  }) : super(key: key);

  @override
  MSX_DebounceWidgetState createState() => MSX_DebounceWidgetState();
}

class MSX_DebounceWidgetState extends State<MSXDebounceWidget> {
  DateTime? _lastClickTime;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      child: widget.child,
      onTap: () {
        final now = DateTime.now();
        if (_lastClickTime != null &&
            now.difference(_lastClickTime!) < widget.debounceDuration) {
          return null;
        }else{
          _lastClickTime = now;
          widget.onPressed();
        }

      },
    );
  }
}

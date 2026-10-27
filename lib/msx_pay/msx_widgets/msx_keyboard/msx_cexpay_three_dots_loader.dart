import 'package:msx/msx_common/msx_common_export.dart';

/// 三点并排加载动画
class MSXPayThreeDotsLoader extends StatefulWidget {
  final double dotSize;
  final double spacing;
  final Duration duration;

  const MSXPayThreeDotsLoader({
    Key? key,
    this.dotSize = 6.0,
    this.spacing = 8.0,
    this.duration = const Duration(milliseconds: 1*1000),
  }) : super(key: key);

  @override
  MSX_JuPayThreeDotsLoaderState createState() => MSX_JuPayThreeDotsLoaderState();
}

class MSX_JuPayThreeDotsLoaderState extends State<MSXPayThreeDotsLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<Animation<double>> _scales;
  late final List<Animation<double>> _opacities;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..repeat();

    // 三个点的时间错开（stagger）
    final intervals = [
      const Interval(0.0, 0.6, curve: Curves.easeInOut),
      const Interval(0.15, 0.75, curve: Curves.easeInOut),
      const Interval(0.30, 0.90, curve: Curves.easeInOut),
    ];

    _scales = intervals
        .map((it) => Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: it),
    ))
        .toList();

    _opacities = intervals
        .map((it) => Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: it),
    ))
        .toList();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _buildDot(int index) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) {
        final scale = _scales[index].value;
        final opacity = _opacities[index].value;
        return Opacity(
          opacity: opacity,
          child: Transform.scale(
            scale: scale,
            child: Container(
              width: widget.dotSize,
              height: widget.dotSize,
              decoration: BoxDecoration(
                color: context.cvColors().textSecond,
                shape: BoxShape.circle,
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildDot(0),
        SizedBox(width: widget.spacing),
        _buildDot(1),
        SizedBox(width: widget.spacing),
        _buildDot(2),
      ],
    );
  }
}

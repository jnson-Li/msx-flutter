import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
///带widget 向上出现的动画的 dialog
class MSXCommonAnimateDialogWidget extends StatefulWidget {
  const MSXCommonAnimateDialogWidget({super.key,required this.widgets,this.boundRatio = 0.06,this.animatTime = 1000});
  final List<Widget> widgets;
  final double boundRatio ; // 根据控件的多少字行调整，回弹洗漱
  final int animatTime;

  @override
  State<MSXCommonAnimateDialogWidget> createState() => MSX_CommonAnimateDialogWidgetState();
}

class MSX_CommonAnimateDialogWidgetState extends State<MSXCommonAnimateDialogWidget>
    with SingleTickerProviderStateMixin{

  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: Duration(milliseconds: widget.animatTime),
      vsync: this,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: SizedBox(
              height: 12.0,
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
              ),
            ),
          ),
          const SizedBox(height: 16),
          ..._buildBounceChildren(),
        ],
      ),
    );
  }

  List<Widget> _buildBounceChildren() {
    return widget.widgets.asMap().entries.map((entry) {
      final index = entry.key;
      final widget = entry.value;
      return _buildBounceItem(
        child: widget,
        index: index,
      );
    }).toList();
  }

  Widget _buildBounceItem({
    required Widget child,
    required int index,
  }) {
    final animation = CurvedAnimation(
      parent: _controller,
      curve: Interval(
        (index * widget.boundRatio).clamp(0.0, 0.7),
        1.0,
        curve: Curves.easeOutBack,
      ),
    );

    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, (1 - animation.value) * 50),
          child: Opacity(
            opacity: animation.value.clamp(0.0, 1.0),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}



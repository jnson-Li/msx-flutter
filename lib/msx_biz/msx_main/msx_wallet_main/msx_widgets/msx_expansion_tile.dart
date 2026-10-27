
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';

class MSXExpansionTile extends StatefulWidget {

  const MSXExpansionTile({
    super.key,
    required this.title,
    required this.children,
    this.initiallyExpanded = false,
    this.trailing,
  });

  // 暂开的列表
  final List<Widget> children;
  // 设置默认是否展开
  final bool initiallyExpanded;
  // title视图
  final Widget title;
  // 用于替换尾部箭头的组件
  final Widget? trailing;

  @override
  State<MSXExpansionTile> createState() => MSXExpansionTileState();
}

class MSXExpansionTileState extends State<MSXExpansionTile> with TickerProviderStateMixin {
  //
  late AnimationController _animationController;

  // 动画组
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 200)
    );
    _animation = Tween(begin: 0.0, end: 0.5).animate(_animationController);
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(
        dividerColor: context.cvColors().bgFirst
      ),
      child: ExpansionTile(
        initiallyExpanded: widget.initiallyExpanded,
        shape: const Border(),
        tilePadding:const EdgeInsets.only(left: MSXUIConstants.commonPageMarginPro,right:MSXUIConstants.commonPageMarginPro,top: MSXUIConstants.px_8,bottom: MSXUIConstants.px_8),
        collapsedShape:const Border(),
        trailing: widget.trailing ?? RotationTransition(
          turns: _animation,
          child: SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxFinanceArrowDown,noDark: true),
            colorFilter: ColorFilter.mode(
                context.cvColors().textThird,
                BlendMode.srcIn),
          ),
        ),
        onExpansionChanged: (expand) {
          setState(() {
            if (expand) {
              _animationController.forward();
            } else {
              _animationController.reverse();
            }
          });
        },
        title: widget.title,
        children: widget.children,
      ),
    );
  }
}

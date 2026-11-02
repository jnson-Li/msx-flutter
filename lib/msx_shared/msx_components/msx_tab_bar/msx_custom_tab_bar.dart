import 'package:container_tab_indicator/container_tab_indicator.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_shared/msx_components/msx_tab_bar/msx_tabSize_indicator.dart';

import 'package:msx/msx_common/logger.dart';

/// TabBar 指示器样式枚举
enum MSXCustomTabBarIndicatorStyle {
  /// 背景框样式指示器
  indicatorBgContainer,
  /// 底部线条样式指示器
  indicatorBottomLine,
  /// 不显示指示器
  indicatorNone,
}

/// 自定义 TabBar 组件
/// 支持多种指示器样式、自定义样式和布局配置
class MSXCustomTabBar extends StatefulWidget {
  const MSXCustomTabBar({
    super.key,
    this.tabController,
    this.titleList,
    this.indicatorStyle,
    this.tabValueChanged,
    this.height,
    this.showDividerLine,
    /// TabBar 外部边距（整个组件与外部元素的间距）
    this.margin,
    /// 此属性会应用到 TabBar 的 labelPadding, 控制每个 Tab 标签之间的间距设置了
    this.tabPadding,
    /// Tab内容的内边距 此属性和自动生成 Tab 的文本内边距,首选用这个
    this.itemTitlePadding,
    this.indicatorSize,
    this.indicatorColor,
    this.defaultSelectedIndex = 0,
    this.labelStyle,
    this.unselectedLabelStyle,
    this.labelColor,
    this.unselectedLabelColor,
    this.tabs,
    this.isScrollable = true,
    this.tabAlignment = TabAlignment.start,
    this.indicatorBorderRadius,
    this.bgContainerDecoration,
  });

  /// TabController 控制器，用于控制 Tab 的切换
  /// 如果不提供，组件内部会自动创建一个
  final TabController? tabController;

  /// 标题文案列表，用于自动生成 Tab
  /// 如果提供了 tabs，则此属性会被忽略
  final List<String>? titleList;

  /// 自定义 Tab Widget 列表
  /// 如果提供了此属性，titleList 会被忽略
  final List<Widget>? tabs;

  /// 指示器样式，支持背景框、底部线条、无指示器三种样式
  final MSXCustomTabBarIndicatorStyle? indicatorStyle;

  /// Tab 选中索引变化时的回调函数
  final ValueChanged<int>? tabValueChanged;

  /// TabBar 的高度
  final double? height;

  /// 是否显示底部分割线
  final bool? showDividerLine;

  /// TabBar 外部边距（整个组件与外部元素的间距）
  final EdgeInsetsGeometry? margin;

  /// Tab 内容的内边距（控制每个 Tab 标签之间的间距）
  /// 此属性会应用到 TabBar 的 labelPadding
  final EdgeInsets? tabPadding;

  /// 和自动生成 Tab 的文本内边距
  final EdgeInsets? itemTitlePadding;


  /// 默认选中的 Tab 索引，默认为 0
  final int defaultSelectedIndex;

  /// 选中 Tab 的文本样式
  final TextStyle? labelStyle;

  /// 未选中 Tab 的文本样式
  final TextStyle? unselectedLabelStyle;

  /// 选中 Tab 的文本颜色
  final Color? labelColor;

  /// 未选中 Tab 的文本颜色
  final Color? unselectedLabelColor;

  /// TabBar 容器的背景装饰
  final Decoration? bgContainerDecoration;

  /// 指示器背景框的圆角半径
  final double? indicatorBorderRadius;

  /// 指示器的尺寸：背景框样式取高度；底部线条样式取宽为线长、高为线粗
  final Size? indicatorSize;

  /// 指示器的颜色
  final Color? indicatorColor;

  /// Tab 是否可滚动，默认为 true
  final bool isScrollable;

  /// Tab 的对齐方式，默认为 TabAlignment.start
  final TabAlignment? tabAlignment;

  @override
  State<MSXCustomTabBar> createState() => MSXCustomTabBarState();
}

class MSXCustomTabBarState extends State<MSXCustomTabBar>
    with SingleTickerProviderStateMixin {
  late EdgeInsets _tabPadding;
  late EdgeInsets _itemTitlePadding;

  late TabController _tabController;
  late TextStyle _labelStyle;
  late TextStyle _unselectedLabelStyle;
  late double _height;
  late List<Widget> _tabs;
  late MSXCustomTabBarIndicatorStyle _tabBarStyle;

  @override
  void initState() {
    super.initState();
    _tabController = widget.tabController ??
        TabController(
          length: (widget.titleList ?? []).length,
          vsync: this,
          initialIndex: widget.defaultSelectedIndex,
        );
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        logger.i("_tabController ${_tabController.index}");
        widget.tabValueChanged?.call(_tabController.index);
      }
    });
  }

  /// 外部改变 defaultSelectedIndex（如选择地址后切换账号类型）时同步选中 Tab；
  /// 切换完成后同样会回调 tabValueChanged，调用方需忽略与当前选中一致的回调
  @override
  void didUpdateWidget(covariant MSXCustomTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final index = widget.defaultSelectedIndex;
    if (widget.tabController == null &&
        index != oldWidget.defaultSelectedIndex &&
        index != _tabController.index &&
        index >= 0 &&
        index < _tabController.length) {
      setTabBarPosition(index);
    }
  }

  @override
  Widget build(BuildContext context) {
    _configData();
    return Container(
      height: _height,
      margin: widget.margin,
      decoration: widget.bgContainerDecoration,
      child: TabBar(
        tabs: _tabs,
        isScrollable: widget.isScrollable ?? true,
        indicatorWeight: 0.1,
        dividerHeight: widget.showDividerLine == true ? 0.5 : 0,
        dividerColor: null,
        overlayColor: MaterialStateProperty.all(Colors.transparent), // 取消点击效果
        labelStyle: _labelStyle,
        labelPadding: _tabPadding,
        unselectedLabelStyle: _unselectedLabelStyle,
        indicator: _getIndicator(),
        controller: _tabController,
        tabAlignment: widget.tabAlignment,
        labelColor: _labelColor,
        unselectedLabelColor: _unselectedLabelColor,
      ),
    );
  }

  /// 根据指示器样式获取对应的装饰器
  Decoration? _getIndicator() {
    switch (_tabBarStyle) {
      case MSXCustomTabBarIndicatorStyle.indicatorBgContainer:
        return ContainerTabIndicator(
          radius: BorderRadius.circular(widget.indicatorBorderRadius ?? 6.0),
          height: widget.indicatorSize?.height ?? 32,
          color: widget.indicatorColor ?? context.cvColors().bgSecond,
        );
      case MSXCustomTabBarIndicatorStyle.indicatorBottomLine:
        // 底部线条：indicatorSize 的宽/高分别对应线长/线粗，未传时保持 24×4
        return MSXTabSizeIndicator(
          wantWidth: widget.indicatorSize?.width ?? 24,
          borderSide: BorderSide(
            width: widget.indicatorSize?.height ?? 4,
            color: widget.indicatorColor ?? context.cvColors().main,
          ),
        );
      case MSXCustomTabBarIndicatorStyle.indicatorNone:
        return const MSXTabSizeIndicator(
          wantWidth: 0,
          borderSide: BorderSide(
            width: 0,
            color: Colors.transparent,
          ),
        );
    }
  }

  /// 获取选中 Tab 的文本颜色
  Color get _labelColor =>
      widget.labelColor ??
      (widget.labelStyle?.color ?? context.cvColors().textFirst);

  /// 获取未选中 Tab 的文本颜色
  Color get _unselectedLabelColor =>
      widget.unselectedLabelColor ??
      (widget.unselectedLabelStyle?.color ?? context.cvColors().textThird);

  @override
  void dispose() {
    super.dispose();
    if (widget.tabController == null) {
      _tabController.removeListener(() {});
      _tabController.dispose();
    }
  }

  /// 配置组件数据，初始化各种样式和布局参数
  void _configData() {
    // 设置指示器样式
    _tabBarStyle =
        widget.indicatorStyle ?? MSXCustomTabBarIndicatorStyle.indicatorBgContainer;
    logger.i("_tabBarStyle =$_tabBarStyle");
    // 初始化默认值
    _tabPadding = EdgeInsets.zero; //

    _itemTitlePadding = const EdgeInsets.symmetric(horizontal: 12,vertical: 8);
    _height = 44;

    // 设置默认文本样式
    final defaultSelectedTextStyle =
        context.font14().copyWith(color: context.cvColors().textFirst);
    final defaultUnSelectedTextStyle =
        context.font14().copyWith(color: context.cvColors().textThird);
    _labelStyle = widget.labelStyle ?? defaultSelectedTextStyle;
    _unselectedLabelStyle =
        widget.unselectedLabelStyle ?? defaultUnSelectedTextStyle;

    // 根据指示器样式调整默认高度
    if (_tabBarStyle == MSXCustomTabBarIndicatorStyle.indicatorBgContainer) {
      _height = 32;
    }

    // 应用外部配置（外部配置优先级更高）
    if (widget.height != null) {
      _height = widget.height!;
    }
    if (widget.tabPadding != null) {
      _tabPadding = widget.tabPadding!;
    }

    if (widget.itemTitlePadding != null) {
      _itemTitlePadding = widget.itemTitlePadding!;
    }

    // 生成 Tab 列表
    if (widget.tabs != null) {
      _tabs = widget.tabs!;
    } else {
      _tabs = (widget.titleList ?? [])
          .map(
            (element) => Tab(
              child: Container(
                padding: _itemTitlePadding,
                child: Text(element),
              ),
            ),
          )
          .toList();
    }
  }

  /// 设置 TabBar 的位置（切换到指定索引的 Tab）
  /// [position] 目标 Tab 的索引位置
  void setTabBarPosition(int position) {
    _tabController.animateTo(
      position,
      duration: const Duration(milliseconds: 300),
    );
  }
}

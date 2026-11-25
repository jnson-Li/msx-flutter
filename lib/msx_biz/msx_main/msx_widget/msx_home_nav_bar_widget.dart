import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_biz/msx_main/msx_widget/msx_home_tab_widget.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_constant.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

/// 主页底部 Tab 固定索引：交易、钱包（XCard 入口）、资产
const int kMSXMainTradeTabIndex = 2;
const int kMSXMainXcardTabIndex = 3;
const int kMSXMainAssetsTabIndex = 4;

/// 底部第 4 个 Tab（XCard 入口）的固定展示文案，不随语言切换
const String kMSXMainXcardTabLabel = 'Xcard';

/// 主页底部需要登录才可切入的 Tab 索引集合（钱包 XCard 与资产 Tab）
const Set<int> kMSXMainLoginRequiredTabIndices = <int>{
  kMSXMainXcardTabIndex,
  kMSXMainAssetsTabIndex,
};

/// 构建主页底部 5 个导航项配置：将原第 4 个“资讯”Tab 替换为钱包（XCard 入口）
List<MSXNavItemData> buildMSXMainNavTabs(BuildContext context) {
  return <MSXNavItemData>[
    MSXNavItemData(
      path: MsximageAsset.assetSvgMsxIconsNavTabHomeInactive,
      activePath: MsximageAsset.assetSvgMsxIconsNavTabHomeActive,
      label: context.l10n().home_tab_msx,
      lottieKey: 'msx',
    ),
    MSXNavItemData(
      path: MsximageAsset.assetSvgMsxIconsNavTabMarketsInactive,
      activePath: MsximageAsset.assetSvgMsxIconsNavTabMarketsActive,
      label: context.l10n().home_market,
      lottieKey: 'market',
    ),
    MSXNavItemData(
      path: MsximageAsset.assetSvgMsxIconsNavTabTradeInactive,
      activePath: MsximageAsset.assetSvgMsxIconsNavTabTradeActive,
      label: context.l10n().home_trade,
      iconSize: kMSXMainTradeIconSize,
      lottieKey: 'trade',
    ),
    const MSXNavItemData(
      path: ImagesIconAsset.assetSvgWallet,
      activePath: ImagesIconAsset.assetSvgWallet,
      // 产品要求：第 4 个 Tab 固定显示英文品牌名 Xcard，不参与多语言翻译
      label: kMSXMainXcardTabLabel,
      lottieKey: 'wallet',
    ),
    MSXNavItemData(
      path: MsximageAsset.assetSvgMsxIconsNavTabAssetsInactive,
      activePath: MsximageAsset.assetSvgMsxIconsNavTabAssetsActive,
      label: context.l10n().home_finance,
      lottieKey: 'assets',
    ),
  ];
}

/// 解析主页底部 Tab 点击埋点名称
String resolveMSXMainBottomTabTrackName(int tabIndex) {
  if (tabIndex == 0) return MSXHomeBottomTabNames.home;
  if (tabIndex == 1) return MSXHomeBottomTabNames.market;
  if (tabIndex == kMSXMainTradeTabIndex) return MSXHomeBottomTabNames.trade;
  if (tabIndex == kMSXMainXcardTabIndex) return MSXHomeBottomTabNames.wallet;
  if (tabIndex == kMSXMainAssetsTabIndex) return MSXHomeBottomTabNames.assets;
  return MSXHomeBottomTabNames.home;
}

/// 解析主页底部 Tab 切换广播事件类型标识
String resolveMSXMainAppTabEventType(int tabIndex) {
  switch (tabIndex) {
    case 0:
      return 'home';
    case 1:
      return 'market';
    case kMSXMainTradeTabIndex:
      return 'trade';
    case kMSXMainXcardTabIndex:
      return 'wallet';
    default:
      return 'assets';
  }
}

/// Figma Tabbar Container 高度
const double _kTabBarHeight = 52;

/// 交易 Tab 图标展示尺寸（设计稿 34×34）
const double kMSXMainTradeIconSize = 34;

/// 交易 34px 圆标探出 Container 的高度。
/// 交易 Tab 列高 = 图标 34 + 间距 4 + 文字行高 13 = 51，
/// 而 Container 可用高度 = 52 - 底部内边距 4 = 48，故探出 51 - 48 = 3。
/// 修改图标尺寸时需同步调整（旧值 44 对应 13）。
const double kMSXMainTradeOverflow = 3;

/// 首页底部导航控件
class MSXHomeNavBarWidget extends StatefulWidget {
  // Tab数据
  final List<MSXNavItemData> tabs;

  // Tab 点击事件
  final Function(int) onTap;

  // 当前索引
  final int currentIndex;

  /// 需要登录才能进入的单个 Tab 索引（兼容旧调用方）
  final int loginRequiredTabIndex;

  /// 需要登录才能进入的多个 Tab 索引集合（如钱包 XCard Tab 与资产 Tab）
  final Set<int> loginRequiredTabIndices;

  /// 登录态判定回调（默认读取全局用户登录态，支持单测注入）
  final bool Function()? isLoggedIn;

  /// 未登录点击受保护 Tab 时的跳转回调（默认跳转登录页，支持单测注入）
  final VoidCallback? onLoginRequired;

  const MSXHomeNavBarWidget({
    super.key,
    required this.tabs,
    required this.onTap,
    required this.currentIndex,
    this.loginRequiredTabIndex = -1,
    this.loginRequiredTabIndices = const <int>{},
    this.isLoggedIn,
    this.onLoginRequired,
  });

  @override
  State<MSXHomeNavBarWidget> createState() => MSX_HomeNavBarState();
}

class MSX_HomeNavBarState extends State<MSXHomeNavBarWidget> {
  late int _selectedIndex = widget.currentIndex;

  /// 判断指定索引的底部 Tab 是否需要登录后才可切入
  bool _requiresLogin(int index) {
    return index == widget.loginRequiredTabIndex ||
        widget.loginRequiredTabIndices.contains(index);
  }

  /// 读取当前用户登录状态，优先使用外部注入的判定函数
  bool _checkIsLoggedIn() {
    final checker = widget.isLoggedIn;
    if (checker != null) {
      return checker();
    }
    return MSXUserInfoManager().isLogin();
  }

  @override
  void didUpdateWidget(MSXHomeNavBarWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      _selectedIndex = widget.currentIndex;
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final bottomInset = max(mediaQuery.padding.bottom, mediaQuery.viewPadding.bottom);
    final bg = context.cvColors().bgFirst;
    // 导航栏根节点只向 Scaffold 申报标准容器高度，避免 Trade 图标上探的
    // 部分（kMSXMainTradeOverflow）提前截断页面内容；根节点同时接管溢出区域的命中测试。
    return _OverflowHitTestStack(
      overflowTop: kMSXMainTradeOverflow,
      clipBehavior: Clip.none,
      children: [
        SizedBox(
          width: double.infinity,
          height: _kTabBarHeight + bottomInset,
        ),
        Positioned.fill(child: ColoredBox(color: bg)),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: ColoredBox(
            color: context.cvColors().borderSubtle,
            child: const SizedBox(height: 0.5, width: double.infinity),
          ),
        ),
        // 底部五个导航项按窗口全宽均分，避免侧边状态区使导航整体偏左；
        // 保留原有底部留白及交易图标上探高度，背景和分隔线继续铺满窗口。
        Positioned(
          left: 0,
          right: 0,
          top: -kMSXMainTradeOverflow,
          height: kMSXMainTradeOverflow + _kTabBarHeight,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(
                widget.tabs.length,
                (index) => MSXHomeTabWidget(
                  itemData: widget.tabs[index],
                  isActive: _selectedIndex == index,
                  onTap: () {
                    // 登录态拦截：未登录点击受保护 Tab（如钱包 XCard、资产）时跳转登录页，不更新选中索引
                    if (_requiresLogin(index) && !_checkIsLoggedIn()) {
                      final loginHandler = widget.onLoginRequired;
                      if (loginHandler != null) {
                        loginHandler();
                      } else {
                        pushToLogin();
                      }
                      return;
                    }
                    setState(() {
                      _selectedIndex = index;
                    });
                    widget.onTap(index);
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 允许 Trade 图标在导航栏标准高度上方绘制并响应点击。
///
/// Flutter 默认只会在 RenderBox 自身范围内继续对子节点做命中测试；导航栏缩短
/// 上探高度后，普通 Stack 会导致 Trade 图标上探部分可见但无法点击。
class _OverflowHitTestStack extends Stack {
  const _OverflowHitTestStack({
    required this.overflowTop,
    required super.children,
    super.clipBehavior,
  });

  final double overflowTop;

  @override
  RenderStack createRenderObject(BuildContext context) {
    return _RenderOverflowHitTestStack(
      overflowTop: overflowTop,
      alignment: alignment,
      textDirection: textDirection ?? Directionality.maybeOf(context),
      fit: fit,
      clipBehavior: clipBehavior,
    );
  }

  @override
  void updateRenderObject(
      BuildContext context, _RenderOverflowHitTestStack renderObject) {
    renderObject
      ..overflowTop = overflowTop
      ..alignment = alignment
      ..textDirection = textDirection ?? Directionality.maybeOf(context)
      ..fit = fit
      ..clipBehavior = clipBehavior;
  }
}

class _RenderOverflowHitTestStack extends RenderStack {
  _RenderOverflowHitTestStack({
    required double overflowTop,
    required super.alignment,
    required super.textDirection,
    required super.fit,
    required super.clipBehavior,
  }) : _overflowTop = overflowTop;

  double _overflowTop;

  double get overflowTop => _overflowTop;

  set overflowTop(double value) {
    if (_overflowTop == value) return;
    _overflowTop = value;
    markNeedsPaint();
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    final hitBounds = Rect.fromLTWH(
      0,
      -overflowTop,
      size.width,
      size.height + overflowTop,
    );
    if (!hitBounds.contains(position)) return false;
    if (hitTestChildren(result, position: position) || hitTestSelf(position)) {
      result.add(BoxHitTestEntry(this, position));
      return true;
    }
    return false;
  }
}

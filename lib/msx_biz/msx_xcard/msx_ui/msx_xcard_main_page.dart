import 'dart:async';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
// import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_activation_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_show_cards_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_action_buttons_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_tabs_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_transaction_preview.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_activation_bottom_sheet.dart';
import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_open_card_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_open_card_result_page.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
// import 'package:msx/msx_widgets/msx_duo_layout.dart';
import 'package:skeletonizer/skeletonizer.dart';

class MSXXcardMainPage extends StatefulWidget {
  const MSXXcardMainPage({
    super.key,
    this.showBackIcon = true,
    this.controller,
  });

  /// XCard 主页骨架屏组件 Key，便于组件与保活切换状态断言
  static const Key skeletonKey = Key('xcard_main_skeleton');

  /// 骨架屏卡片占位块与部分隔线 Key，便于校验浅色/深色双主题视觉渲染
  static const Key skeletonCardKey = Key('xcard_skeleton_card');
  static const Key skeletonDividerKey = Key('xcard_skeleton_tabs_divider');

  /// 浅色主题骨架屏底色与扫光高光色（对应 MSXJCBaseColor.gray3 / gray4）
  static const Color lightSkeletonBaseColor = Color(0xFFF2F4F6);
  static const Color lightSkeletonHighlightColor = Color(0xFFEBEDF1);

  /// 深色主题骨架屏底色与扫光高光色（对应 MSXJCBaseColor.gray14 / gray13，避免原 bgSecond 纯黑导致反差异常）
  static const Color darkSkeletonBaseColor = Color(0xFF222429);
  static const Color darkSkeletonHighlightColor = Color(0xFF2B2E33);

  /// 是否展示顶栏返回按钮（作为主页底部 Tab 嵌入时传 false，独立路由打开时默认 true）
  final bool showBackIcon;

  /// 可选注入控制器，便于测试或共享控制器场景复用
  final MSXXcardController? controller;

  @override
  State<MSXXcardMainPage> createState() => _MSXXcardMainPageState();
}

class _MSXXcardMainPageState extends State<MSXXcardMainPage>
    with AutomaticKeepAliveClientMixin, WidgetsBindingObserver {
  late final MSXXcardController _controller;
  bool _ownsController = false;
  double? _logicalWidth;
  StreamSubscription<MSXAppTabSelectEvent>? _appTabSelectSubscription;

  /// 作为主页底部 PageView Tab 嵌入时开启保活，避免切离 Tab 后销毁控制器导致每次切回重走骨架屏；独立路由打开时不保活
  @override
  bool get wantKeepAlive => !widget.showBackIcon;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // 控制器所有权管理：仅当前页面创建并注册的控制器在销毁时执行 Get.delete，避免路由与底部 Tab 共存时误删
    if (widget.controller != null) {
      _controller = widget.controller!;
      if (!Get.isRegistered<MSXXcardController>()) {
        Get.put<MSXXcardController>(_controller);
        _ownsController = true;
      }
    } else if (Get.isRegistered<MSXXcardController>()) {
      _controller = Get.find<MSXXcardController>();
      if (!_controller.isCardListLoading.value) {
        _controller.fetchCardList(
          showLoading: _controller.shouldShowLoadingSkeleton,
        );
      }
    } else {
      _controller = Get.put(
        MSXXcardController(
          isLoggedIn: () => MSXUserInfoManager().isLogin(),
        ),
      );
      _ownsController = true;
    }

    if (!widget.showBackIcon) {
      // 作为主页底部 Tab 嵌入时：切回钱包（XCard）Tab 按是否完成首轮加载决定静默刷新或展示骨架屏；切离时自动隐藏卡片隐私明文
      _appTabSelectSubscription =
          eventBus.on<MSXAppTabSelectEvent>().listen((event) {
        if (!mounted) return;
        final isXCardTab = event.index == 3 || event.type == 'wallet';
        if (isXCardTab) {
          if (!_controller.isCardListLoading.value) {
            _controller.fetchCardList(
              showLoading: _controller.shouldShowLoadingSkeleton,
            );
          }
        } else {
          _controller.clearPrivacyInfo();
        }
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _logicalWidth ??=
        View.of(context).physicalSize.width / View.of(context).devicePixelRatio;
  }

  @override
  void didChangeMetrics() {
    if (!mounted) return;
    final view = View.of(context);
    final width = view.physicalSize.width / view.devicePixelRatio;
    if (_logicalWidth != null && (width - _logicalWidth!).abs() > 1) {
      _controller.clearPrivacyInfo();
    }
    _logicalWidth = width;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _appTabSelectSubscription?.cancel();
    _appTabSelectSubscription = null;
    if (_ownsController && Get.isRegistered<MSXXcardController>()) {
      Get.delete<MSXXcardController>();
    }
    super.dispose();
  }

  /// 解析当前上下文是否为深色模式（优先响应 MSXAppTheme，无挂载时兼容 Theme.brightness、MSXAppInfoManager 与 Get.isDarkMode）
  bool _isDarkTheme(BuildContext context) {
    final inherited = MSXAppTheme.maybeOf(context);
    final themeBrightness = Theme.of(context).brightness;
    if (inherited != null) {
      return inherited.theme.colors.bgFirst.computeLuminance() < 0.5;
    }
    return themeBrightness == Brightness.dark ||
        MSXAppInfoManager().isDark() ||
        Get.isDarkMode;
  }

  /// 解析当前上下文对应的双主题色板
  MSXColors _resolveThemeColors(BuildContext context, {required bool isDark}) {
    final inherited = MSXAppTheme.maybeOf(context);
    if (inherited != null) {
      return inherited.theme.colors;
    }
    return isDark ? MSXColors.dark() : MSXColors.light();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDark = _isDarkTheme(context);
    final colors = _resolveThemeColors(context, isDark: isDark);

    return Scaffold(
      backgroundColor: colors.bgFirst,
      appBar: MSXJCAppBar(
        title: context.l10n().xcard_title,
        backgroundColor: colors.bgFirst,
        isDark: isDark,
        backIconShow: widget.showBackIcon,
      ),
      body: Obx(() {
        if (_controller.isCardListLoading.value) {
          return _buildSkeleton(context, isDark: isDark, animate: true);
        }

        if (_controller.cardListErrorStatus.value != null) {
          return _buildErrorState(context);
        }

        // 未完成当前登录态的首轮卡列表加载（如退出登录后的后台保活态）时不挂载激活组件，避免未登录触发实名与卡种请求
        if (!_controller.hasLoadedCardList.value &&
            _controller.cardList.isEmpty) {
          return _buildSkeleton(context, isDark: isDark, animate: false);
        }

        if (_controller.cardList.isEmpty) {
          return _buildCardActivation(context);
        }

        return _buildCardContent(context, colors);
      }),
    );
  }

  Widget _buildSkeletonBlock({
    Key? key,
    double? width,
    required double height,
    required Color color,
    double radius = 4,
  }) {
    return Skeleton.leaf(
      child: Container(
        key: key,
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }

  // 骨架屏加载状态（对齐 Web 端 src/view/xcard/index.jsx 卡片 + 4 功能键 + 列表段落结构，适配深浅双主题与扫光动效）
  Widget _buildSkeleton(
    BuildContext context, {
    required bool isDark,
    required bool animate,
  }) {
    final baseColor = isDark
        ? MSXXcardMainPage.darkSkeletonBaseColor
        : MSXXcardMainPage.lightSkeletonBaseColor;
    final highlightColor = isDark
        ? MSXXcardMainPage.darkSkeletonHighlightColor
        : MSXXcardMainPage.lightSkeletonHighlightColor;
    final dividerColor = isDark
        ? MSXXcardMainPage.darkSkeletonHighlightColor
        : MSXXcardMainPage.lightSkeletonHighlightColor;

    return Skeletonizer(
      key: MSXXcardMainPage.skeletonKey,
      enabled: animate,
      effect: ShimmerEffect(
        baseColor: baseColor,
        highlightColor: highlightColor,
        duration: const Duration(milliseconds: 1200),
      ),
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            // 卡片骨架屏
            _buildSkeletonBlock(
              key: MSXXcardMainPage.skeletonCardKey,
              width: double.infinity,
              height: 220,
              color: baseColor,
              radius: 16,
            ),
            const SizedBox(height: 32),
            // 底部 4 个快捷操作按钮骨架屏
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(4, (index) {
                return _buildSkeletonBlock(
                  key: Key('xcard_skeleton_action_$index'),
                  width: 48,
                  height: 48,
                  color: baseColor,
                  radius: 16,
                );
              }),
            ),
            const SizedBox(height: 28),
            // Tabs 顶部分割线与列表段落骨架屏
            Container(
              key: MSXXcardMainPage.skeletonDividerKey,
              width: double.infinity,
              height: 1,
              color: dividerColor,
            ),
            const SizedBox(height: 24),
            _buildSkeletonBlock(
              width: 140,
              height: 16,
              color: baseColor,
              radius: 4,
            ),
            const SizedBox(height: 16),
            _buildSkeletonBlock(
              width: double.infinity,
              height: 16,
              color: baseColor,
              radius: 4,
            ),
            const SizedBox(height: 12),
            _buildSkeletonBlock(
              width: double.infinity,
              height: 16,
              color: baseColor,
              radius: 4,
            ),
            const SizedBox(height: 12),
            _buildSkeletonBlock(
              width: double.infinity,
              height: 16,
              color: baseColor,
              radius: 4,
            ),
            const SizedBox(height: 12),
            FractionallySizedBox(
              widthFactor: 0.62,
              child: _buildSkeletonBlock(
                width: double.infinity,
                height: 16,
                color: baseColor,
                radius: 4,
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  // 页面加载失败状态区域：展示网络错误插画(Network icon)、标题、描述以及重新加载按钮
  Widget _buildErrorState(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: const EdgeInsets.only(top: 58.0, left: 24.0, right: 24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // 失败网络图标：展示 96x96 Network icon 矢量图并适配当前主题颜色
            SvgPicture.asset(
              ImagesXcardAsset.assetSvgNetworkIcon,
              width: 96,
              height: 96,
              colorFilter: ColorFilter.mode(
                context.cvColors().textFirst,
                BlendMode.srcIn,
              ),
            ),
            const SizedBox(height: 17),
            // 加载失败标题：加粗突出显示
            Text(
              context.l10n().webview_load_fail,
              textAlign: TextAlign.center,
              style: context.font16().copyWith(
                    fontWeight: FontWeight.w600,
                    color: context.cvColors().textFirst,
                  ),
            ),
            const SizedBox(height: 13),
            // 失败描述文案：次要文本颜色，提示稍后重试
            Text(
              context.l10n().http_server_error_toast,
              textAlign: TextAlign.center,
              style: context.font14().copyWith(
                    color: context.cvColors().textThird,
                  ),
            ),
            const SizedBox(height: 25),
            // 重新加载按钮：不撑满组件，包裹内容，左右 padding 为 12，圆角胶囊样式
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _controller.fetchCardList(showLoading: true),
              child: Container(
                height: 32,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: context.cvColors().btnSoft,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      context.l10n().xcard_reload,
                      style: context.font12().copyWith(
                            fontWeight: FontWeight.w500,
                            color: context.cvColors().textFirst,
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 未绑卡/激活状态 (等同于 React 中的 <CardActivation />)
  Widget _buildCardActivation(BuildContext context) {
    return const MSXXCardActivationWidget();
  }

  Widget _buildWarnings(BuildContext context) {
    return Obx(() {
      final cardList = _controller.cardList;
      final activeIndex = _controller.activeCardIndex.value;
      if (cardList.isEmpty || activeIndex >= cardList.length) {
        return const SizedBox();
      }
      final activeCard = cardList[activeIndex];
      final status = activeCard['status'];
      final b2cStatus = _controller.activeCardB2cStatus.value;
      final b2cReason = _controller.activeCardB2cReason.value;
      final bindStatus = _controller.activeCardBindStatus.value;
      final bindFailReason = _controller.activeCardBindFailReason.value;
      final cardNoStr = [
        activeCard['card_no'],
        activeCard['cardNo'],
      ].map((e) => e?.toString().trim() ?? '').firstWhere(
            (e) => e.isNotEmpty,
            orElse: () => '',
          );
      final cardNumberStr = [
        activeCard['cardNumber'],
        activeCard['card_number'],
        cardNoStr,
      ].map((e) => e?.toString().trim() ?? '').firstWhere(
            (e) => e.isNotEmpty,
            orElse: () => '',
          );

      final cardId = activeCard['id'];
      final cardIdStr = cardId?.toString().trim() ?? '';
      final banners = <Widget>[];

      // 1. B2C 开卡实名审核状态横幅（对齐 Web `ShowCards.jsx`，按卡片 `id` 跳转 `/xcard/open-card/result`，不传脱敏掩码卡号）
      if (b2cStatus == 'reviewing') {
        banners.add(
          GestureDetector(
            key: const Key('xcard_home_b2c_reviewing_banner'),
            onTap: () {
              if (cardIdStr.isEmpty) return;
              final args = <String, dynamic>{
                'id': cardId,
                'status': 'reviewing',
              };
              if (GoRouter.maybeOf(context) != null) {
                context.push(MSXXCardOpenCardResultPage.routePath, extra: args);
              } else {
                Get.toNamed(
                  MSXXCardOpenCardResultPage.routePath,
                  arguments: args,
                );
              }
            },
            child: Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: context.cvColors().bgOrange,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2.0),
                    child: Icon(
                      Icons.error,
                      color: Color(0xFFF79009),
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              MSXXCardOpenCardStrings.tr(
                                context,
                                'home_b2c_reviewing_title',
                              ),
                              style: context.font12().copyWith(
                                    color: context.cvColors().textFirst,
                                    fontWeight: FontWeight.w500,
                                  ),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                MSXXCardOpenCardStrings.tr(
                                  context,
                                  'home_b2c_reviewing_banner',
                                ),
                                style: context.font12().copyWith(
                                      color: context.cvColors().textSecond,
                                    ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                              MSXXCardOpenCardStrings.tr(
                                context,
                                'home_b2c_resubmit_action',
                              ),
                              style: context.font14().copyWith(
                                    color: context.cvColors().textFirst,
                                    fontWeight: FontWeight.w500,
                                  ),
                            ),
                            Icon(
                              Icons.chevron_right,
                              size: 16,
                              color: context.cvColors().textFirst,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      } else if (b2cStatus == 'rejected') {
        banners.add(
          GestureDetector(
            key: const Key('xcard_home_b2c_rejected_banner'),
            onTap: () {
              if (cardIdStr.isEmpty) return;
              final args = <String, dynamic>{
                'id': cardId,
                'status': 'rejected',
                if (b2cReason.isNotEmpty) 'reason': b2cReason,
              };
              if (GoRouter.maybeOf(context) != null) {
                context.push(MSXXCardOpenCardResultPage.routePath, extra: args);
              } else {
                Get.toNamed(
                  MSXXCardOpenCardResultPage.routePath,
                  arguments: args,
                );
              }
            },
            child: Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3F2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2.0),
                    child: Icon(
                      Icons.error,
                      color: Color(0xFFF04438),
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          b2cReason.isNotEmpty
                              ? '${MSXXCardOpenCardStrings.tr(context, 'home_b2c_rejected_title')} ($b2cReason)'
                              : '${MSXXCardOpenCardStrings.tr(context, 'home_b2c_rejected_title')} ${MSXXCardOpenCardStrings.tr(context, 'home_b2c_rejected_banner')}',
                          style: context.font12().copyWith(
                                color: context.cvColors().textFirst,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                              MSXXCardOpenCardStrings.tr(
                                context,
                                'home_b2c_resubmit_action',
                              ),
                              style: context.font14().copyWith(
                                    color: context.cvColors().textFirst,
                                    fontWeight: FontWeight.w500,
                                  ),
                            ),
                            Icon(
                              Icons.chevron_right,
                              size: 16,
                              color: context.cvColors().textFirst,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }

      // 2. V2 绑卡状态轮询提示横幅（2=处理中，3=失败，4=需更换邮箱）
      if (bindStatus == 2) {
        banners.add(
          Container(
            key: const Key('xcard_home_bind_status_2_banner'),
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: context.cvColors().bgOrange,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.sync, color: Color(0xFFF79009), size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    MSXXCardOpenCardStrings.tr(
                      context,
                      'home_bind_status_processing',
                    ),
                    style: context.font12().copyWith(
                          color: context.cvColors().textFirst,
                        ),
                  ),
                ),
              ],
            ),
          ),
        );
      } else if (bindStatus == 3 || bindStatus == 4) {
        banners.add(
          Container(
            key: Key('xcard_home_bind_status_${bindStatus}_banner'),
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.error, color: Color(0xFFEF4444), size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    bindStatus == 4
                        ? MSXXCardOpenCardStrings.tr(
                            context,
                            'home_bind_status_change_email',
                          )
                        : (bindFailReason.isNotEmpty
                            ? bindFailReason
                            : MSXXCardOpenCardStrings.tr(
                                context,
                                'home_bind_status_failed',
                              )),
                    style: context.font12().copyWith(
                          color: const Color(0xFFEF4444),
                        ),
                  ),
                ),
              ],
            ),
          ),
        );
      }

      if (status == 'un_activated') {
        banners.add(
          Padding(
            padding: const EdgeInsets.only(top: 12.0),
            child: GestureDetector(
              onTap: () {
                // 弹出激活卡片弹窗（兼容接口返回的 card_no 与 cardNo 字段）
                showXCardActivationBottomSheet(
                  context,
                  cardNumber: cardNumberStr,
                  cardNo: cardNoStr,
                  onSuccess: () {
                    _controller.fetchCardList(showLoading: true);
                  },
                );
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: context.cvColors().bgOrange, // Warning background
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2.0),
                      child: Icon(
                        Icons.error,
                        color: Color(0xFFFDB022),
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.l10n().xcard_card_not_activated,
                            style: context.font12().copyWith(
                                  color: context.cvColors().textFirst,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Text(
                                context.l10n().xcard_activate_now,
                                style: context.font14().copyWith(
                                      color: context.cvColors().textFirst,
                                      fontWeight: FontWeight.w500,
                                    ),
                              ),
                              Icon(
                                Icons.chevron_right,
                                size: 16,
                                color: context.cvColors().textFirst,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }
      if (banners.isEmpty) {
        return const SizedBox();
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: banners,
      );
    });
  }

  Widget _buildCardContent(BuildContext context, MSXColors colors) {
    // 暂停已绑卡双列。恢复时启用此分支、下方布局类和对应导入。
    /*
    final index = _controller.activeCardIndex.value;
    final activeCard = index < _controller.cardList.length
        ? _controller.cardList[index]
        : null;
    return _BoundCardLayout(
      cardNo: activeCard?['card_no']?.toString(),
      walletBuilder: (onSelected) =>
          _buildWalletScrollView(context, colors, onSelected),
    );
    */
    return SafeArea(
      top: false,
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: _buildWalletScrollView(context, colors, null),
        ),
      ),
    );
  }

  Widget _buildWalletScrollView(
    BuildContext context,
    MSXColors colors,
    ValueChanged<MSXXCardTransactionPreviewData>? onSelected,
  ) {
    return DefaultTabController(
      length: 3,
      child: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Column(
                  children: [
                    const SizedBox(height: 16),
                    MSXXCardShowCardsWidget(controller: _controller),
                    const SizedBox(height: 24),
                    const MSXXCardActionButtonsWidget(),
                    _buildWarnings(context),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: _SliverAppBarDelegate(
                child: Container(
                  color: colors.bgFirst,
                  child: const MSXXCardTabsWidget(),
                ),
              ),
            ),
          ];
        },
        body: MSXXCardTabsViewWidget(onTransactionSelected: onSelected),
      ),
    );
  }
}

/*
class _BoundCardLayout extends StatefulWidget {
  const _BoundCardLayout({required this.cardNo, required this.walletBuilder});

  final String? cardNo;
  final Widget Function(ValueChanged<MSXXCardTransactionPreviewData>?)
      walletBuilder;

  @override
  State<_BoundCardLayout> createState() => _BoundCardLayoutState();
}

class _BoundCardLayoutState extends State<_BoundCardLayout> {
  MSXXCardTransactionPreviewData? _transaction;
  late final StreamSubscription<MSXUserLoginStatusEvent> _loginSubscription;

  @override
  void initState() {
    super.initState();
    // 登录态变更即失效，包括新会话重新拿到相同卡片列表的情况。
    _loginSubscription = eventBus.on<MSXUserLoginStatusEvent>().listen((_) {
      if (mounted && _transaction != null) {
        setState(() => _transaction = null);
      }
    });
  }

  @override
  void didUpdateWidget(_BoundCardLayout oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.cardNo != oldWidget.cardNo) _transaction = null;
  }

  @override
  void dispose() {
    _loginSubscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = MSXDuoLayout.twoPane(context, constraints);
            // 左栏始终位于同一位置，折叠时保留嵌套滚动和当前记录 Tab。
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 3,
                  child: MSXDuoPane(
                    overrideWidth: wide,
                    child: widget.walletBuilder(
                      wide
                          ? (transaction) =>
                              setState(() => _transaction = transaction)
                          : null,
                    ),
                  ),
                ),
                if (wide) ...[
                  const VerticalDivider(width: 1),
                  Expanded(
                    flex: 2,
                    child: MSXXCardTransactionPreview(transaction: _transaction),
                  ),
                ],
              ],
            );
          },
        ),
      );
}
*/

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  _SliverAppBarDelegate({required this.child});
  final Widget child;

  @override
  double get minExtent => 48.0;
  @override
  double get maxExtent => 48.0;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return SizedBox.expand(child: child);
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return child != oldDelegate.child;
  }
}

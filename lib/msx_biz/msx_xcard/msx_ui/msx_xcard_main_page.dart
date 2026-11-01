import 'dart:async';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_activation_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_show_cards_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_action_buttons_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_tabs_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_activation_bottom_sheet.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXXcardMainPage extends StatefulWidget {
  const MSXXcardMainPage({
    super.key,
    this.showBackIcon = true,
    this.controller,
  });

  /// XCard 主页骨架屏组件 Key，便于组件与保活切换状态断言
  static const Key skeletonKey = Key('xcard_main_skeleton');

  /// 是否展示顶栏返回按钮（作为主页底部 Tab 嵌入时传 false，独立路由打开时默认 true）
  final bool showBackIcon;

  /// 可选注入控制器，便于测试或共享控制器场景复用
  final MSXXcardController? controller;

  @override
  State<MSXXcardMainPage> createState() => _MSXXcardMainPageState();
}

class _MSXXcardMainPageState extends State<MSXXcardMainPage>
    with AutomaticKeepAliveClientMixin {
  late final MSXXcardController _controller;
  bool _ownsController = false;
  StreamSubscription<MSXAppTabSelectEvent>? _appTabSelectSubscription;

  /// 作为主页底部 PageView Tab 嵌入时开启保活，避免切离 Tab 后销毁控制器导致每次切回重走骨架屏；独立路由打开时不保活
  @override
  bool get wantKeepAlive => !widget.showBackIcon;

  @override
  void initState() {
    super.initState();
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
  void dispose() {
    _appTabSelectSubscription?.cancel();
    _appTabSelectSubscription = null;
    if (_ownsController && Get.isRegistered<MSXXcardController>()) {
      Get.delete<MSXXcardController>();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().xcard_title,
        backgroundColor: context.cvColors().bgFirst,
        backIconShow: widget.showBackIcon,
      ),
      body: Obx(() {
        if (_controller.isCardListLoading.value) {
          return _buildSkeleton(context);
        }

        if (_controller.cardListErrorStatus.value != null) {
          return _buildErrorState(context);
        }

        // 未完成当前登录态的首轮卡列表加载（如退出登录后的后台保活态）时不挂载激活组件，避免未登录触发实名与卡种请求
        if (!_controller.hasLoadedCardList.value &&
            _controller.cardList.isEmpty) {
          return _buildSkeleton(context);
        }

        if (_controller.cardList.isEmpty) {
          return _buildCardActivation(context);
        }

        return _buildCardContent(context);
      }),
    );
  }

  // 骨架屏加载状态 (等同于 React 中的 loading ? Skeleton)
  Widget _buildSkeleton(BuildContext context) {
    return Padding(
      key: MSXXcardMainPage.skeletonKey,
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Column(
        children: [
          const SizedBox(height: 16),
          // 卡片骨架屏
          Container(
            height: 220,
            decoration: BoxDecoration(
              color: context.cvColors().bgSecond,
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          const SizedBox(height: 32),
          // 底部按钮骨架屏
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(4, (index) {
              return Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: context.cvColors().bgSecond,
                  borderRadius: BorderRadius.circular(16),
                ),
              );
            }),
          ),
          const SizedBox(height: 24),
          // Tabs骨架屏
          Expanded(
            child: Container(
              color: context.cvColors().bgSecond,
            ),
          ),
        ],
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

      if (status == 'un_activated') {
        return Padding(
          padding: const EdgeInsets.only(top: 12.0),
          child: GestureDetector(
            onTap: () {
              // 弹出激活卡片弹窗（兼容接口返回的 card_no 与 cardNo 字段）
              final cardNoStr =
                  (activeCard['card_no'] ?? activeCard['cardNo'])?.toString() ??
                      '';
              showXCardActivationBottomSheet(
                context,
                cardNumber: (activeCard['cardNumber'] ?? cardNoStr).toString(),
                cardNo: cardNoStr,
                onSuccess: () {
                  _controller.fetchCardList(showLoading: true);
                },
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
        );
      }
      return const SizedBox();
    });
  }

  Widget _buildCardContent(BuildContext context) {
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
                  color: context.cvColors().bgFirst,
                  child: const MSXXCardTabsWidget(),
                ),
              ),
            ),
          ];
        },
        body: const MSXXCardTabsViewWidget(),
      ),
    );
  }
}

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

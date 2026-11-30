import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_common.dart';
import 'package:msx/msx_biz/msx_futures/msx_index.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_futures_config_availability.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:msx/msx_apis/msx_coupon_center/msx_coupon_center_repository.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'dart:async';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_open_dialog.dart';

int countActiveFuturesPositions(Iterable<MSXFuturesPositionModel> positions) {
  return positions
      .where((position) => position.positionSize.decimal > 0.decimal)
      .length;
}

// 合约交易底部持仓，当前委托
class MSXJCFuturesTradeTabWidget extends ConsumerStatefulWidget {
  const MSXJCFuturesTradeTabWidget({
    super.key,
    required this.coinType,
    required this.tabController,
    this.couponListAvailable = true,
    this.onCouponsTabTap,
  });

  final TabController tabController;

  /// 所属市场由入口传入，独立 RWA 页面不依赖普通合约页面祖先。
  final MSXKlineMarketType coinType;

  /// 交易配置可用后，选中的卡券页签才能挂载列表并同步数量。
  final bool couponListAvailable;
  final VoidCallback? onCouponsTabTap;

  @override
  ConsumerState<MSXJCFuturesTradeTabWidget> createState() {
    return MSXJCFuturesTradeTabWidgetState();
  }
}

class MSXJCFuturesTradeTabWidgetState
    extends ConsumerState<MSXJCFuturesTradeTabWidget> {
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  // 顶部高度
  double tabHeight = 30;

  // 卡券数量
  int _couponsCount = 0;
  int _couponCountRequest = 0;

  StreamSubscription<MSXUserLoginStatusEvent>? _loginStatusSubscription;
  StreamSubscription<MSXFuturesCouponCountEvent>? _couponCountSubscription;
  StreamSubscription<MSXFuturesCouponsRefreshEvent>? _couponRefreshSubscription;

  bool get _usesCouponList {
    final pages = visibleFuturesPages(
        ref.read(futuresStateProvider(type: _coinType)).futuresPageTypes);
    return widget.couponListAvailable &&
        widget.tabController.index == pages.indexOf(MSXJCFuturesPageType.coupons);
  }

  @override
  void initState() {
    super.initState();
    // 监听登录状态变化
    _loginStatusSubscription =
        eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (mounted && (!event.isLogin || !_usesCouponList)) {
        _refreshCouponCount(loggedOut: !event.isLogin);
      }
    });
    _couponCountSubscription =
        eventBus.on<MSXFuturesCouponCountEvent>().listen((event) {
      if (!mounted ||
          event.coinType != _coinType ||
          event.session != MSXUserInfoCase().sessionGeneration ||
          !MSXUserInfoManager().isLogin()) {
        return;
      }
      // 列表刚获得可展示的数量，避免旧的页签请求覆盖兑换后的结果。
      _couponCountRequest++;
      _setCouponCount(event.count);
    });
    _couponRefreshSubscription =
        eventBus.on<MSXFuturesCouponsRefreshEvent>().listen((event) {
      if (!mounted ||
          !event.appliesTo(_coinType, MSXUserInfoCase().sessionGeneration)) {
        return;
      }
      // 卡券列表在展示时用列表响应同步数量，否则由横栏发起查询。
      if (_usesCouponList) {
        _couponCountRequest++;
      } else {
        _refreshCouponCount();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_usesCouponList) {
        _refreshCouponCount();
      }
    });
  }

  @override
  void dispose() {
    _loginStatusSubscription?.cancel();
    _couponCountSubscription?.cancel();
    _couponRefreshSubscription?.cancel();
    super.dispose();
  }

  Future<void> _refreshCouponCount({bool loggedOut = false}) async {
    final request = ++_couponCountRequest;
    final session = MSXUserInfoCase().sessionGeneration;
    if (loggedOut || !MSXUserInfoManager().isLogin()) {
      _setCouponCount(0);
      return;
    }
    // 页签数量与统一列表使用相同的查询范围，并丢弃旧请求或旧账号的结果。
    bool isCurrent() => mounted &&
        request == _couponCountRequest &&
        session == MSXUserInfoCase().sessionGeneration;
    try {
      final coupons =
          await MSXCouponCenterRepository().welfareActiveFuturesTrialCoupons(
        isCurrent: isCurrent,
      );
      if (isCurrent()) _setCouponCount(coupons.length);
    } catch (error) {
      logger.w('查询合约卡券页签数量失败: ${error.runtimeType}');
    }
  }

  void _setCouponCount(int count) {
    if (count != _couponsCount) setState(() => _couponsCount = count);
  }

  @override
  Widget build(BuildContext context) {
    // 顶部数量直接监听底部列表对应的 Provider，避免列表更新后仍使用旧缓存。
    final positionCount = countActiveFuturesPositions(ref.watch(
        futuresStateProvider(type: _coinType)
            .select((value) => value.allPositionList)));
    final entrustCount = ref.watch(allEntrustProvider(_coinType)).length;
    double labelPaddingSize = MSXAppInfoManager().languageIsEn() ? 8 : 10;
    double paddingSize = 16 - labelPaddingSize;
    List<Widget> tabs = [];

    if (!mounted) {
      return const SizedBox.shrink();
    }

    // 标题和内容、TabController 共用可见页规则。
    final futuresPageTypes = visibleFuturesPages(
      ref.read(futuresStateProvider(type: _coinType)).futuresPageTypes,
    );

    for (var element in futuresPageTypes) {
      final title = element.title(context);
      if (element == MSXJCFuturesPageType.position) {
        tabs.add(_buildTradeTab(title, count: positionCount));
      } else if (element == MSXJCFuturesPageType.orders) {
        tabs.add(_buildTradeTab(title, count: entrustCount));
      } else if (element == MSXJCFuturesPageType.coupons) {
        tabs.add(
            _buildTradeTab(title, count: _couponsCount > 0 ? _couponsCount : null));
      }
    }

    return Container(
      width: double.infinity,
      height: 40,
      decoration: BoxDecoration(
          // 横栏作为吸顶内容独立绘制背景，避免 Sliver 复用旧图层时露出白色或黑色底色。
          color: context.cvColors().bgFirst,
          border: Border(
              bottom: BorderSide(
                  color: context.cvColors().borderSubtle, width: 0.5))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
              child: TabBar(
            dividerHeight: 0,
            tabAlignment: TabAlignment.start,
            controller: widget.tabController,
            onTap: (index) {
              if (futuresPageTypes[index] == MSXJCFuturesPageType.coupons) {
                widget.onCouponsTabTap?.call();
              }
            },
            isScrollable: true,
            indicatorWeight: 3,
            indicator: MSXJCCustomIndicator(
              radius: 1,
              color: context.cvColors().textFirst,
            ),
            labelStyle: context.cvColors().textFirst.s14W500,
            unselectedLabelStyle: context.cvColors().textThird.s14W500,
            padding: EdgeInsets.fromLTRB(paddingSize, 0, paddingSize, 0),
            labelColor: context.cvColors().textFirst,
            unselectedLabelColor: context.cvColors().textThird,
            labelPadding:
                EdgeInsets.fromLTRB(labelPaddingSize, 0, labelPaddingSize, 0),
            physics: const NeverScrollableScrollPhysics(),
            // 禁止 pageView 滑动
            tabs: tabs,
          )),
          InkWell(
            onTap: () => _pushRecordVC(
              fromPosition: futuresPageTypes
                      .indexOf(MSXJCFuturesPageType.position) ==
                  widget.tabController.index,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                16,
                0,
                16,
                9,
              ),
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxSpotOrder,
                    noDark: true),
                width: 20,
                height: 20,
                colorFilter: ColorFilter.mode(
                    context.cvColors().textThird, BlendMode.srcIn),
              ),
            ),
          )
        ],
      ),
    );
  }

  /// 统一 Tab 文案行高并贴底对齐（3px 指示条上沿上方留出 6px 间距），标题与数量括号间距固定为 2。
  Widget _buildTradeTab(String title, {int? count}) {
    const tabStrut = StrutStyle(
      fontSize: 14,
      height: 20 / 14,
      forceStrutHeight: true,
    );
    return Tab(
      height: 37,
      child: Align(
        alignment: Alignment.bottomCenter,
        widthFactor: 1.0,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: count != null
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      title,
                      softWrap: false,
                      strutStyle: tabStrut,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      '($count)',
                      softWrap: false,
                      strutStyle: tabStrut,
                    ),
                  ],
                )
              : Text(
                  title,
                  softWrap: false,
                  strutStyle: tabStrut,
                ),
        ),
      ),
    );
  }

  /// 实盘记录只读统一账户，可在交易配置或开户状态未就绪时查看。
  void _pushRecordVC({required bool fromPosition}) {
    if (!mounted) {
      return;
    }
    if (!MSXUserInfoManager().isLogin()) {
      pushToLogin();
      return;
    }

    if (_coinType != MSXKlineMarketType.uType &&
        _coinType != MSXKlineMarketType.rwaFutures &&
        _coinType.isOpenFuture != true) {
      final symbolM = ref.read(futuresStateProvider(type: _coinType)).symbolM;
      validIsOpenFutures(context, symbolM, coinType: _coinType);
      return;
    }
    context.push(MSXJCFuturesRouters.historyRecordPage(
      coinType: _coinType,
      index: '${fromPosition ? MSXJCHistoryPageType.position.value : 0}',
    ));
  }
}

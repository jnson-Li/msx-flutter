import 'dart:async';

import 'package:msx/msx_spot_trade/msx_rwa/msx_rwa_spot_page.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_main/msx_ip_banned.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_home_futures/msx_home_futures_page.dart';
import 'package:msx/msx_home_futures/msx_futures_page_list.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_spot_trade_page.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_on_chain_trade_page.dart';
import 'package:msx/msx_stocks/msx_pages/msx_stock_trade_page.dart';

import 'package:msx/msx_apis/msx_event_trade/msx_event_trade_repository.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stock_check_kyc_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_symbol_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_page/msx_event_trading_page.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_singleton.dart';
import 'package:msx/msx_adjust/msx_AdjustManager.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_stock_notice_banner.dart';
import 'package:msx/msx_welfare_center/msx_service/msx_future_coupon_badge_service.dart';

/// 现货交易主页
class MSXMainSpotTradePage extends StatefulWidget {
  const MSXMainSpotTradePage({
    super.key,
    required this.openSpotDrawer,
    required this.symbolChangeController,
    this.openFuturesDrawer,
    this.futureBanned = false,
    this.ip = '',
    this.stockNoticeRepository,
    this.tabPagesOverride,
  });

  final ValueChanged<Pair<MSXBizType, int>> openSpotDrawer;
  final ValueChanged<MSXKlineMarketType>? openFuturesDrawer;
  final MSXSymbolChangeController symbolChangeController;
  final bool futureBanned;
  final String ip;
  @visibleForTesting
  final MSXKlineStockNoticeRepository? stockNoticeRepository;
  @visibleForTesting
  final List<Widget> Function(BuildContext context)? tabPagesOverride;

  @override
  State<MSXMainSpotTradePage> createState() => MSXMainSpotTradePageState();
}

class MSXMainSpotTradePageState extends State<MSXMainSpotTradePage>
    with SingleTickerProviderStateMixin {
  MSXJCTabControl jcTabControl = MSXJCTabControl();
  final GlobalKey<MSX_JCHomeFuturesPageListState> _futuresPageKey =
      GlobalKey<MSX_JCHomeFuturesPageListState>();
  final GlobalKey<MSX_JCHomeFuturesPageListState> _rwaFuturesPageKey =
      GlobalKey<MSX_JCHomeFuturesPageListState>();
  StreamSubscription<MSXAppTabSelectEvent>? _appTabSubscription;
  bool _accountValidationScheduled = false;

  /// 事件交易是否可见
  bool _eventVisible = false;

  /// 事件交易是否可见第一次
  bool _eventVisibleFirst = false;
  final MSXEventTradeRepository _eventTradeRepository =
      MSXEventTradeRepository();

  /// 底部交易 Tab 顶部休市提醒数据（与 K 线页同步展示单行标题，点击弹出详情弹框）。
  MSXKlineStockNoticeItem? _stockNotice;

  /// 用户手动关闭的休市提醒标识（按 id + title 记录，新公告上架时仍可正常展示）。
  String? _dismissedStockNoticeKey;
  int _stockNoticeRequestSeq = 0;

  String? _stockNoticeKey(MSXKlineStockNoticeItem? item) {
    if (item == null || item.displayTitle.isEmpty) return null;
    return '${item.id ?? ''}:${item.displayTitle}';
  }

  bool get _isCurrentStockNoticeDismissed {
    final currentKey = _stockNoticeKey(_stockNotice);
    return currentKey != null && currentKey == _dismissedStockNoticeKey;
  }

  bool get _showFutures =>
      Global.channelConfigModel?.appConfig?.hideFutures == false;

  int get _futuresTabIndex => _showFutures ? 1 : -1;
  int get _rwaFuturesTabIndex => 2 + (_showFutures ? 1 : 0);

  int get _stockTabIndex {
    if (Global.channelConfigModel?.appConfig?.hideStock != false) return -1;
    return 3 + (_showFutures ? 1 : 0);
  }

  int get _onChainTabIndex {
    if (Global.channelConfigModel?.appConfig?.hideOnChain != false) return -1;
    var index = 3 + (_showFutures ? 1 : 0);
    if (Global.channelConfigModel?.appConfig?.hideStock == false) index++;
    return index;
  }

  @override
  void initState() {
    super.initState();
    _syncAccountPageVisibility(jcTabControl.index);
    // 底部资产→交易不会重新选中内部 RWA Tab。直接监听底部返回入口，
    // 刷新选中的 RWA 余额并重试当前市场开户，不依赖嵌套子页面是否收到 visible/active。
    _appTabSubscription = eventBus.on<MSXAppTabSelectEvent>().listen((event) {
      if (event.type == 'trade') {
        _refreshSelectedRwaBalance();
        _scheduleSelectedAccountValidation();
        if (_stockNotice == null || _isCurrentStockNoticeDismissed) {
          _loadStockNotice();
        }
      }
    });
    widget.symbolChangeController.addListener(_onFuturesMarketPairSelected);
    if (MSXUserInfoManager().isLogin()) {
      MSXStockCheckKYCController().getAuthModel();
    }
    _checkEventStatus();
    _loadStockNotice();
    eventBus.onSticky<MSXTradeTabSelectEvent>().listen((event) {
      if (event.type == MSXKlineMarketType.spot) {
        _selectTradeTab(event.spotProduct == MSXSpotProduct.rwa
            ? 1 + (_showFutures ? 1 : 0)
            : 0);
      } else if (event.type == MSXKlineMarketType.stock) {
        final index = _stockTabIndex;
        if (index >= 0) _selectTradeTab(index);
      } else if (event.type == MSXKlineMarketType.onChainType) {
        final index = _onChainTabIndex;
        if (index >= 0) _selectTradeTab(index);
      } else if (event.type == MSXKlineMarketType.rwaFutures) {
        _selectTradeTab(_rwaFuturesTabIndex);
      }
    });
    eventBus.onSticky<MSXFuturesTabSelectEvent>().listen((event) {
      if (event.type == MSXKlineMarketType.rwaFutures.futuresMarketKey()) {
        _selectTradeTab(_rwaFuturesTabIndex);
        return;
      }
      if (_futuresTabIndex >= 0) {
        _selectTradeTab(_futuresTabIndex);
        _onFuturesTabSelected();
      }
    });
  }

  // 点击 Tab 与路由/币对跳转共用页面标记，先同步再切页，避免生命周期
  // 已开始校验开户时，仍被旧的分页标记拦截。离开时同时清除另一市场标记。
  void _syncAccountPageVisibility(int index) {
    kJCFuturesSingleton.updateTradePageVisibility(
      index: index,
      futuresTabIndex: _futuresTabIndex,
      rwaFuturesTabIndex: _rwaFuturesTabIndex,
    );
  }

  void _selectTradeTab(int index) {
    if (!mounted) return;
    _syncAccountPageVisibility(index);
    jcTabControl.animateTo(index);
    _scheduleSelectedAccountValidation();
  }

  // 交易子页保活且嵌套多层生命周期，显式选中后在下一帧向当前市场补发开户校验。
  // 合并 Tab 动画与路由回调，回调执行时重新读取索引，快速切页不会校验离开的市场。
  void _scheduleSelectedAccountValidation() {
    if (_accountValidationScheduled || !mounted) return;
    _accountValidationScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _accountValidationScheduled = false;
      if (!mounted) return;
      final index = jcTabControl.index;
      if (index == _futuresTabIndex) {
        _futuresPageKey.currentState?.validateAccountOnTradeTabSelected();
      } else if (index == _rwaFuturesTabIndex) {
        _rwaFuturesPageKey.currentState?.validateAccountOnTradeTabSelected();
      }
    });
  }

  void _refreshSelectedRwaBalance() {
    if (!mounted || jcTabControl.index != _rwaFuturesTabIndex) return;
    _rwaFuturesPageKey.currentState?.refreshRwaBalanceOnReturn();
  }

  void _onFuturesMarketPairSelected() {
    final marketType = widget.symbolChangeController.futuresMarketType;
    if (marketType == MSXKlineMarketType.rwaFutures) {
      _selectTradeTab(_rwaFuturesTabIndex);
    } else if (marketType == MSXKlineMarketType.uType && _futuresTabIndex >= 0) {
      _selectTradeTab(_futuresTabIndex);
    }
  }

  @override
  void dispose() {
    _appTabSubscription?.cancel();
    _syncAccountPageVisibility(-1);
    widget.symbolChangeController.removeListener(_onFuturesMarketPairSelected);
    super.dispose();
  }

  /// 获取 tabs 列表
  List<String> _getTabs(BuildContext context) {
    final tabs = <String>[
      context.l10n().flutter_spot,
    ];

    if (_showFutures) {
      tabs.add(context.l10n().home_futures);
    }

    tabs.add(context.l10n().home_rwa_spot);
    tabs.add(context.l10n().home_rwa_futures);

    if (Global.channelConfigModel?.appConfig?.hideStock == false) {
      tabs.add(context.l10n().home_stocks);
    }
    if (Global.channelConfigModel?.appConfig?.hideOnChain == false) {
      tabs.add(context.l10n().on_chain_title_simple);
    }

    if (_eventVisible) {
      tabs.add(context.l10n().event_trading);
    }

    if (Global.channelConfigModel?.appConfig?.hindLegalTender == false) {
      tabs.add(context.l10n().legal_tender);
    }

    return tabs;
  }

  /// 获取 tabPages 列表
  List<Widget> _getTabPages() {
    var pageIndex = 0;
    final pages = <Widget>[
      ChildPageLifecycleWrapper(
        index: pageIndex++,
        wantKeepAlive: true,
        child: MSXSpotTradePage(
          bizType: MSXBizType.spot,
          openSpotDrawer: (value) {
            widget.openSpotDrawer.call(value);
          },
          symbolChangeController: widget.symbolChangeController,
          tabIndex: 0,
        ),
      ),
    ];

    if (_showFutures) {
      pages.add(ChildPageLifecycleWrapper(
        index: pageIndex++,
        wantKeepAlive: true,
        child: widget.futureBanned
            ? MSXIpBanned(ip: widget.ip)
            : MSXJCHomeFuturesPage(
                isContractDemo: false,
                tabMarginTop: 0,
                embedInParentTab: true,
                pageListKey: _futuresPageKey,
                openFuturesDrawer: (coinType) {
                  widget.openFuturesDrawer?.call(coinType);
                },
                symbolChangeController: widget.symbolChangeController,
              ),
      ));
    }

    // RWA 现货测试期复用完整现货 UI 和协议；Tab 身份保留用于后续接口适配。
    pages.add(ChildPageLifecycleWrapper(
      index: pageIndex++,
      wantKeepAlive: true,
      child: RwaSpotPage(
        openSpotDrawer: widget.openSpotDrawer,
        symbolChangeController: widget.symbolChangeController,
      ),
    ));
    pages.add(ChildPageLifecycleWrapper(
      index: pageIndex++,
      wantKeepAlive: true,
      child: MSXJCHomeFuturesPage(
        isContractDemo: false,
        tabMarginTop: 0,
        embedInParentTab: true,
        marketType: MSXKlineMarketType.rwaFutures,
        pageListKey: _rwaFuturesPageKey,
        openFuturesDrawer: (coinType) => widget.openFuturesDrawer?.call(coinType),
        symbolChangeController: widget.symbolChangeController,
      ),
    ));

    if (Global.channelConfigModel?.appConfig?.hideStock == false) {
      pages.add(ChildPageLifecycleWrapper(
        index: pageIndex++,
        wantKeepAlive: true,
        child: MSXStockTradePage(
          bizType: MSXBizType.stock,
          symbolChangeController: widget.symbolChangeController,
        ),
      ));
    }

    if (Global.channelConfigModel?.appConfig?.hideOnChain == false) {
      pages.add(ChildPageLifecycleWrapper(
        index: pageIndex++,
        wantKeepAlive: true,
        child: MSXOnChainTradePage(
          bizType: MSXBizType.onChain,
          openSpotDrawer: (value) {
            widget.openSpotDrawer.call(value);
          },
          symbolChangeController: widget.symbolChangeController,
          tabIndex: 1,
        ),
      ));
    }

    if (_eventVisible) {
      pages.add(
        ChildPageLifecycleWrapper(
          index: pageIndex++,
          wantKeepAlive: true,
          child: const MSXEventTradingPage(),
        ),
      );
    }
    return pages;
  }

  void _onFuturesTabSelected() {
    MSXAdjustManager()
        .setAdjustEvent(MSXAdjustCode().contract, MSXAdEventType.Other);
    bool shouldAutoSwitchToCoupons = false;
    if (Get.isRegistered<MSXFutureCouponBadgeService>()) {
      final service = MSXFutureCouponBadgeService.instance;
      service.refresh();
      if (service.shouldShowTipRx.value) {
        service.markTipClosed();
        if (service.hasExperienceOrBonus) {
          shouldAutoSwitchToCoupons = true;
        }
      }
    }
    eventBus.fire(MSXAppTabSelectEvent(
      type: 'futures',
      index: 2,
      shouldAutoSwitchToCoupons: shouldAutoSwitchToCoupons,
    ));
  }

  // 异步拉取休市提醒公开列表接口；不区分 RWA 与加密货币，在底部交易 Tab 顶部同步展示单行标题。
  Future<void> _loadStockNotice() async {
    final int seq = ++_stockNoticeRequestSeq;
    final repo =
        widget.stockNoticeRepository ?? MSXKlineStockNoticeRepository.instance;
    final notice = await repo.fetchActiveNotice();
    if (!mounted ||
        seq != _stockNoticeRequestSeq ||
        (notice?.id == _stockNotice?.id &&
            notice?.displayTitle == _stockNotice?.displayTitle &&
            notice?.displayContent == _stockNotice?.displayContent)) {
      return;
    }
    setState(() {
      _stockNotice = notice;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tabs = _getTabs(context);
    final tabPages =
        widget.tabPagesOverride?.call(context) ?? _getTabPages();
    return PageViewLifecycleWrapper(
      onLifecycleEvent: (value) {
        if (value == LifecycleEvent.visible) {
          _checkEventStatus();
          _refreshSelectedRwaBalance();
          if (_stockNotice == null || _isCurrentStockNoticeDismissed) {
            _loadStockNotice();
          }
        }
      },
      child: Container(
        color: context.cvColors().bgFirst,
        child: Column(
          children: [
            SizedBox(height: MediaQuery.paddingOf(context).top),
            if (!_isCurrentStockNoticeDismissed &&
                (_stockNotice?.displayTitle.isNotEmpty ?? false))
              MSXKlineStockNoticeBanner(
                message: _stockNotice!.displayTitle,
                notice: _stockNotice,
                onClose: () {
                  setState(() {
                    _dismissedStockNoticeKey = _stockNoticeKey(_stockNotice);
                  });
                },
              ),
            Expanded(
              child: MSXJCTabController(
                marginTop: 0,
                titles: tabs,
                tabPages: tabPages,
                control: jcTabControl,
                canScroll: false,
                isShowLine: true,
                callback: (index) {
                  if (index == tabs.length - 1) {
                    pushP2pTrading(context);
                  }
                },
                normalCallback: (index) {
                  final changed = jcTabControl.index != index;
                  jcTabControl.index = index;
                  _syncAccountPageVisibility(index);
                  if (changed) _scheduleSelectedAccountValidation();
                  if (index == _rwaFuturesTabIndex) {
                    _rwaFuturesPageKey.currentState?.refreshRwaPageConfig();
                  }
                  if (index == _futuresTabIndex) {
                    _onFuturesTabSelected();
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 检查是否开通事件合约
  void _checkEventStatus() {
    if (MSXUserInfoManager().isLogin()) {
      _eventTradeRepository.checkEventStatus().then((value) {
        if (value == null || !mounted) return;
        setState(() {
          _eventVisible = value.visible;
        });
        if (_eventVisible && !_eventVisibleFirst) {
          _eventVisibleFirst = true;
          MSXEventsTrackUtil.track('show_event', properties: {
            MSXCommonEvent.objId.name: 'events_contract_entrance'
          });
        }
      });
    }
  }
}

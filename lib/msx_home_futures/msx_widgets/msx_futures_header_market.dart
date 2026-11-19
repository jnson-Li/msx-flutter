import 'dart:async';
import 'package:msx/msx_home_futures/msx_widgets/msx_rwa_futures_header_status.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_rwa_futures_session_state.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_star_repository.dart';

import 'package:msx/msx_home_futures/msx_futures_config_availability.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_biz/msx_futures/msx_index.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_open_dialog.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_more_dialog.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_untils/msx_common_url.dart';
import 'package:msx/msx_untils/msx_help_center.dart';
import 'package:msx/msx_widgets/msx_maxwidth_container.dart';

import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_session.dart';

// 页面会话仓库可按市场替换，测试隔离网络但保留请求、旧响应校验和状态发布流程。
final rwaFuturesHeaderSessionRepositoryProvider =
    Provider.family<MSXFuturesRepository, MSXKlineMarketType>(
        (ref, market) => MSXFuturesRepository(type: market));

class MSXJCFuturesHeadMarketWidget extends ConsumerStatefulWidget {
  const MSXJCFuturesHeadMarketWidget({
    super.key,
    required this.coinType,
    required this.jcMiniKlinePosition,
    this.openFuturesDrawer,
    required this.onMiniKlineClick,
    this.miniKlineExpand = false,
    this.isShowPowerSubsidy = false,
    this.onSettingsChanged,
  });

  final MSXKlineMarketType coinType;

  /// 设置页返回后由交易页重读布局配置。
  final VoidCallback? onSettingsChanged;

  /// 是否显示算力补贴
  final bool isShowPowerSubsidy;

  /// 左边的菜单栏
  final ValueChanged<MSXKlineMarketType>? openFuturesDrawer;

  final Function(bool expand) onMiniKlineClick;
  final bool miniKlineExpand;
  final MSXJCMiniKlinePosition jcMiniKlinePosition;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSXJCFuturesHeadMarketWidgetState();
  }
}

class MSXJCFuturesHeadMarketWidgetState
    extends ConsumerState<MSXJCFuturesHeadMarketWidget> {
  //
  MSXKlineMarketType get _coinType => widget.coinType;

  //
  MSXFuturesState get _futuresState {
    return ref.read(futuresStateProvider(type: _coinType));
  }

  //
  MSXFuturesSateNotifier get _stateNotifier {
    return ref.read(futuresStateProvider(type: _coinType).notifier);
  }

  // 获取自选的
  MSXFuturesQuotaRepo? _quotaServer;

  /// 记录上一次的涨跌幅
  String? _lastCrValue;
  // 记录上一次的背景色
  Color? _lastBgColor;
  // 记录上一次的文字颜色
  Color? _lastCrColor;
  Timer? _rwaSessionTicker;
  DateTime? _rwaSessionNextFetchAt;
  int _rwaSessionRequest = 0;
  int? _rwaSessionSymbolId;
  int? _rwaSessionFlightSymbolId;
  bool _rwaSessionRefreshPending = false;
  bool _rwaSessionLoading = true;
  MSXRwaSpotSession? _rwaSession;
  MSXMarketSession? _rwaDisplayedSession;
  ProviderSubscription<bool>? _rwaRestrictionSubscription;
  ProviderSubscription<MSXMarketSession?>? _rwaMarketSessionSubscription;

  void _releaseRwaSessionStateListeners() {
    _rwaRestrictionSubscription?.close();
    _rwaRestrictionSubscription = null;
    _rwaMarketSessionSubscription?.close();
    _rwaMarketSessionSubscription = null;
  }
  MSXJCMiniKlinePosition get _jcMiniKlinePosition => widget.jcMiniKlinePosition;
  bool get _miniKlineExpand => widget.miniKlineExpand;

  void _initData() {
    _quotaServer = MSXFuturesQuotaRepo();
  }

  /// 获取交易对
  String _getSymbolText() {
    final config = _futuresState.symbolM;
    if (!isUsableFuturesConfig(config)) {
      return futuresSymbolFallbackText(
        isRwa: _coinType == MSXKlineMarketType.rwaFutures,
      );
    }
    String res = config.pair.isNotEmpty ? config.pair : config.symbol;
    res = res.replaceAll("_", "").toUpperCase();
    return res;
  }

  @override
  void initState() {
    super.initState();
    _initData();
    _startRwaSessionTicker();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadRwaSession();
    });
  }

  @override
  void didUpdateWidget(covariant MSXJCFuturesHeadMarketWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.coinType != widget.coinType) {
      _releaseRwaSessionStateListeners();
      _rwaSessionSymbolId = null;
      _rwaSession = null;
      _rwaDisplayedSession = null;
      _rwaSessionNextFetchAt = null;
      _rwaSessionLoading = true;
      if (widget.coinType == MSXKlineMarketType.rwaFutures) {
        _startRwaSessionTicker();
      } else {
        _stopRwaSessionTicker();
      }
      _loadRwaSession();
    }
  }

  @override
  void dispose() {
    _stopRwaSessionTicker();
    _releaseRwaSessionStateListeners();
    _rwaSessionRequest++;
    super.dispose();
  }

  /// 弹窗倒计时用的是服务器校正时钟。这里每秒用同一时钟检查，
  /// 到点就切已在时间表里的下一段，并重新请求；不能等手机墙钟走到结束时间。
  void _startRwaSessionTicker() {
    if (_coinType != MSXKlineMarketType.rwaFutures || _rwaSessionTicker != null) {
      return;
    }
    _rwaSessionTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      _onRwaSessionTick();
    });
  }

  void _stopRwaSessionTicker() {
    _rwaSessionTicker?.cancel();
    _rwaSessionTicker = null;
  }

  DateTime _rwaSessionClock() => _rwaSession?.now() ?? DateTime.now().toUtc();

  void _onRwaSessionTick() {
    if (!mounted || _coinType != MSXKlineMarketType.rwaFutures) return;
    final session = _rwaSession;
    final now = _rwaSessionClock();
    final symbolId = _rwaSessionSymbolId;
    if (session != null && symbolId != null && symbolId > 0) {
      final tick = rwaFuturesSessionTick(
        data: session,
        now: now,
        nextFetchAt: _rwaSessionNextFetchAt,
      );
      final closed = rwaFuturesSessionClosedProvider(symbolId);
      if (ref.read(closed) != tick.closed) {
        ref.read(closed.notifier).state = tick.closed;
      }
      final marketSession = rwaFuturesMarketSessionProvider(symbolId);
      if (ref.read(marketSession) != tick.session) {
        ref.read(marketSession.notifier).state = tick.session;
      }
      // 时间表内的下一段先改顶部文案和下单限制，不必等接口返回。
      if (tick.session != _rwaDisplayedSession) {
        setState(() => _rwaDisplayedSession = tick.session);
      }
      if (tick.fetchDue) _loadRwaSession();
      return;
    }
    if (rwaSessionRefreshDue(serverNow: now, nextFetchAt: _rwaSessionNextFetchAt)) {
      _loadRwaSession();
    }
  }

  /// 飞行中的请求不要覆盖尚未到达的时段边界，到点后的重试才延后。
  void _deferRwaSessionFetchWhileInFlight() {
    _rwaSessionNextFetchAt = rwaSessionDeadlineWhileLoading(
      serverNow: _rwaSessionClock(),
      nextFetchAt: _rwaSessionNextFetchAt,
    );
  }

  /// RWA 顶部标签按币对 id 读取 session；切换交易对时丢弃旧响应并重启刷新。
  Future<void> _loadRwaSession() async {
    if (_coinType != MSXKlineMarketType.rwaFutures) {
      _stopRwaSessionTicker();
      _rwaSessionNextFetchAt = null;
      _rwaDisplayedSession = null;
      if (_rwaSession != null && mounted) {
        setState(() => _rwaSession = null);
      }
      return;
    }
    _startRwaSessionTicker();
    final symbol = ref.read(futuresStateProvider(type: _coinType)).symbolM;
    final symbolId = symbol.id;
    if (symbolId <= 0) return;
    if (_rwaSessionSymbolId != symbolId) {
      // 切币后的快速响应可能早于下一帧 watch 新币对；在请求前持有订阅，
      // 避免 autoDispose 在 UI 绑定前丢失已发布状态，切币/销毁时明确释放。
      _releaseRwaSessionStateListeners();
      _rwaRestrictionSubscription = ref.listenManual(
          rwaFuturesSessionClosedProvider(symbolId), (_, __) {});
      _rwaMarketSessionSubscription = ref.listenManual(
          rwaFuturesMarketSessionProvider(symbolId), (_, __) {});
      _rwaSessionSymbolId = symbolId;
      _rwaSessionFlightSymbolId = null;
      ref.read(rwaFuturesSessionClosedProvider(symbolId).notifier).state = false;
      ref.read(rwaFuturesMarketSessionProvider(symbolId).notifier).state = null;
      // 新币对首个响应完成前整行显示骨架；同币对后台刷新保留现有内容。
      _rwaSessionNextFetchAt = null;
      if (mounted) {
        setState(() {
          _rwaSession = null;
          _rwaDisplayedSession = null;
          _rwaSessionLoading = true;
        });
      }
    }
    if (_rwaSessionFlightSymbolId == symbolId) return;
    _rwaSessionRefreshPending = false;
    final requestId = ++_rwaSessionRequest;
    _rwaSessionFlightSymbolId = symbolId;
    _deferRwaSessionFetchWhileInFlight();
    try {
      final session = await ref
          .read(rwaFuturesHeaderSessionRepositoryProvider(_coinType))
          .rwaContractSession(symbolId: symbolId);
      if (!mounted ||
          requestId != _rwaSessionRequest ||
          _rwaSessionSymbolId != symbolId) {
        return;
      }
      // 与 K 线详情一致：空响应保留当前币对的上次状态，首次为空则仅显示涨跌幅。
      final activeSession = rwaFuturesHeaderSessionAfterRefresh(
        previous: _rwaSession,
        incoming: session,
      );
      final now = activeSession?.now() ?? DateTime.now().toUtc();
      final closed = isRwaFuturesMarketOrderBlocked(activeSession, now);
      // 校验请求版本和币对后发布市价限制；顶部标签仍独立按实际时段展示。
      ref.read(rwaFuturesSessionClosedProvider(symbolId).notifier).state = closed;
      ref.read(rwaFuturesMarketSessionProvider(symbolId).notifier).state =
          activeSession == null ? null : resolveRwaSpotSession(activeSession, now);
      // 每次响应都刷新标签，覆盖盘前/盘中/盘后互切，不能只比较休市布尔值。
      setState(() {
        _rwaSession = activeSession;
        _rwaDisplayedSession = activeSession == null
            ? null
            : resolveRwaSpotSession(activeSession, now);
        _rwaSessionLoading = false;
      });
      // 下一次拉取跟倒计时用同一个服务器时钟。最后一段结束后由 tick 立刻再请求。
      _rwaSessionNextFetchAt = session == null
          ? (activeSession == null
              ? now.add(rwaSpotSessionRetryDelay)
              : nextRwaSpotSessionFetchAt(activeSession, now))
          : nextRwaSpotSessionFetchAt(session, now);
    } catch (error) {
      logger.e(
        'RWA futures session failed: symbolId=$symbolId ${error.runtimeType}',
      );
      if (!mounted || requestId != _rwaSessionRequest) return;
      // 首次失败也结束占位并显示涨跌幅，后台重试不重复闪骨架。
      setState(() => _rwaSessionLoading = false);
      _rwaSessionNextFetchAt = _rwaSessionClock().add(rwaSpotSessionRetryDelay);
    } finally {
      if (_rwaSessionFlightSymbolId == symbolId) {
        _rwaSessionFlightSymbolId = null;
        if (_rwaSessionRefreshPending && mounted) {
          Future<void>.microtask(() {
            if (mounted) _loadRwaSession();
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _getHeadMarketWidget();
  }

  Widget _getHeadMarketWidget() {
    // 配置异步到达或切市场时同步刷新入口，不让展示占位继续触发行情导航。
    final klineReady = isUsableFuturesConfig(ref.watch(
        futuresStateProvider(type: _coinType).select((value) => value.symbolM)));
    if (_coinType == MSXKlineMarketType.rwaFutures) {
      final symbolId = ref.watch(futuresStateProvider(type: _coinType)
          .select((value) => value.symbolM.id));
      ref.watch(rwaFuturesSessionClosedProvider(symbolId));
      ref.watch(rwaFuturesMarketSessionProvider(symbolId));
    }
    ref.listen(rwaMarketStateRefreshProvider, (previous, next) {
      if (!mounted || _coinType != MSXKlineMarketType.rwaFutures) return;
      // 时段请求在途时保留一次补刷新，不能丢弃其间收到的交易状态变化。
      if (_rwaSessionFlightSymbolId != null) {
        _rwaSessionRefreshPending = true;
      } else {
        _loadRwaSession();
      }
    });
    ref.listen(
      futuresStateProvider(type: _coinType).select((value) => value.symbolM),
      (previous, next) {
        if (previous?.id != next.id) _loadRwaSession();
      },
    );
    final tickerM = ref
        .watch(futuresStateProvider(type: _coinType).select((v) => v.tickerM));
    final rate = tickerM.r.decimal * 100.decimal;
    var crValue = rate.formatString(digits: 2);
    //true:负数，false:正数
    bool flag = rate < 0.decimal;
    //显示文案
    String showCrValue = flag ? '$crValue%' : '+$crValue%';
    //文字颜色
    Color crColor;
    if (rate < 0.decimal) {
      crColor = context.cvColors().tradeSell;
    } else if (rate > 0.decimal) {
      crColor = context.cvColors().tradeBuy;
    } else {
      crColor = _coinType == MSXKlineMarketType.rwaFutures
          ? context.cvColors().textSecond
          : context.cvColors().textFirst;
    }
    Color bgColor =
        flag ? context.cvColors().negativeA10 : context.cvColors().positiveA10;
    final typeText = _futuresState.symbolM.showType(context);
    if (tickerM.s.isNotNullOrEmpty) {
      _lastCrValue = showCrValue;
      _lastBgColor = bgColor;
      _lastCrColor = crColor;
    } else if (_lastCrValue != null && _lastCrValue.isNotNullOrEmpty) {
      showCrValue = _lastCrValue!;
      bgColor = _lastBgColor!;
      crColor = _lastCrColor!;
    }

    return Padding(
      padding: const EdgeInsets.only(top: 10, left: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              /// 左侧市场名称以其图表
              InkWell(
                onTap: () async {
                  widget.openFuturesDrawer!(_coinType);
                  // Scaffold.of(context).openDrawer();
                },
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(
                      height: 24,
                      child: Align(
                        alignment: Alignment.center,
                        child: MSXMaxWidthContainer(
                          text: _getSymbolText(),
                          style: context.cvColors().textFirst.s18W600,
                          maxLines: 1,
                          maxWidth: kJCScreenUtil.screenWidth - 220,
                        ),
                      ),
                    ),
                    const SizedBox(
                      width: 4,
                    ),
                    if (isUsableFuturesConfig(_futuresState.symbolM))
                      SizedBox(
                        height: 24,
                        child: Align(
                          alignment: Alignment.center,
                          // 合约类型来自有效币对配置；配置缺失时隐藏默认“永续”占位，避免误导。
                          child: Container(
                            height: 16,
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              color: context.cvColors().bgGray,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              typeText,
                              style: context
                                  .cvColors()
                                  .textFirst
                                  .s10W400
                                  .copyWith(height: 1.3),
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(
                      width: MSXUIConstants.px_4,
                    ),
                    SizedBox(
                      width: 16,
                      height: 24,
                      child: Align(
                        alignment: Alignment.center,
                        child: context.walletDropDownImage(height: 16, width: 16),
                      ),
                    ),
                    const SizedBox(
                      width: MSXUIConstants.px_8,
                    ),
                  ],
                ),
              ),
              // 有市场提示
              Consumer(
                builder: (context, ref, child) {
                  final config = ref.watch(futuresStateProvider(type: _coinType)
                      .select((v) => v.marketTipsConfig));
                  bool visible = config.tipsType == 1 || config.tipsType == 3;
                  bool isMore = config.link.isNotNullOrEmpty;
                  // if (kDebugMode) {
                  //   visible = true;
                  //   isMore = false;
                  // }
                  return Visibility(
                    visible: visible,
                    child: InkWell(
                      onTap: () {
                        showBasicDialog(
                          context: context,
                          title: context.l10n().risk_warning,
                          content: config.content,
                          negativeText: isMore ? context.l10n().confirm : null,
                          positiveText: isMore
                              ? context.l10n().learn_more
                              : context.l10n().confirm,
                          positiveOnPressed: () {
                            if (isMore) {
                              pushToWebView(url: config.link);
                            }
                            if (Navigator.of(context).canPop()) {
                              Navigator.of(context).pop();
                            }
                          },
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(start: 4),
                        child: SvgPicture.asset(
                          context.asset(
                              MsximageAsset.assetSvgMsxIconsCommonWarningIcon,
                              noDark: true),
                          width: 16,
                          height: 16,
                          colorFilter: ColorFilter.mode(
                              context.cvColors().iconFillColor,
                              BlendMode.srcIn),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const Spacer(),
              Visibility(
                // 底部布局由底部标题栏控制，顶部不再显示展开入口。
                visible: _jcMiniKlinePosition == MSXJCMiniKlinePosition.top,
                child: InkWell(
                  key: const ValueKey('trade-mini-kline-toggle'),
                  onTap: () {
                    // 按钮仅发送意图，由页面统一更新展开状态。
                    widget.onMiniKlineClick.call(!_miniKlineExpand);
                  },
                  child: _getSvgPicture(
                      MsximageAsset.assetSvgMsxFuturesTradeMiniKlineTopIcon,
                      color: _miniKlineExpand
                          ? context.cvColors().linkNormal
                          : context.cvColors().textThird),
                ),
              ),
              InkWell(
                key: const ValueKey('trade-full-kline-link'),
                onTap: !klineReady ? null : () {
                  // 点击时再次读取最新状态，拦截配置失效后尚未重建的旧按钮。
                  final config = _futuresState.symbolM;
                  if (!isUsableFuturesConfig(config)) return;
                  // 跳转到k线页面
                  MSXUserBehaviorTracker()
                      .trackButtonClick('K线跳转按钮点击', screenName: '合约主页面');
                  context.push(MSXRouterManifest.kLineMainPage(
                      type: _coinType, symbol: config.symbol));
                },
                child: Container(
                  margin: const EdgeInsets.only(
                    left: 12,
                  ),
                  child: _getSvgPicture(context.asset(
                      MsximageAsset.assetSvgMsxSpotToKlineIcon,
                      noDark: true)),
                ),
              ),
              InkWell(
                onTap: () {
                  // 跳转到k线页面
                  MSXUserBehaviorTracker()
                      .trackButtonClick('更多按钮点击', screenName: '合约主页面');
                  // 更多
                  showMoreWidget(
                      context: context,
                      coinType: _coinType,
                      isFutures: true,
                      isOptional: _futuresState.isOptional,
                      isShowPowerSubsidy: widget.isShowPowerSubsidy,
                      onTapChanged: (value) {
                        moreWidgetOnTap(value);
                      });
                },
                child: Container(
                  margin: const EdgeInsets.only(
                      left: MSXUIConstants.px_12, right: MSXUIConstants.px_16),
                  child: _getSvgPicture(context.asset(
                      MsximageAsset.assetSvgMsxSpotMoreIcon,
                      noDark: true)),
                ),
              )
            ],
          ),
          // RWA 合约复用 K 线的时段文案和图标，后接涨跌幅；没有状态时仅显示涨跌幅。
          Container(
            margin: const EdgeInsets.only(top: 2),
            child: shouldShowRwaFuturesClosedTag(_coinType)
                ? MSXRwaFuturesHeaderStatus(
                    loading: _rwaSessionLoading,
                    session: _rwaSession,
                    sessionOf: () => _rwaSession,
                    changeRate: showCrValue,
                    changeColor: crColor,
                  )
                : Text(
                    showCrValue,
                    style: context
                        .font12()
                        .copyWith(color: crColor, fontWeight: FontWeight.w600),
                  ),
          ),
        ],
      ),
    );
  }

// 获取图片
  SvgPicture _getSvgPicture(imagePath, {Color? color}) {
    return SvgPicture.asset(
      imagePath,
      width: 20,
      height: 20,
      colorFilter: ColorFilter.mode(
          color ?? context.cvColors().textThird, BlendMode.srcATop),
    );
  }

  /// 更多点击了
  void moreWidgetOnTap(MSXJCFuturesMoreType moreType) {
    if (moreType == MSXJCFuturesMoreType.transfer) {
      // 划转
      pushToTransferWithCoinType(
          coinType: _coinType, symbolM: _futuresState.symbolM);
    } else if (moreType == MSXJCFuturesMoreType.strategy) {
      // 策略交易
      pushToStrategyTrading(context, market: _futuresState.symbolM.symbol);
    } else if (moreType == MSXJCFuturesMoreType.settings) {
      // 偏好设置
      if (MSXUserInfoManager().isLogin() == false) {
        pushToLogin();
        return;
      }
      if (MSXUserInfoManager().isLogin()) {
        // 已经登录的情况，判断是否已开通合约
        if (_coinType.isOpenFuture != true) {
          validIsOpenFutures(context, _futuresState.symbolM,
              coinType: _coinType);
          return;
        }
      }
      // openFuturesSettings(_coinType);
      final params = {'coinType': _coinType.value};
      context.push(Uri(
              path: MSXRouterManifest.futuresSettingsPath,
              queryParameters: params)
          .toString()).then((_) {
        if (!mounted) return;
        widget.onSettingsChanged?.call();
      });
    } else if (moreType == MSXJCFuturesMoreType.calculator) {
      // 计算器
      // openCalculator(_coinType, _futuresState.symbolM.symbol);
      final params = {'coinType': _coinType.value};
      context.push(Uri(
              path: MSXRouterManifest.futuresCalculatorPath,
              queryParameters: params)
          .toString());
    } else if (moreType == MSXJCFuturesMoreType.futuresInfo) {
      // 合约信息
      // openFuturesInfo(_coinType, _futuresState.symbolM.symbol); // 原生
      context.push(MSXJCFuturesRouters.inforsPage(
          coinType: _coinType, symbol: _futuresState.symbolM.symbol));
      // context.push(MSXRouterManifest.futuresInformationPage); // 之前写的需要删除
    } else if (moreType == MSXJCFuturesMoreType.futuresFee) {
      // 合约费率
      String feeRateUrl = MSXHelpCenter.helpCenterUrl;
      pushToWebView(url: feeRateUrl);
    }
    // else if (moreType == MSXJCFuturesMoreType.beginnerGuide) {
    //   // 新手引导
    //   openBeginnerGuide();
    // }
    else if (moreType == MSXJCFuturesMoreType.tradingTutorial) {
      // 交易教程
      final lan = mapToZendeskLang(MSXAppInfoManager().appInfo?.lang ?? 'en');
      final url = "https://jcwork.zendesk.com/hc/$lan/sections/10528263328025";
      pushToWebView(url: url);
    } else if (moreType == MSXJCFuturesMoreType.favorites) {
      // 自选
      _addFavorite();
      MSXEventsTrackUtil.track(futuresFavoriteSymbolAddClick, properties: {
        'symbol': _getSymbolText,
        'trade_market_type': widget.coinType.isSpot ? 'spot' : 'futures',
        'contract_type': widget.coinType.eventTrackType
      });
    } else if (moreType == MSXJCFuturesMoreType.cancelFavorites) {
      // 取消自选
      _removeFavorite();
      MSXEventsTrackUtil.track(futuresFavoriteSymbolRemoveClick, properties: {
        'symbol': _getSymbolText,
        'trade_market_type': widget.coinType.isSpot ? 'spot' : 'futures',
        'contract_type': widget.coinType.eventTrackType
      });
    } else if (moreType == MSXJCFuturesMoreType.powerSubsidy) {
      /// 算力补贴
      String powerSubsidyUrl =
          MSXAppInfoManager().getFixedBaseH5(MSXCommonlH5Url.powerSubsidyUrl);
      pushToWebView(url: powerSubsidyUrl);
    }
  }

  /// 添加收藏
  void _addFavorite() {
    if (MSXUserInfoManager().isLogin()) {
      // 是否已开通合约
      if (_coinType.isOpenFuture != true) {
        validIsOpenFutures(context, _futuresState.symbolM, coinType: _coinType);
        return;
      }
    }
    _quotaServer!
        .setOptional(_futuresState.symbolM.symbol,
            type: 0, marketType: _coinType)
        .then((value) {
      if (!mounted) return;
      _getOptionalList();
      eventBus.fire(MSXCollectEvent(page: _coinType == MSXKlineMarketType.rwaFutures
          ? MSXRwaFuturesStarRepository.eventPage : 'futureList'));
      XCMToast.success(context.l10n().collect_success);
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  /// 移除收藏
  void _removeFavorite() {
    _quotaServer!
        .setOptional(_futuresState.symbolM.symbol,
            type: 1, marketType: _coinType)
        .then((value) {
      if (!mounted) return;
      _getOptionalList();
      eventBus.fire(MSXCollectEvent(page: _coinType == MSXKlineMarketType.rwaFutures
          ? MSXRwaFuturesStarRepository.eventPage : 'futureList'));
      XCMToast.success(context.l10n().cancel_collect_success);
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  /// 获取收藏列表
  void _getOptionalList() {
    if (_coinType.isDemoFutures()) {
      MSXFuturesRepository(type: _coinType).collectionList().then((value) {
        _stateNotifier.updateOptionalList(value ?? []);
      });
    } else {
      _quotaServer!.getOptionalList(marketType: _coinType).then((value) {
        final optionalSymbols =
            value?.map((e) => e.symbol ?? '').toList() ?? [];
        _stateNotifier.updateOptionalList(optionalSymbols);
      });
    }
  }
}

import 'dart:async';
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
  Timer? _rwaSessionTimer;
  int _rwaSessionRequest = 0;
  int? _rwaSessionSymbolId;
  int? _rwaSessionFlightSymbolId;
  bool _rwaSessionRefreshPending = false;
  bool _isRwaSessionClosed = false;
  MSXRwaSpotSession? _rwaSession;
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadRwaSession();
    });
  }

  @override
  void didUpdateWidget(covariant MSXJCFuturesHeadMarketWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.coinType != widget.coinType) {
      _rwaSessionSymbolId = null;
      _isRwaSessionClosed = false;
      _rwaSession = null;
      _rwaSessionTimer?.cancel();
      _loadRwaSession();
    }
  }

  @override
  void dispose() {
    _rwaSessionTimer?.cancel();
    _rwaSessionRequest++;
    super.dispose();
  }

  /// RWA 顶部标签按币对 id 读取 session；切换交易对时丢弃旧响应并重启刷新。
  Future<void> _loadRwaSession() async {
    if (_coinType != MSXKlineMarketType.rwaFutures) {
      if (_isRwaSessionClosed && mounted) {
        setState(() => _isRwaSessionClosed = false);
      }
      _rwaSession = null;
      return;
    }
    final symbol = ref.read(futuresStateProvider(type: _coinType)).symbolM;
    final symbolId = symbol.id;
    if (symbolId <= 0) return;
    if (_rwaSessionSymbolId != symbolId) {
      _rwaSessionSymbolId = symbolId;
      _rwaSessionFlightSymbolId = null;
      _rwaSession = null;
      ref.read(rwaFuturesSessionClosedProvider(symbolId).notifier).state = false;
      if (_isRwaSessionClosed && mounted) {
        setState(() => _isRwaSessionClosed = false);
      } else {
        _isRwaSessionClosed = false;
      }
    }
    if (_rwaSessionFlightSymbolId == symbolId) return;
    _rwaSessionRefreshPending = false;
    _rwaSessionTimer?.cancel();
    final requestId = ++_rwaSessionRequest;
    _rwaSessionFlightSymbolId = symbolId;
    try {
      final session = await MSXFuturesRepository(type: _coinType)
          .rwaContractSession(symbolId: symbolId);
      if (!mounted ||
          requestId != _rwaSessionRequest ||
          _rwaSessionSymbolId != symbolId) {
        return;
      }
      final now = session?.now() ?? DateTime.now().toUtc();
      final closed = isRwaFuturesSessionClosed(session, now);
      // 校验请求版本和币对后才发布，让操作入口与顶部休市标签保持一致。
      ref.read(rwaFuturesSessionClosedProvider(symbolId).notifier).state = closed;
      final sessionWasMissing = _rwaSession == null && session != null;
      _rwaSession = session;
      if (_isRwaSessionClosed != closed || sessionWasMissing) {
        setState(() => _isRwaSessionClosed = closed);
      }
      final nextFetch = session == null
          ? DateTime.now().add(const Duration(seconds: 15))
          : nextRwaSpotSessionFetchAt(session, now).toLocal();
      final delay = nextFetch.difference(DateTime.now());
      _rwaSessionTimer = Timer(
        delay.isNegative ? const Duration(seconds: 15) : delay,
        _loadRwaSession,
      );
    } catch (error) {
      logger.e(
        'RWA futures session failed: symbolId=$symbolId ${error.runtimeType}',
      );
      if (!mounted || requestId != _rwaSessionRequest) return;
      _rwaSessionTimer = Timer(const Duration(seconds: 15), _loadRwaSession);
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

  DateTime _rwaSessionClock() =>
      _rwaSession?.now() ?? DateTime.now().toUtc();

  MSXMarketSessionSchedule? _rwaSessionSchedule() =>
      _rwaSession?.toSchedule();

  /// 停牌或 session 接口尚未返回时不高亮时段；其他情况按接口时间表定位。
  int? _rwaSessionCurrentIndex() {
    final data = _rwaSession;
    if (data == null || data.isHalted) return null;
    final window = currentRwaSpotSessionWindow(data, data.now());
    if (window == null) return -1;
    final index = data.sessions.indexOf(window);
    return index < 0 ? -1 : index;
  }

  MSXMarketSession? _rwaSessionStatusOverride() =>
      _rwaSession?.isHalted == true ? MSXMarketSession.nonTrading : null;

  // 顶部休市标签复用 K 线详情交互，并把最新的 RWA session 时间表传给弹窗。
  Widget _buildRwaClosedTag(BuildContext context) {
    return _buildRwaSessionTap(
      session: MSXMarketSession.closed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: context.cvColors().bgGray,
          borderRadius: BorderRadius.circular(MSXUIConstants.radius4),
        ),
        child: Text(
          context.l10n().market_session_status_closed,
          style: context.font12().copyWith(
            color: context.cvColors().textFirst,
            fontWeight: FontWeight.w400,
          ),
        ),
      ),
    );
  }

  // RWA 开市时保留涨跌幅样式，同时让它与休市标签进入同一交易时段弹窗。
  Widget _buildRwaChangeRate(
    BuildContext context,
    String value,
    Color color,
  ) {
    final child = Text(
      value,
      style: context.font12().copyWith(color: color, fontWeight: FontWeight.w600),
    );
    final data = _rwaSession;
    if (data == null) return child;
    return _buildRwaSessionTap(
      session: resolveRwaSpotSession(data, _rwaSessionClock()),
      child: child,
    );
  }

  Widget _buildRwaSessionTap({
    required MSXMarketSession session,
    required Widget child,
  }) {
    final data = _rwaSession!;
    return MSXMarketSessionTag(
      session: session,
      schedule: data.toSchedule(),
      clock: _rwaSessionClock,
      scheduleOf: _rwaSessionSchedule,
      currentIndexOf: _rwaSessionCurrentIndex,
      statusOverrideOf: _rwaSessionStatusOverride,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return _getHeadMarketWidget();
  }

  Widget _getHeadMarketWidget() {
    if (_coinType == MSXKlineMarketType.rwaFutures) {
      final symbolId = ref.watch(futuresStateProvider(type: _coinType)
          .select((value) => value.symbolM.id));
      ref.watch(rwaFuturesSessionClosedProvider(symbolId));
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
      crColor = context.cvColors().textFirst;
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
                onTap: () {
                  // 跳转到k线页面
                  MSXUserBehaviorTracker()
                      .trackButtonClick('K线跳转按钮点击', screenName: '合约主页面');
                  context.push(MSXRouterManifest.kLineMainPage(
                      type: _coinType, symbol: _futuresState.symbolM.symbol));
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
          // RWA 合约顶部沿用 RWA 现货的休市状态展示；其他合约继续显示 24h 涨跌幅。
          Container(
            margin: const EdgeInsets.only(top: 2),
            child: shouldShowRwaFuturesClosedTag(_coinType)
                ? (_isRwaSessionClosed
                    ? _buildRwaClosedTag(context)
                    : _buildRwaChangeRate(context, showCrValue, crColor))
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

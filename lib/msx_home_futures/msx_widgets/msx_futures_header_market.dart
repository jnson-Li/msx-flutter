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
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_widgets/msx_maxwidth_container.dart';

import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';

class MSXJCFuturesHeadMarketWidget extends ConsumerStatefulWidget {
  const MSXJCFuturesHeadMarketWidget({
    super.key,
    required this.coinType,
    required this.jcMiniKlinePosition,
    this.openFuturesDrawer,
    required this.onMiniKlineClick,
    this.miniKlineExpand = false,
    this.isShowPowerSubsidy = false,
  });

  final MSXKlineMarketType coinType;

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

class MSXJCFuturesHeadMarketWidgetState extends ConsumerState<MSXJCFuturesHeadMarketWidget> {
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
  // 缓存的交易对
  String? _cacheSymbol;
  late MSXJCMiniKlinePosition _jcMiniKlinePosition;
  bool _miniKlineExpand = false;

  void _initData() {
    _quotaServer = MSXFuturesQuotaRepo();
    // 查询是否包含本地缓存过的交易对
    // LocalDataStore().getString(keyFuturesSymbolName(_coinType)).then((value) {
    //   _cacheSymbol = value;
    // });
    final value = MSXMMKVUtil.getString(keyFuturesSymbolName(_coinType));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _cacheSymbol = value;
      }
    });
  }

  /// 获取交易对
  String _getSymbolText() {
    String res = _futuresState.symbolM.pair;
    if (res.isNullOrEmpty) {
      res = _cacheSymbol ?? "";
    }
    res = res.replaceAll("_", "").toUpperCase();
    return res;
  }

  @override
  void initState() {
    super.initState();
    _jcMiniKlinePosition = widget.jcMiniKlinePosition;
    _miniKlineExpand = widget.miniKlineExpand;
    _initData();
  }

  @override
  void didUpdateWidget(covariant MSXJCFuturesHeadMarketWidget oldWidget) {
    if (oldWidget.miniKlineExpand != widget.miniKlineExpand) {
      setState(() {
        _miniKlineExpand = widget.miniKlineExpand;
      });
    }
    if (oldWidget.jcMiniKlinePosition != widget.jcMiniKlinePosition) {
      setState(() {
        _jcMiniKlinePosition = widget.jcMiniKlinePosition;
      });
    }
    super.didUpdateWidget(oldWidget);
  }

  @override
  Widget build(BuildContext context) {
    return _getHeadMarketWidget();
  }

  Widget _getHeadMarketWidget() {
    final tickerM = ref.watch(futuresStateProvider(type: _coinType).select((v) => v.tickerM));
    final rate = tickerM.r.decimal * 100.decimal;
    var crValue = rate.formatString(digits: 2);
    //true:负数，false:正数
    bool flag = rate < 0.decimal;
    //显示文案
    String showCrValue = flag ? '$crValue%' : '+$crValue%';
    //文字颜色
    Color crColor = flag ? context.cvColors().negative : context.cvColors().positive;
    Color bgColor = flag ? context.cvColors().negativeA10 : context.cvColors().positiveA10;
    final typeText = _futuresState.symbolM.showType(context);
    //
    const double leftSpace = 4.67;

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
                  children: [
                    MSXMaxWidthContainer(
                      text: _getSymbolText(),
                      style: context.cvColors().textFirst.s18W600,
                      maxLines: 1,
                      maxWidth: kJCScreenUtil.screenWidth - 220,
                    ),
                    const SizedBox(
                      width: 4,
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      decoration: BoxDecoration(
                        color: context.cvColors().bgSecond,
                        borderRadius: BorderRadius.circular(2),
                      ),
                      child: Text(typeText, style: context.cvColors().textFirst.s10W400),
                    ),
                    const SizedBox(
                      width: MSXUIConstants.px_4,
                    ),
                    context.walletDropDownImage(height: 16,width: 16),
                    const SizedBox(
                      width: MSXUIConstants.px_8,
                    ),
                  ],
                ),
              ),
              // 有市场提示
              Consumer(
                builder: (context, ref, child) {
                  final config = ref.watch(
                      futuresStateProvider(type: _coinType).select((v) => v.marketTipsConfig));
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
                          positiveText: isMore ? context.l10n().learn_more : context.l10n().confirm,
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
                          context.asset(MsximageAsset.assetSvgMsxIconsCommonWarningIcon, noDark: true),
                          width: 16,
                          height: 16,
                          colorFilter:
                              ColorFilter.mode(context.cvColors().iconFillColor, BlendMode.srcIn),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const Spacer(),
              Visibility(
                visible: _jcMiniKlinePosition == MSXJCMiniKlinePosition.top,
                child: InkWell(
                  onTap: () {
                    _miniKlineExpand = !_miniKlineExpand;
                    widget.onMiniKlineClick.call(_miniKlineExpand);
                    setState(() {});
                  },
                  child: _getSvgPicture(MsximageAsset.assetSvgMsxFuturesTradeMiniKlineTopIcon,
                      color: _miniKlineExpand
                          ? context.cvColors().main
                          : context.cvColors().textThird),
                ),
              ),
              InkWell(
                onTap: () {
                  // 跳转到k线页面
                  MSXUserBehaviorTracker().trackButtonClick('K线跳转按钮点击', screenName: '合约主页面');
                  context.push(MSXRouterManifest.kLineMainPage(
                      type: _coinType, symbol: _futuresState.symbolM.symbol));
                },
                child: Container(
                  margin: const EdgeInsets.only(
                    left: 12,
                  ),
                  child: _getSvgPicture(
                      context.asset(MsximageAsset.assetSvgMsxSpotToKlineIcon, noDark: true)),
                ),
              ),
              InkWell(
                onTap: () {
                  // 跳转到k线页面
                  MSXUserBehaviorTracker().trackButtonClick('更多按钮点击', screenName: '合约主页面');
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
                  margin: const EdgeInsets.only(left: MSXUIConstants.px_12, right: MSXUIConstants.px_16),
                  child:
                      _getSvgPicture(context.asset(MsximageAsset.assetSvgMsxSpotMoreIcon, noDark: true)),
                ),
              )
            ],
          ),
          // 涨跌幅
          Container(
            margin: const EdgeInsets.only(top: 2),
            child: Text(
              showCrValue,
              style: context.font12().copyWith(color: crColor, fontWeight: FontWeight.w600),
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
      colorFilter: ColorFilter.mode(color ?? context.cvColors().textThird, BlendMode.srcATop),
    );
  }

  /// 更多点击了
  void moreWidgetOnTap(MSXJCFuturesMoreType moreType) {
    if (moreType == MSXJCFuturesMoreType.transfer) {
      // 划转
      pushToTransferWithCoinType(coinType: _coinType, symbolM: _futuresState.symbolM);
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
          validIsOpenFutures(context, _futuresState.symbolM, coinType: _coinType);
          return;
        }
      }
      // openFuturesSettings(_coinType);
      final params = {'coinType': _coinType.value};
      context
          .push(Uri(path: MSXRouterManifest.futuresSettingsPath, queryParameters: params).toString());
    } else if (moreType == MSXJCFuturesMoreType.calculator) {
      // 计算器
      // openCalculator(_coinType, _futuresState.symbolM.symbol);
      final params = {'coinType': _coinType.value};
      context.push(
          Uri(path: MSXRouterManifest.futuresCalculatorPath, queryParameters: params).toString());
    } else if (moreType == MSXJCFuturesMoreType.futuresInfo) {
      // 合约信息
      // openFuturesInfo(_coinType, _futuresState.symbolM.symbol); // 原生
      context.push(
          MSXJCFuturesRouters.inforsPage(coinType: _coinType, symbol: _futuresState.symbolM.symbol));
      // context.push(MSXRouterManifest.futuresInformationPage); // 之前写的需要删除
    } else if (moreType == MSXJCFuturesMoreType.futuresFee) {
      // 合约费率
      String feeRateUrl = MSXAppInfoManager().getBaseH5("rate");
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
      String powerSubsidyUrl = MSXAppInfoManager().getBaseH5(MSXCommonlH5Url.powerSubsidyUrl);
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
        .setOptional(_futuresState.symbolM.symbol, type: 0, marketType: _coinType)
        .then((value) {
      _getOptionalList();
      eventBus.fire(MSXCollectEvent(page: 'futureList'));
      XCMToast.success(context.l10n().collect_success);
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  /// 移除收藏
  void _removeFavorite() {
    _quotaServer!
        .setOptional(_futuresState.symbolM.symbol, type: 1, marketType: _coinType)
        .then((value) {
      _getOptionalList();
      eventBus.fire(MSXCollectEvent(page: 'futureList'));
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
      _quotaServer!.getOptionalList().then((value) {
        final optionalSymbols = value?.map((e) => e.symbol ?? '').toList() ?? [];
        _stateNotifier.updateOptionalList(optionalSymbols);
      });
    }
  }
}

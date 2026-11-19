import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_etf_market_config_repository.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_trade_model.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_spot_symbol_selection.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_session.dart';
import 'package:msx/msx_widgets/msx_rwa_trade_header_status.dart';

/// 交易页顶部 K 线入口的详情类型。RWA 现货进入 stock 详情，币币和杠杆沿用原类型。
MSXKlineMarketType msxSpotHeadKlineType({
  required MSXBizType bizType,
  MSXKlineMarketType? override,
}) {
  if (override != null) {
    return override;
  }
  return bizType == MSXBizType.spot
      ? MSXKlineMarketType.spot
      : MSXKlineMarketType.margin;
}

///现货交易页面顶部的市场，导航按钮的显示组件
class MSXSpotHeadMarketWidget extends StatefulWidget {
  const MSXSpotHeadMarketWidget({
    super.key,
    this.symbolConfig,
    this.tradeRiskWaringItem,
    required this.bizType,
    this.product = MSXSpotProduct.spot,
    this.ratio,
    this.spotTicker24h,
    required this.openSpotDrawer,
    required this.callback,
    required this.index,
    required this.jcMiniKlinePosition,
    required this.onMiniKlineClick,
    this.miniKlineExpand = false,
    this.rwaSession,
    this.rwaSessionOf,
    this.rwaSessionLoading = false,
    this.klineMarketType,
  });

  final ValueChanged<Pair<MSXBizType, int>> openSpotDrawer;

  //该组件是现货还是杠杆：SPOT:现货，LEVER:杠杆
  final MSXBizType bizType;
  final MSXSpotProduct product;

  final int index;

  //当前市场
  final MSXSpotMarketConfig? symbolConfig;

  //风险提示数据类
  final MSXTradeRiskWaringItem? tradeRiskWaringItem;

  //杠杆市场的杠杆倍数
  final int? ratio;

  //当前市场的24h涨跌幅
  final MSXTickerModel? spotTicker24h;

  final VoidCallback callback;
  final Function(bool expand) onMiniKlineClick;
  final bool miniKlineExpand;
  final MSXRwaSpotSession? rwaSession;
  final MSXRwaSpotSession? Function()? rwaSessionOf;
  final bool rwaSessionLoading;

  /// 顶部 K 线入口的详情类型。RWA 现货传 stock，币币沿用 bizType。
  final MSXKlineMarketType? klineMarketType;
  final MSXJCMiniKlinePosition jcMiniKlinePosition;

  @override
  State<StatefulWidget> createState() {
    return MSXSpotHeadMarketWidgetState();
  }
}

class MSXSpotHeadMarketWidgetState extends State<MSXSpotHeadMarketWidget> {
  MSXJCMiniKlinePosition get _jcMiniKlinePosition => widget.jcMiniKlinePosition;
  bool get _miniKlineExpand => widget.miniKlineExpand;

  // RWA 与合约对齐：真实配置未就绪时显示占位，配置到达后再展示交易对名称。
  // 使用页面一致的可用配置判定，避免不完整配置短暂显示成 BTC 或残缺币对。
  String get _symbolText {
    final config = widget.symbolConfig;
    if (widget.product == MSXSpotProduct.rwa && !isUsableSpotSymbol(config)) {
      return '--';
    }
    if (config?.displayName?.isNotEmpty == true) {
      return config!.displayName!;
    }
    return config?.symbol?.replaceAll('_', '/').toUpperCase() ?? 'BTC/USDT';
  }

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return _getHeadMarketWidget(context);
  }

  Widget _getHeadMarketWidget(BuildContext context) {
    bool urlIsEmpty = widget.tradeRiskWaringItem?.link.isNullOrEmpty == true;

    final rawChangeRate = widget.spotTicker24h?.changeRate;
    final hasChangeRate = rawChangeRate?.isNotEmpty == true;
    final crValue = hasChangeRate ? widget.spotTicker24h!.getCrValue() : null;
    bool flag = crValue?.contains('-') == true; //true:负数，false:正数

    // 行情尚未返回时显示占位符，避免将未初始化状态误显示为真实的 0%。
    final String showCrValue = crValue == null
        ? '--'
        : flag
            ? '$crValue%'
            : '+$crValue%'; //显示文案
    Color crColor =
        flag ? context.cvColors().negative : context.cvColors().positive; //文字颜色
    Color bgColor = flag
        ? context.cvColors().negativeA10
        : context.cvColors().positiveA10; //背景色

    var etfConfig = MSXEtfMarketConfigRepository()
        .getEtfMarketConfig(symbol: widget.symbolConfig?.symbol ?? '');
    return Padding(
      padding: const EdgeInsets.only(top: 10, left: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              //左侧市场名称以其图表
              InkWell(
                onTap: () {
                  widget.openSpotDrawer
                      .call(Pair(widget.bizType, widget.index));
                  // Scaffold.of(context).openDrawer();
                },
                child: Row(
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(
                          maxWidth: kJCScreenUtil.screenWidth - 220),
                      child: AutoSizeText(
                        _symbolText,
                        style: context.cvColors().textFirst.s18W600,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(
                      width: MSXUIConstants.px_4,
                    ),
                    context.walletDropDownImage(height: 16, width: 16)
                  ],
                ),
              ),
              //风险提示的小感叹号图标
              Offstage(
                offstage: widget.tradeRiskWaringItem == null ||
                    widget.tradeRiskWaringItem?.tipsType == 2 ||
                    widget.bizType == MSXBizType.lever,
                child: InkWell(
                    onTap: () {
                      showBasicDialog(
                          title: context.l10n().risk_warning,
                          //风险提示
                          content: widget.tradeRiskWaringItem?.content,
                          negativeText:
                              urlIsEmpty ? null : context.l10n().confirm,
                          //确认
                          positiveText: urlIsEmpty
                              ? context.l10n().confirm
                              : context.l10n().learn_more,
                          positiveOnPressed: urlIsEmpty
                              ? () {
                                  Navigator.of(context).pop();
                                }
                              : () {
                                  Navigator.of(context).pop();
                                  widget.tradeRiskWaringItem?.link?.let((self) {
                                    // context.pushWebPage(self);
                                    pushToWebView(url: self);
                                  });
                                },
                          context: context);
                    },
                    child: Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: SvgPicture.asset(
                          context.asset(
                              MsximageAsset.assetSvgMsxIconsCommonWarningIcon,
                              noDark: true),
                          width: 16,
                          height: 16,
                          colorFilter: ColorFilter.mode(
                              context.cvColors().iconFillColor,
                              BlendMode.srcIn),
                        ))),
              ),
              // Visibility(
              //     visible: widget.bizType == MSXBizType.spot && etfConfig != null,
              //     child: Container(
              //       margin: const EdgeInsets.only(left: 5),
              //       padding:
              //           const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
              //       decoration: BoxDecoration(
              //           color: etfConfig?.direction == MSXLongShortDirection.LONG
              //               ? context.cvColors().positiveA10
              //               : context.cvColors().negativeA10,
              //           borderRadius: BorderRadius.circular(3)),
              //       child: Text(
              //         '${etfConfig?.maxLeverage ?? ''}X',
              //         style: context.font12().copyWith(
              //             color: etfConfig?.direction == MSXLongShortDirection.LONG
              //                 ? context.cvColors().positive
              //                 : context.cvColors().negative),
              //       ),
              //     )),
              //杠杆倍数
              // Offstage(
              //   offstage: widget.bizType == MSXBizType.spot,
              //   child: Container(
              //     margin: const EdgeInsets.only(left: 5),
              //     padding:
              //         const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
              //     decoration: BoxDecoration(
              //         color: context.cvColors().mainA10,
              //         borderRadius: BorderRadius.circular(3)),
              //     child: Text(
              //       '${widget.ratio ?? 0}X',
              //       style:
              //           context.h5().copyWith(color: context.cvColors().main),
              //     ),
              //   ),
              // ),
              // //涨跌幅
              // Container(
              //   margin: const EdgeInsets.only(left: 5),
              //   padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
              //   decoration: BoxDecoration(
              //       color: bgColor,
              //       borderRadius: BorderRadius.circular(MSXUIConstants.px_2)),
              //   child: Text(
              //     showCrValue, // ws不停的变动的
              //     style: context.font11().copyWith(color: crColor),
              //   ),
              // ),
              Expanded(child: Container()),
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
                          ? context.cvColors().textBrand
                          : context.cvColors().textFirst),
                ),
              ),
              InkWell(
                key: const ValueKey('trade-full-kline-link'),
                onTap: !isUsableSpotSymbol(widget.symbolConfig) ? null : () {
                  // 与 RWA 标题占位使用相同配置边界；旧闭包也不能传空交易对。
                  final config = widget.symbolConfig;
                  if (!isUsableSpotSymbol(config)) return;
                  context.push(
                      MSXRouterManifest.kLineMainPage(
                          type: msxSpotHeadKlineType(
                            bizType: widget.bizType,
                            override: widget.klineMarketType,
                          ),
                          symbol: config!.symbol!));
                  //todo 暂时去掉部分埋点
                  // FirebaseAnalyticsUtil.logEvent(
                  //     FireBaseEnum.APP_Trade_Kline_click);
                  // FirebaseAnalyticsUtil.logViewItem(currency: widget.symbolConfig?.symbol ?? "", position: FireBaseEventEnum.trade_spot.name);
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
                    widget.callback();
                  },
                  child: Container(
                    margin: const EdgeInsets.only(left: 12, right: 16),
                    child: _getSvgPicture(context.asset(
                        MsximageAsset.assetSvgMsxSpotMoreIcon,
                        noDark: true)),
                  ))
            ],
          ),
          // RWA 现货展示时段与涨跌幅；其它现货和杠杆仍只显示原来的涨跌幅。
          Container(
            margin: const EdgeInsets.only(top: 2),
            child: widget.product == MSXSpotProduct.rwa
                ? MSXRwaTradeHeaderStatus(
                    session: widget.rwaSession,
                    sessionOf: widget.rwaSessionOf,
                    loading: widget.rwaSessionLoading,
                    useServerState: true,
                    changeRate: showCrValue,
                    changeColor:
                        Decimal.tryParse(rawChangeRate ?? '') == Decimal.zero
                            ? context.cvColors().textSecond
                            : crColor,
                  )
                : Text(showCrValue,
                    style: context.font12().semiBold().copyWith(color: crColor)),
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
          color ?? context.cvColors().textFirst, BlendMode.srcATop),
    );
  }
}

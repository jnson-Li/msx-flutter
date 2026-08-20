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

///现货交易页面顶部的市场，导航按钮的显示组件
class MSXSpotHeadMarketWidget extends StatefulWidget {
  const MSXSpotHeadMarketWidget({
    super.key,
    this.symbolConfig,
    this.tradeRiskWaringItem,
    required this.bizType,
    this.ratio,
    this.spotTicker24h,
    required this.openSpotDrawer,
    required this.callback,
    required this.index,
    required this.jcMiniKlinePosition,
    required this.onMiniKlineClick,
    this.miniKlineExpand = false,
  });

  final ValueChanged<Pair<MSXBizType, int>> openSpotDrawer;

  //该组件是现货还是杠杆：SPOT:现货，LEVER:杠杆
  final MSXBizType bizType;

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
  final MSXJCMiniKlinePosition jcMiniKlinePosition;

  @override
  State<StatefulWidget> createState() {
    return MSXSpotHeadMarketWidgetState();
  }
}

class MSXSpotHeadMarketWidgetState extends State<MSXSpotHeadMarketWidget> {
  late MSXJCMiniKlinePosition _jcMiniKlinePosition;
  bool _miniKlineExpand = false;

  @override
  void initState() {
    super.initState();
    _jcMiniKlinePosition = widget.jcMiniKlinePosition;
    _miniKlineExpand = widget.miniKlineExpand;
  }

  @override
  void didUpdateWidget(covariant MSXSpotHeadMarketWidget oldWidget) {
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
    return _getHeadMarketWidget(context);
  }

  Widget _getHeadMarketWidget(BuildContext context) {
    bool urlIsEmpty = widget.tradeRiskWaringItem?.link.isNullOrEmpty == true;

    var crValue = widget.spotTicker24h?.getCrValue() ?? '0.00';
    bool flag = crValue.contains('-'); //true:负数，false:正数

    String showCrValue = flag ? '$crValue%' : '+$crValue%'; //显示文案
    Color crColor = flag ? context.cvColors().negative : context.cvColors().positive; //文字颜色
    Color bgColor = flag ? context.cvColors().negativeA10 : context.cvColors().positiveA10; //背景色

    var etfConfig =
        MSXEtfMarketConfigRepository().getEtfMarketConfig(symbol: widget.symbolConfig?.symbol ?? '');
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
                  widget.openSpotDrawer.call(Pair(widget.bizType, widget.index));
                  // Scaffold.of(context).openDrawer();
                },
                child: Row(
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: kJCScreenUtil.screenWidth - 220),
                      child: AutoSizeText(
                        widget.symbolConfig?.displayName ?? '',
                        style: context.cvColors().textFirst.s18W600,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(
                      width: MSXUIConstants.px_4,
                    ),
                   context.walletDropDownImage(height: 16,width: 16)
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
                          negativeText: urlIsEmpty ? null : context.l10n().confirm,
                          //确认
                          positiveText:
                              urlIsEmpty ? context.l10n().confirm : context.l10n().learn_more,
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
                          context.asset(MsximageAsset.assetSvgMsxIconsCommonWarningIcon, noDark: true),
                          width: 16,
                          height: 16,
                          colorFilter:
                              ColorFilter.mode(context.cvColors().iconFillColor, BlendMode.srcIn),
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
                  //跳转到k线页面
                  widget.symbolConfig?.symbol?.let((self) => context.push(
                      MSXRouterManifest.kLineMainPage(
                          type: widget.bizType == MSXBizType.spot
                              ? MSXKlineMarketType.spot
                              : MSXKlineMarketType.margin,
                          symbol: self)));
                  //todo 暂时去掉部分埋点
                  // FirebaseAnalyticsUtil.logEvent(
                  //     FireBaseEnum.APP_Trade_Kline_click);
                  // FirebaseAnalyticsUtil.logViewItem(currency: widget.symbolConfig?.symbol ?? "", position: FireBaseEventEnum.trade_spot.name);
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
                    widget.callback();
                  },
                  child: Container(
                    margin: const EdgeInsets.only(left: 12, right: 16),
                    child: _getSvgPicture(
                        context.asset(MsximageAsset.assetSvgMsxSpotMoreIcon, noDark: true)),
                  ))
            ],
          ),
          //涨跌幅
          Container(
            margin: const EdgeInsets.only(top: 2),
            child: Text(
              showCrValue, // ws不停的变动的
              style: context.font12().semiBold().copyWith(color: crColor),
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
}

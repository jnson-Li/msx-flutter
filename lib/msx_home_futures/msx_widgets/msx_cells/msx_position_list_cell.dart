import 'package:msx/msx_common/msx_exact_money.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_margin_format.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_dialog/msx_position_tpsl_setting_dialog.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_extension/msx_iterable_ext.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_mxc_custom_dialogs.dart';

import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_top_title_bottom_value.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_lever_model_provider.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_provider_stopPL_state.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_adjust_lever_dialog.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_settings_form_widget.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_share.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_models/msx_futures_coin_adl_model.dart';
import 'package:msx/msx_home_futures/msx_models/msx_futures_share_model.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_enum/msx_futures_share_enum.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dialogs/msx_entry_price_dialog_widget.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_adjust_margin_dialog.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_close_pop_widget.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_reveres_dialog.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_rwa_futures_action_guard.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_follow_up_submission_guard.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_home_futures/msx_position_profit_precision.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dialogs/msx_select_price_benchmark_widget.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_position_status_widget.dart';

class MSXJCPositionListCell extends ConsumerStatefulWidget {
  const MSXJCPositionListCell({
    super.key,
    required this.coinType,
    required this.positionModel,
    this.displayMarket,
    this.ambiguousSymbol = false,
    required this.symbolChangeCallBack,
    required this.closeMarketAllBlock,
    required this.backHandOrderBlock,
    required this.submissionGuard,
    required this.closePositionCallback,
    required this.dealPosition,
  });

  // 币种
  final MSXKlineMarketType coinType;
  final MSXKlineMarketType? displayMarket;
  final bool ambiguousSymbol;

  // 持仓数据模型
  final MSXFuturesPositionModel positionModel;

  // 点击了列表的交易对
  final Function(String) symbolChangeCallBack;

  // 市价全平
  final Future<void> Function(MSXFuturesPositionModel) closeMarketAllBlock;
  final MSXFuturesFollowUpSubmissionGuard submissionGuard;

  // 平仓回调
  final Function(MSXFuturesPositionModel) closePositionCallback;

  final Function dealPosition;

  // 反手下单
  final Future<void> Function(MSXFuturesPositionModel) backHandOrderBlock;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCPositionListCellState();
  }
}

class MSX_JCPositionListCellState extends ConsumerState<MSXJCPositionListCell> {
  final _positionDialog = MSXFuturesFollowUpSubmissionGuard();
  // 订单类型
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  MSXKlineMarketType get _displayMarket => widget.displayMarket ?? _coinType;

  // 持仓数据模型
  MSXFuturesPositionModel get _positionModel {
    return widget.positionModel;
  }

  // 当前订单的交易对模型
  MSXFuturesSymbolModel? _symbolM;

  // 计算公式
  MSXFuturesPositionMath? _positionMath;

  @override
  void initState() {
    _initData();
    super.initState();
  }

  @override
  void didUpdateWidget(covariant MSXJCPositionListCell oldWidget) {
    super.didUpdateWidget(oldWidget);
    _initData();
  }

  void _initData() {
    _symbolM = MSXFuturesDataCenter.getSymbolModel(
        coinType: _coinType, symbol: _positionModel.symbol);
    _positionMath = MSXFuturesPositionMath(
        coinType: _displayMarket, position: _positionModel, symbolM: _symbolM);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
        padding: const EdgeInsets.only(left: 16, right: 16),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: context.cvColors().inputBackground,
            ),
          ),
        ),
        child: Column(
          children: [
            //  Cell头部的视图
            _cellTopheaderView(),
            // 第一行数据
            _cellDataFirstRow(),
            // 第二行数据
            _cellDataSecondRow(),
            // 第三行数据
            _cellDataThirdRow(),
            // 第四行数据
            _cellDataFourthRow(),
            // 止盈止损、平仓和反手操作
            _cellDataButtons(),
          ],
        ));
  }

  // Cell头部的视图
  Widget _cellTopheaderView() {
    //
    final Color bgColor;
    if (_positionModel.positionSide == "LONG") {
      bgColor = context.cvColors().positive;
    } else if (_positionModel.positionSide == "SHORT") {
      bgColor = context.cvColors().negative;
    } else {
      bgColor = context.cvColors().textFirst;
    }
    // 多 空
    final positionSideType = _positionModel.positionSide == "LONG"
        ? context.l10n().futures_position_long
        : context.l10n().futures_position_short;
    // BTCUSDT
    final title = _positionModel.symbol.toUpperCase().replaceAll("_", "");
    // 永续
    final positionContractType = _positionModel.contractType.trim().toUpperCase();
    final isPerpetual = positionContractType == 'PERPETUAL' ||
        (positionContractType != 'DELIVERY' &&
            _symbolM?.contractType.toUpperCase() == 'PERPETUAL');
    final contractTypeDec = isPerpetual
        ? context.l10n().futures_perpetual
        : context.l10n().futures_delivery;
    // 全仓 26X
    String contractTypeTitle = _positionModel.positionType == "ISOLATED"
        ? context.l10n().futures_isolated
        : context.l10n().full_warehouse;

    /// 是不是体验金账户
    final welfareAccount = _positionModel.welfareAccount;

    return Container(
      alignment: Alignment.center,
      margin: const EdgeInsets.only(top: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: () {
                  widget.symbolChangeCallBack(_positionModel.symbol);
                },
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      textAlign: TextAlign.left,
                      style: context.cvColors().textFirst.s16W600,
                    ),
                    Container(
                      // decoration: BoxDecoration(
                      //   color: context.cvColors().bgSecond,
                      //   borderRadius: BorderRadius.circular(4),
                      // ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 2),
                      child: Text(
                        contractTypeDec,
                        textAlign: TextAlign.left,
                        style: context.cvColors().textFirst.s16W600,
                      ),
                    ),
                    const SizedBox(
                      width: 4,
                    ),
                    SvgPicture.asset(
                      context.asset(
                          MsximageAsset.assetSvgMsxIconsCommonArrowRight,
                          noDark: true),
                      width: 16,
                      height: 16,
                      colorFilter: ColorFilter.mode(
                          context.cvColors().textThird, BlendMode.srcIn),
                    )
                  ],
                ),
              ),
              const SizedBox(
                height: 8,
              ),
              Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: bgColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    alignment: Alignment.center,
                    child: Text(
                      positionSideType,
                      style: bgColor.s10W500,
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.only(left: 4),
                    decoration: BoxDecoration(
                      color: context.cvColors().bgSecond,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    alignment: Alignment.center,
                    child: Text(
                      contractTypeTitle,
                      textAlign: TextAlign.left,
                      style: context.cvColors().textFirst.s10W500,
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      if (welfareAccount) {
                        return;
                      }
                      MSXUserBehaviorTracker().trackButtonClick('合约仓位修改杠杆按钮点击',
                          screenName: '合约主页面',
                          extraData: {
                            'symbol': _positionModel.symbol,
                            'leverage': _positionModel.leverage,
                            'positionSide': _positionModel.positionSide,
                          });
                      MSXUserBehaviorTracker()
                          .trackPageView('合约仓位切换杠杆弹框', isDialog: true);
                      showFuturesAdjustLeverDialog(context,
                          dialog: MSXFuturesAdjustLeverDialog(
                            coinType: _coinType,
                            snapshotMarket: _displayMarket,
                            longShortType: _positionModel.longShortType,
                            symbolM: MSXFuturesDataCenter.getSymbolModel(
                                coinType: _coinType,
                                symbol: _positionModel.symbol),
                            positionM: _positionModel,
                            isShowMarginType:
                                ref.read(leverModelProvider(_coinType)).isSimpleMode ==
                                    false,
                          ));
                    },
                    child: Container(
                      margin: const EdgeInsets.only(left: 4),
                      decoration: BoxDecoration(
                        color: context.cvColors().bgSecond,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 2),
                      alignment: Alignment.center,
                      child: Row(
                        children: [
                          Text(
                            '${_positionModel.leverage}X',
                            textAlign: TextAlign.left,
                            style: context.cvColors().textFirst.s10W500,
                          ),
                          Visibility(
                            visible: !welfareAccount,
                            child: const SizedBox(
                              width: 4,
                            ),
                          ),
                          Visibility(
                            visible: !welfareAccount,
                            // 杠杆编辑入口使用线性编辑图标；第三方支付资源带圆形底，不适合此处。
                            child: SvgPicture.asset(
                              ImagesIconAsset.assetSvgEditSimpleLine,
                              width: 10,
                              height: 10,
                              colorFilter: ColorFilter.mode(
                                  context.cvColors().textFirst,
                                  BlendMode.srcATop),
                            ),
                          )
                        ],
                      ),
                    ),
                  ),
                  _adlWidget(),
                  const SizedBox(
                    width: 4,
                  ),
                  welfareAccount
                      ? Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(4),
                            color: context.cvColors().orangeA15,
                          ),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 2),
                          alignment: Alignment.center,
                          child: Text(
                            context.l10n().bonuses,
                            style: context.cvColors().orange.s10W500,
                          ),
                        )
                      : const SizedBox(),
                ],
              ),
            ],
          ),
          InkWell(
            onTap: () {
              // 分享
              _cellRightShareBtnClick(
                positionModel: _positionModel,
              );
            },
            child: SvgPicture.asset(
              context.asset(
                  MsximageAsset.assetSvgMsxFuturesFuturePositionShareIcon,
                  noDark: true),
              width: 20,
              height: 20,
              colorFilter: ColorFilter.mode(
                  context.cvColors().textThird, BlendMode.srcATop),
            ).paddingOnly(left: 10, bottom: 10),
          ),
        ],
      ),
    );
  }

  // ADL亮灯
  Widget _adlWidget() {
    return Consumer(
      builder: (context, ref, child) {
        // ADL信息（自动减仓）
        final adls = ref.watch(futuresStateProvider(type: _displayMarket)
            .select((value) => value.positionAdlList));
        // 持仓状态
        MSXJCFuturesCoinAdlModel? adlModel =
            adls.firstWhereOrNull((e) =>
              e.symbol.toLowerCase() == _positionModel.symbol.toLowerCase() &&
              e.welfareAccount == _positionModel.welfareAccount &&
              (e.assetType == null ? !widget.ambiguousSymbol : e.assetType == _coinType.accountAssetType));
        //
        int adl = 0;
        if (adlModel != null) {
          adl = _positionModel.positionSide == "LONG"
              ? adlModel.longQuantile
              : adlModel.shortQuantile;
        }
        return Container(
          height: 14,
          width: 18,
          alignment: Alignment.center,
          margin: const EdgeInsets.only(
            left: 4,
          ),
          child: MSXJCFuturesPositionStatusView(adl: adl),
        );
      },
    );
  }

  // 第一行数据
  Widget _cellDataFirstRow() {
    return Consumer(
      builder: (context, ref, child) {
        // 按价格基准仅监听当前持仓的价格，避免其他交易对或无关价格更新触发重算。
        // 最新价监听与盈亏计算、盘口同源；成交更新即重算收益额和收益率。
        final priceType = ref.watch(priceTypeProvider);
        final symbol = _positionModel.symbol;
        ref.watch(futuresStateProvider(type: _coinType).select((state) {
          switch (priceType) {
            case MSXJCCoinSelectedPrice.NEW:
              return state.latestTradeOrTickerPriceFor(symbol);
            case MSXJCCoinSelectedPrice.MARK:
              return state.markPriceFor(symbol)?.p;
            case MSXJCCoinSelectedPrice.INDEX:
              return state.indexPriceFor(symbol)?.p;
          }
        }));

        /// 持仓收益额
        final futuresPnl = context.l10n().futures_position_profit_amount;

        /// 收益率
        final futuresRoi = context.l10n().futures_roi;

        /// 收益额只需要考虑自己的仓位
        final pnl = msxMoneyDecimal(_positionMath!.mathFloatProfit(isMathOwn: true));
        final floatRealised = pnl ?? Decimal.zero;

        /// 收益额和收益率使用交易区颜色；为零时回退到默认文字颜色。
        Color valueColor(Decimal value) {
          if (value > Decimal.zero) return context.cvColors().positive;
          if (value < Decimal.zero) return context.cvColors().negative;
          return context.cvColors().textFirst;
        }

        final pnlValueColor = valueColor(floatRealised);

        ///
        var value = "--";
        final profitPrecision = futuresPositionProfitPrecision(
          market: _coinType,
          quotePrecision: _symbolM!.quoteCoinDisplayPrecision,
          basePrecision: _symbolM!.baseCoinDisplayPrecision,
        );
        if (profitPrecision != null && pnl != null) {
          value = floatRealised
              .toString()
              .toDecimalString(
                  minDigits: profitPrecision, scale: profitPrecision)!;
        }

        /// 收益率使用同一收益额计算结果，并在正数前补充加号。
        final rateText = pnl == null ? null : msxMoneyRatioFixed(
            (floatRealised * Decimal.fromInt(100)).toString(),
            _positionModel.isolatedMargin);
        final rate = msxMoneyDecimal(rateText);
        final roiPrefix = rate != null && rate > Decimal.zero ? '+' : '';
        final futuresRoiValue = rateText == null ? '--' : '$roiPrefix$rateText%';
        final roiValueColor = valueColor(rate ?? Decimal.zero);
        final pnlPrefix = floatRealised > Decimal.zero ? '+' : '';
        return Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              /// 持仓收益额
              Flexible(
                child: MSXJCTopTitleBottomValue(
                    title: "$futuresPnl(${_symbolM!.buySymble})",
                    value: "$pnlPrefix$value",
                    width: null,
                    valueStyle: pnlValueColor.s16W600,
                    titleCallBack: () {
                      _showCoinSelectedPrice();
                    }),
              ),
              const SizedBox(
                width: 20,
              ),
              MSXJCTopTitleBottomValue(
                  title: futuresRoi,
                  value: futuresRoiValue,
                  alignment: Alignment.centerRight,
                  valueStyle: roiValueColor.s16W600),
            ],
          ),
        );
      },
    );
  }

  // 持仓数量、保证金及保证金比率：与收益行保持 8px 间距。
  Widget _cellDataSecondRow() {
    /// 持仓量
    final futuresSize = context.l10n().futures_position_size_label;

    /// 单位
    final unitText = _displayMarket.amountsUnit(ref: ref, symbolModel: _symbolM);

    /// 保证金
    final futuresMargin = context.l10n().futures_margin;

    /// 单位类型
    final unitType = ref.read(futuresStateProvider(type: _displayMarket)).unitType;

    /// 持仓数量, 张转为对应单位的数量
    final market = MSXFuturesDataCenter.positionQuoteMarket(_coinType, _positionModel);
    final symbol = _symbolM!.symbol;
    final priceType = ref.watch(priceTypeProvider);
    final price = market == null ? '' :
        ref.watch(futuresStateProvider(type: market).select((state) {
          switch (priceType) {
            case MSXJCCoinSelectedPrice.NEW:
              return state.latestTradeOrTickerPriceFor(symbol);
            case MSXJCCoinSelectedPrice.MARK:
              return state.markPriceFor(symbol)?.p ?? '';
            case MSXJCCoinSelectedPrice.INDEX:
              return state.indexPriceFor(symbol)?.p ?? '';
          }
        }));
    final amount = MSXUnitConverter.getShowDecimalAmounts(
      unitType: unitType,
      isUBased: _coinType.isUBased,
      zhang: _positionModel.positionSize.decimal,
      par: _symbolM!.tradeContractSize,
      price: price,
      lever: _positionModel.leverage,
    );

    final maxF = MSXFuturesDataCenter.getCountPrecision(
        coinType: _displayMarket, symbolM: _symbolM!);
    final futuresSizeValue = amount.quantityFormat(digits: maxF);

    /// 保证金的单位
    final marginTitleUnit = _symbolM!.coinUnit;

    ///
    final marginValue = _positionModel.isolatedMargin.decimal.formatString(
        digits: _symbolM!.coinPrecision, mode: MSXRoundingMode.ceil);

    /// 是否显示添加的图标
    bool isShowAdd = false;
    if (_positionModel.positionType == "ISOLATED" &&
        _positionModel.welfareAccount == false) {
      isShowAdd = true;
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: MSXJCTopTitleBottomValue(
                title: "$futuresSize($unitText)",
                value: futuresSizeValue,
                titleStyle: context.cvColors().textSecond.s10W400,
                valueStyle: context.cvColors().textFirst.s14W400),
          ),
          const SizedBox(width: 24),
          Expanded(
            child: MSXJCTopTitleBottomValue(
                title: "$futuresMargin($marginTitleUnit)",
                value: marginValue,
                titleStyle: context.cvColors().textSecond.s10W400,
                valueStyle: context.cvColors().textFirst.s14W400,
                alignment: Alignment.centerLeft,
                isShowAdd: isShowAdd,
                addBtnCallBack: () {
                  /// 调整保证金
                  MSXUserBehaviorTracker().trackButtonClick('合约逐仓仓位调整保证金按钮点击事件',
                      screenName: '合约仓位',
                      extraData: {
                        'symbol': _positionModel.symbol,
                        'leverage': _positionModel.leverage,
                        'positionSide': _positionModel.positionSide,
                        'positionType': _positionModel.positionType,
                      });
                  showAdjustMarginBottomSheet(context,
                      coinType: _coinType,
                      positionModel: _positionModel,
                      symbolM: _symbolM!);
                }),
          ),

          /// 保证金率
          Expanded(child: _marginRatePosList()),
        ],
      ),
    );
  }

  // 保证金率单独更新
  Widget _marginRatePosList() {
    return Consumer(
      builder: (context, ref, child) {
        _watchRiskQuotes(ref);

        /// 保证金比率：与说明弹窗、跟单持仓共用文案，区别于风险档位的维持保证金率。
        final marginRatePoslist =
            context.l10n().futures_margin_rate_posList;

        /// 保证金率值
        final marginRatePosListValue =
            formatFuturesRiskRate(_positionMath!.mathMarginsRate(exact: true));
        return MSXJCTopTitleBottomValue(
            title: marginRatePoslist,
            value: marginRatePosListValue,
            titleStyle: context.cvColors().textSecond.s10W400,
            valueStyle: context.cvColors().textFirst.s14W400,
            alignment: Alignment.centerRight,
            titleCallBack: () {
              showMarginRatePosListTips();
            });
      },
    );
  }

  // 开仓价、标记价和强平价：延续上一行的三列对齐与 8px 间距。
  Widget _cellDataThirdRow() {
    /// 持仓均价
    final futuresEntryPrice = context.l10n().futures_entry_price;
    final entryPriceUnit = _symbolM!.priceUnit;
    final entryPriceValue = _positionModel.entryPrice.toDecimalString(
            minDigits: _symbolM!.pricePrecision,
            scale: _symbolM!.pricePrecision) ??
        "--";

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: MSXJCTopTitleBottomValue(
              title: "$futuresEntryPrice($entryPriceUnit)",
              value: entryPriceValue,
              titleStyle: context.cvColors().textSecond.s10W400,
              valueStyle: context.cvColors().textFirst.s14W400,
              titleCallBack: () {
                showMSXCustomDialogs(
                  context: context,
                  title: context.l10n().futures_entry_price,
                  customWidget: MSXEntryPriceDialogWidget(
                      entryPrice: entryPriceValue,
                      coinType: _coinType,
                      positionModel: _positionModel,
                      symbolModel: _symbolM),
                );
              },
            ),
          ),
          const SizedBox(width: 24),
          Expanded(child: _markPriceWidget()),
          Expanded(child: _liqPriceWidget()),
        ],
      ),
    );
  }

  void _watchRiskQuotes(WidgetRef ref) {
    final market = _displayMarket;
    final peer = market.unifiedFuturesPeer;
    for (final type in [market, if (peer != null) peer]) {
      final provider = futuresStateProvider(type: type);
      ref.watch(provider.select((state) => state.allMarkPriceMap));
      ref.watch(provider.select((state) => state.allLeverList));
    }
  }

  // 强平价格单独刷新
  Widget _liqPriceWidget() {
    return Consumer(
      builder: (context, ref, child) {
        final stateProvider = futuresStateProvider(type: _displayMarket);
        // The estimate reads account, position, mark, and risk-tier state synchronously.
        // Watch every input so late RWA responses recalculate even while its market is closed.
        _watchRiskQuotes(ref);
        ref.watch(stateProvider.select((state) => state.balanceModelList));
        ref.watch(stateProvider.select((state) => state.allPositionList));

        /// 预估强平价
        final futuresLiqPrice =
            context.l10n().futures_position_liquidation_price_label;
        final liqPriceUnit = _symbolM!.priceUnit;
        final liqPriceValue = _positionMath!.mathForcePrice();
        return MSXJCTopTitleBottomValue(
            title: "$futuresLiqPrice($liqPriceUnit)",
            value: liqPriceValue,
            titleStyle: context.cvColors().textSecond.s10W400,
            valueStyle: context.cvColors().textWarning.s14W400,
            alignment: Alignment.centerRight);
      },
    );
  }

  // 标记价格
  Widget _markPriceWidget() {
    return Consumer(
      builder: (context, ref, child) {
        final market = MSXFuturesDataCenter.positionQuoteMarket(_coinType, _positionModel);
        final symbol = _symbolM!.symbol;
        final markPrice = market == null ? null : ref.watch(futuresStateProvider(type: market)
            .select((state) => state.markPriceFor(symbol)?.p));
        final price = Decimal.tryParse(markPrice ?? '');
        final markPriceValue = price == null || price <= Decimal.zero
            ? '--'
            : price.formatString(digits: _symbolM!.pricePrecision);
        return MSXJCTopTitleBottomValue(
            title:
                "${context.l10n().futures_mark_price}(${_symbolM!.priceUnit})",
            value: markPriceValue,
            titleStyle: context.cvColors().textSecond.s10W400,
            valueStyle: context.cvColors().textFirst.s14W400);
      },
    );
  }

  // 第四行数据
  Widget _cellDataFourthRow() {
    // 从全部止盈止损数据列表中查找对应的全部仓位数据
    final allList = ref.watch(futuresStateProvider(type: _displayMarket)
        .select((value) => value.allStopPLEntrustList));

    /// 当前仓位的部分委托
    var currentStoplist = allList
        .where((e) =>
            e.symbol.toLowerCase() == _positionModel.symbol.toLowerCase() &&
            e.positionSide == _positionModel.positionSide &&
            e.welfareAccount == _positionModel.welfareAccount &&
            (_coinType.accountAssetType == null ||
                e.assetType == _coinType.accountAssetType) &&
            e.closeType == 'FIXED')
        .toList();

    /// 当前仓位的全部委托
    var currentTpslAlllist = allList
        .where((e) =>
            e.symbol.toLowerCase() == _positionModel.symbol.toLowerCase() &&
            e.positionSide == _positionModel.positionSide &&
            e.welfareAccount == _positionModel.welfareAccount &&
            (_coinType.accountAssetType == null ||
                e.assetType == _coinType.accountAssetType) &&
            e.closeType == 'ALL')
        .toList();

    if (currentTpslAlllist.isEmptyOrNull && currentStoplist.isEmptyOrNull) {
      return const SizedBox();
    }
    MSXFuturesOrderModel? tplsOrder;
    if (currentTpslAlllist.isNotEmpty) {
      tplsOrder = currentTpslAlllist.first;
    }

    final profitPrice = tplsOrder?.triggerProfitPrice.decimal
        .formatString(digits: _symbolM!.pricePrecision);
    final stopPrice = tplsOrder?.triggerStopPrice.decimal
        .formatString(digits: _symbolM!.pricePrecision);

    return Padding(
      padding: const EdgeInsets.only(
        top: 16,
      ),
      child: InkWell(
        onTap: () {
          var isEditAll = false;
          if (currentTpslAlllist.isNotEmpty) {
            isEditAll = true;
          }
          _showStopPLDialog(isEditAll: isEditAll, isUpdate: true);
        },
        child: Row(
          children: [
            Visibility(
              visible: tplsOrder != null,
              child: InkWell(
                onTap: () {
                  _showStopPLDialog(isEditAll: true, isUpdate: true);
                },
                child: Row(
                  children: [
                    Text(
                      '${context.l10n().futures_tp_sl_divider}:',
                      style: context.cvColors().textThird.s12W400,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      ((tplsOrder?.triggerProfitPrice.decimal ?? Decimal.zero) >
                                  Decimal.zero
                              ? profitPrice
                              : '--') ??
                          '--',
                      style: (tplsOrder?.triggerProfitPrice.decimal ?? Decimal.zero) >
                              Decimal.zero
                          ? context.cvColors().positive.s12W400
                          : context.cvColors().textFirst.s12W400,
                    ),
                    Text(
                      '/',
                      style: context.cvColors().textThird.s12W400,
                    ),
                    Text(
                      ((tplsOrder?.triggerStopPrice.decimal ?? Decimal.zero) >
                                  Decimal.zero
                              ? stopPrice
                              : '--') ??
                          '--',
                      style: (tplsOrder?.triggerStopPrice.decimal ?? Decimal.zero) >
                              Decimal.zero
                          ? context.cvColors().negative.s12W400
                          : context.cvColors().textFirst.s12W400,
                    ),
                  ],
                ),
              ),
            ),
            Visibility(
              visible: tplsOrder != null && currentStoplist.isNotEmpty,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8),
                color: context.cvColors().borderSubtle,
                width: 1,
                height: 12,
              ),
            ),
            Visibility(
                visible: currentStoplist.isNotEmpty,
                child: InkWell(
                  onTap: () {
                    _showStopPLDialog(isEditAll: false, isUpdate: true);
                  },
                  child: Text(
                    '${context.l10n().futures_partial_positions}(${currentStoplist.length})',
                    style: context.cvColors().textThird.s12W400,
                  ),
                )),
            const Spacer(),
            SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight,
                  noDark: true),
              width: 12,
              height: 12,
              colorFilter: ColorFilter.mode(
                  context.cvColors().textThird, BlendMode.srcIn),
            )
          ],
        ),
      ),
    );
  }

  // 持仓操作区：三个等宽 36px 胶囊按钮，按钮间隔 8px。
  Widget _cellDataButtons() {
    // 体验金平仓按钮
    if (_positionModel.welfareAccount == true) {
      return Container(
        height: 36,
        margin: const EdgeInsets.only(top: 16, bottom: 16),
        child: Row(
          children: [
            Expanded(
              child: _cellDataButton(
                context.l10n().futures_market_price_close_all,
                0,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      height: 36,
      margin: const EdgeInsets.only(top: 16, bottom: 16),
      child: Row(
        children: [
          Expanded(
            child: _cellDataButton(context.l10n().futures_tp_sl, 0),
          ),
          const SizedBox(
            width: 8,
          ),
          Expanded(
            child: _cellDataButton(context.l10n().futures_close, 1),
          ),
          const SizedBox(
            width: 8,
          ),
          Expanded(
            child: _cellDataButton(context.l10n().futures_reveres, 2),
          ),
        ],
      ),
    );
  }

  // 一个按钮的样式
  Widget _cellDataButton(
    String title,
    int index,
  ) {
    return InkWell(
      onTap: () {
        if (_positionModel.welfareAccount == true) {
          MSXUserBehaviorTracker()
              .trackButtonClick('合约体验金市价平仓按钮点击', screenName: '合约仓位cell');
          _onTapCloseMarketAll();
          return;
        }
        if (index == 0) {
          ref
              .read(stopPLProvider(
                      coinType: _coinType,
                      stopPLType: MSXFuturesStopPLSettingsTabType.fixed)
                  .notifier)
              .state = MSXFuturesStopPLState.init();
          ref
              .read(stopPLProvider(
                      coinType: _coinType,
                      stopPLType: MSXFuturesStopPLSettingsTabType.all)
                  .notifier)
              .state = MSXFuturesStopPLState.init();
          MSXUserBehaviorTracker()
              .trackButtonClick('合约仓位止盈止损按钮点击', screenName: '合约仓位cell');
          showPositionTpslSettingDialog(
              context: context,
              displayMarket: _displayMarket,
              coinType: _coinType,
              positionM: _positionModel,
              isSelectedAll: false,
              isUpdate: false);
        } else if (index == 1) {
          MSXUserBehaviorTracker()
              .trackButtonClick('合约仓位平仓按钮点击', screenName: '合约仓位cell');

          /// 平仓
          _positionDialog.runAction(() {
            final position = _positionModel;
            return showCloseBottomSheet(context,
                submissionGuard: widget.submissionGuard,
                coinType: _coinType,
                displayMarket: _displayMarket,
                data: position, closePositionCallback: () {
              widget.closePositionCallback(position);
            }, dealPosition: () {
              widget.dealPosition();
            });
          });
        } else if (index == 2) {
          /// 反手
          MSXUserBehaviorTracker()
              .trackButtonClick('合约仓位反手按钮点击事件', screenName: '合约仓位cell');
          showReveresDialog();
        }
      },
      child: Container(
        height: 36,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(100),
          color: context.cvColors().bgSecond,
        ),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: AutoSizeText(
          title,
          minFontSize: 8,
          maxLines: 1,
          style: context.cvColors().textFirst.s14W500,
        ),
      ),
    );
  }

  /// cell上面的分享
  void _cellRightShareBtnClick({
    required MSXFuturesPositionModel positionModel,
  }) {
    late MSXJCFuturesShareModel shareBean = showShareDialogDelData(
        ref,
        context,
        _coinType,
        ref.read(priceTypeProvider),
        positionModel);

    showShareDialog(
        coinType: _coinType,
        context: context,
        type: MSXFuturesShareType.position,
        bean: shareBean,
        shareTime: DateTime.now().millisecondsSinceEpoch,
        priceText: "--");
  }

  /// 选择最新价格和标记价格
  void _showCoinSelectedPrice() async {
    MSXJCCoinSelectedPrice priceType = ref.read(priceTypeProvider);
    showMSXCustomDialogs(
        context: context,
        title: context.l10n().select_price_benchmark,
        customWidget: MSXSelectPriceBenchmarkWidget(
            jCCoinSelectedPrice: priceType,
            coinType: _coinType,
            positionModel: _positionModel,
            onChange: (value) {
              setState(() {
                priceType = value;
                MSXMMKVUtil.setInt(kJCCoinSelectedPrice, priceType.value);
                ref
                    .read(priceTypeProvider.notifier)
                    .update((state) => priceType);
              });
            }));
  }

  /// 保证金比率提示框
  void showMarginRatePosListTips() {
    showCommonTipsBottomSheetDialog(
      context,
      title: context.l10n().futures_margin_rate_posList,
      content: context.l10n().futures_margin_rate_posList_tips,
      btnText: context.l10n().i_know,
      useInverseButtonStyle: true,
    );
  }

  /// 修改止盈止损弹出框
  void _showStopPLDialog({bool isEditAll = false, bool isUpdate = false}) {
    ref
        .read(stopPLProvider(
                coinType: _coinType,
                stopPLType: MSXFuturesStopPLSettingsTabType.fixed)
            .notifier)
        .state = MSXFuturesStopPLState.init();
    ref
        .read(stopPLProvider(
                coinType: _coinType,
                stopPLType: MSXFuturesStopPLSettingsTabType.all)
            .notifier)
        .state = MSXFuturesStopPLState.init();
    MSXUserBehaviorTracker()
        .trackButtonClick('仓位止盈止损确认按钮点击', screenName: '仓位cell');
    showPositionTpslSettingDialog(
        context: context,
        displayMarket: _displayMarket,
        coinType: _coinType,
        positionM: _positionModel,
        isSelectedAll: isEditAll,
        isUpdate: false);
  }

  // 点击市价全平
  Future<void> _onTapCloseMarketAll() => _positionDialog.runAction(() async {
    final position = _positionModel;
    final account = MSXUserInfoManager().getUserInfo()?.token;
    final limitOnly = await loadRwaFuturesLimitOnly(context,
        market: _coinType, symbols: [_symbolM!]);
    if (limitOnly == null || !mounted) return;
    if (limitOnly) {
      showRwaFuturesMarketClosedTip(context);
      return;
    }
    final navigator = Navigator.of(context, rootNavigator: true);
    var confirmed = false;
    final result = await showBasicDialog(
      context: context,
      title: context.l10n().hint,
      content: context.l10n().jc_market_liq_tips,
      negativeText: context.l10n().cancel,
      positiveText: context.l10n().jc_sure,
      positiveOnPressed: () {
        if (confirmed) return;
        confirmed = true;
        navigator.pop('confirmed');
      },
    );
    // 确认弹窗已出栈，请求完成时保留持仓页。
    if (result == 'confirmed' && mounted &&
        account == MSXUserInfoManager().getUserInfo()?.token) {
      await widget.closeMarketAllBlock(position);
    }
  });

  /// 反手的弹窗
  Future<void> showReveresDialog() => _positionDialog.runAction(() async {
    final account = MSXUserInfoManager().getUserInfo()?.token;
    final position = _positionModel;
    final limitOnly = await loadRwaFuturesLimitOnly(context,
        market: _coinType, symbols: [_symbolM!]);
    if (limitOnly == null || !mounted) return;
    if (limitOnly) {
      showRwaFuturesMarketClosedTip(context);
      return;
    }
    final value = MSXMMKVUtil.getInt(kJCIsShowReveresDialogType);
    MSXJCShowReveresDialogType showReveresDialogType =
        MSXJCShowReveresDialogType.fromInt(value) ??
            MSXJCShowReveresDialogType.all;
    final confirmed = await showReveresFirstDialog(
        context, _coinType, showReveresDialogType, position,
        displayMarket: _displayMarket);
    if (confirmed && mounted && account == MSXUserInfoManager().getUserInfo()?.token) {
      await widget.backHandOrderBlock(position);
    }
  });
}

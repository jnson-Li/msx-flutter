import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_public_widget.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_close_profit_dialog.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_share.dart';
import 'package:msx/msx_home_futures/msx_models/msx_futures_share_model.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_enum/msx_futures_share_enum.dart';
import 'package:msx/msx_widgets/msx_maxwidth_container.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';

import 'package:msx/msx_biz/msx_futures/msx_models/msx_position_history_model.dart';

class MSXJCFuturesPositionHistoryCell extends ConsumerStatefulWidget {
  const MSXJCFuturesPositionHistoryCell({
    super.key,
    required this.coinType,
    required this.model,
    this.marketDataRepository,
    this.marketResolved = true,
  });

  //
  final MSXKlineMarketType coinType;

  //
  final MSXJCPositionHistoryModel model;
  final MSXFuturesMarketDataRepository? marketDataRepository;
  final bool marketResolved;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCFuturesHistoryTrackCellState();
  }
}

class MSX_JCFuturesHistoryTrackCellState
    extends ConsumerState<MSXJCFuturesPositionHistoryCell> {
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  //
  MSXUnitType get _unitType {
    return ref.read(futuresStateProvider(type: _coinType)).unitType;
  }

  //
  int get _maxF {
    if (_symbolModel == null) {
      return 2;
    } else {
      return MSXFuturesDataCenter.getCountPrecision(
          coinType: _coinType, symbolM: _symbolModel!);
    }
  }

  //
  MSXJCPositionHistoryModel get _model {
    return widget.model;
  }

  //
  MSXFuturesSymbolModel? _symbolModel;

  @override
  void initState() {
    super.initState();
    _symbolModel = _findSymbol();
  }

  @override
  void didUpdateWidget(covariant MSXJCFuturesPositionHistoryCell oldWidget) {
    super.didUpdateWidget(oldWidget);
    _symbolModel = _findSymbol();
  }

  MSXFuturesSymbolModel? _findSymbol() {
    if (!widget.marketResolved) return null;
    final symbol = _model.symbol;
    if (symbol == null || symbol.isEmpty) return null;
    final repository = widget.marketDataRepository ?? MSXFuturesMarketDataRepository.instance;
    final configured =
        ref.read(futuresStateProvider(type: _coinType)).allSymbolList;
    final code = symbol.toLowerCase();
    for (final item in configured) {
      if (item.symbol.toLowerCase() == code) return item;
    }
    return repository.symbol(_coinType, symbol);
  }

  //
  int get _pricePrecision {
    if (_symbolModel == null) {
      return 2;
    } else {
      return _symbolModel!.pricePrecision;
    }
  }

  //
  final _defaultDft = DateFormat('yyyy-MM-dd HH:mm:ss');

  // 缓存
  // final _localDataStore = LocalDataStore();

  @override
  Widget build(BuildContext context) {
    return _buildContextWidget();
  }

  Widget _buildContextWidget() {
    final borderSide = BorderSide(
      width: 0.5,
      color: context.cvColors().borderSubtle,
      style: BorderStyle.solid,
    );
    final List<Widget> childrens = [
      _firstSymbolHeaderView(),
      const SizedBox(
        height: 16,
      ),
      _secondWidget(),
      const SizedBox(
        height: 16,
      ),
      _thirdWidget(),
      const SizedBox(
        height: 16,
      ),
      // _lastWidget(),
      _fourthWidget()
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        border: Border(
          bottom: borderSide,
        ),
      ),
      child: Column(
        children: childrens,
      ),
    );
  }

  // 交易对相关信息
  Widget _firstSymbolHeaderView() {
    final config = _symbolModel;
    final rawSymbol = _model.symbol?.trim().replaceAll('_', '').toUpperCase();
    final singleShowName = config?.showName(context) ??
        (rawSymbol?.isNotEmpty == true ? rawSymbol! : '--');
    final futureType = config?.futureType(context) ??
        (widget.marketResolved && _model.contractType?.toUpperCase() == 'PERPETUAL'
            ? context.l10n().futures_perpetual
            : '--');

    /// 全仓
    final positionTypeName = _model.positionTypeName(context);

    /// 多 空
    final positionSideName = _model.positionSideName(context);
    final positionSideBgColor = _model.positionSideBgColor(context);
    //
    final closeTypeName = _model.closeTypeName(context);
    // 第一个是字体颜色，第二个是背景颜色
    final closeTypeColors = _model.closeTypeColors(context);

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                MSXMaxWidthContainer(
                  text: singleShowName,
                  maxWidth: 200,
                  style: context.cvColors().textFirst.s16W500,
                ),
                Container(
                  margin: const EdgeInsets.only(
                    left: 4,
                  ),
                  decoration: BoxDecoration(
                    color: context.cvColors().bgSecond,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Text(
                    futureType,
                    textAlign: TextAlign.left,
                    style: context.cvColors().textFirst.s10W500,
                  ),
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Container(
                  height: 20,
                  padding: const EdgeInsets.only(left: 8, right: 8),
                  alignment: Alignment.center,
                  child: Text(
                    closeTypeName, // "完全平仓", 部分平仓
                    style: context.cvColors().textThird.s12W500.copyWith(
                        color: (_model.force ?? false)
                            ? context.cvColors().main
                            : context.cvColors().textThird),
                  ),
                ),
                Container(
                  width: 1,
                  height: 12,
                  color: context.cvColors().borderSubtle,
                ),
                InkWell(
                  onTap: config == null ? null : _shareBtnClick,
                  child: SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxFuturesShareIcon, noDark: true),
                    width: 16,
                    height: 16,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textThird, BlendMode.srcATop),
                  ).paddingOnly(left: 8),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(
          height: 8,
        ),
        historyTypeSideText(
          context: context,
          type: positionTypeName,
          side: positionSideName,
          color: positionSideBgColor,
        ),
      ],
    );
  }

  // 平仓盈亏 已平数量
  Widget _secondWidget() {
    final closeProfitDecimal = _model.closeProfit?.decimal ?? 0.decimal;
    final closeProfit =
        _model.closeProfit?.toDecimalString(
              scale: _symbolModel?.coinPrecision ?? 2,
            ) ??
            "--";
    late Color valueColor = context.cvColors().textFirst;
    if (closeProfitDecimal > 0.decimal) {
      valueColor = context.cvColors().positive;
    } else if (closeProfitDecimal < 0.decimal) {
      valueColor = context.cvColors().negative;
    }
    final closePositionSize = _model.closePositionSize?.decimal ?? 0.decimal;
    final origQtyAmount = MSXUnitConverter.getShowDecimalAmounts(
      unitType: _unitType,
      isUBased: _coinType.isUBased,
      zhang: closePositionSize,
      par: _symbolModel?.tradeContractSize ?? '',
      price: _model.closeOpenPrice ?? "0.0",
      lever: _model.startLeverage ?? 0,
    );
    final origQtyValue = _symbolModel == null && _unitType != MSXUnitType.cont
        ? '--' : origQtyAmount.quantityFormat(digits: _maxF);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _topTitleBottomValueView(
          title: context.l10n().realized_pnl,
          // "平仓盈亏",
          values: ["$closeProfit ", _realizedPnlUnit],
          valueColors: [valueColor, context.cvColors().textFirst],
          valueTextColor: valueColor,
          valueClick: _symbolModel == null ? null : () {
            showFuturesCloseProfitDialog(
                context: context, coinType: _coinType, historyModel: _model,
                symbolModel: _symbolModel);
          },
          valueStyle: valueColor.s14W500,
        ),
        _topTitleBottomValueView(
          title: context.l10n().close_position_size, // "已平数量",
          values: ["$origQtyValue ", _amountsUnit],
          isLeft: false,
        ),
      ],
    );
  }

  // 开仓均价 平仓均价 最大持仓量
  Widget _thirdWidget() {
    final closeOpenPrice =
        _model.closeOpenPrice?.decimal.scaleString(digits: _pricePrecision) ??
            '--';
    // final closePrice =
    //     _model.closePrice?.decimal.scaleString(digits: _pricePrecision) ?? '--';
    final maxPositionSize = _model.maxPositionSize?.decimal ?? 0.decimal;
    final origQtyAmount = MSXUnitConverter.getShowDecimalAmounts(
      unitType: _unitType,
      isUBased: _coinType.isUBased,
      zhang: maxPositionSize,
      par: _symbolModel?.tradeContractSize ?? '',
      price: _model.closeOpenPrice ?? "0.0",
      lever: _model.startLeverage ?? 0,
    );
    final origQtyValue = _symbolModel == null && _unitType != MSXUnitType.cont
        ? '--' : origQtyAmount.quantityFormat(digits: _maxF);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _topTitleBottomValueView(
          title: context.l10n().jc_entry_price, // "开仓均价",
          values: [closeOpenPrice],
        ),
        // _topTitleBottomValueView(
        //   title: context.l10n().futures_closing_average_price, // "平仓均价",
        //   values: [closePrice],
        // ),
        _topTitleBottomValueView(
          title: context.l10n().max_position_size, // "最大持仓量",
          values: ["$origQtyValue ", _amountsUnit],
          isLeft: false,
        ),
      ],
    );
  }

  // 上面是标题，下面是值
  Widget _topTitleBottomValueView(
      {required String title,
      required List<String>? values,
      List<Color>? valueColors,
      bool isLeft = true,
      TextStyle? valueStyle,
      Color? valueTextColor,
      VoidCallback? titleClick,
      VoidCallback? valueClick}) {
    List<Widget> columnChildrens = [
      InkWell(
        onTap: titleClick,
        child: Container(
          decoration: titleClick != null
              ? BoxDecoration(
                  border: RDottedLineBorder(
                    dottedLength: 3,
                    dottedSpace: 2,
                    bottom: BorderSide(
                      color: context.cvColors().textThird,
                    ),
                  ),
                )
              : null,
          child: Text(title,
              style: context.cvColors().textThird.s12W400,
              strutStyle: const StrutStyle(
                forceStrutHeight: true,
              )),
        ),
      ),
    ];
    if (values != null) {
      columnChildrens.add(
        const SizedBox(height: 0),
      );
      List<TextSpan> textSpans = [];
      for (int index = 0; index < values.length; index++) {
        Color valueColor = context.cvColors().textFirst;
        if (valueColors != null && index < valueColors.length) {
          valueColor = valueColors[index];
        }
        textSpans.add(
          TextSpan(
            text: values[index],
            style: valueStyle ?? valueColor.s14W500,
          ),
        );
      }
      columnChildrens.add(
        InkWell(
          onTap: valueClick,
          child: Container(
            decoration: valueClick != null
                ? BoxDecoration(
                    border: RDottedLineBorder(
                      dottedLength: 3,
                      dottedSpace: 2,
                      bottom: BorderSide(
                        color: valueTextColor ?? context.cvColors().textFirst,
                      ),
                    ),
                  )
                : null,
            child: RichText(
              textAlign: TextAlign.right,
              text: TextSpan(children: textSpans),
            ),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment:
          isLeft ? CrossAxisAlignment.start : CrossAxisAlignment.end,
      children: columnChildrens,
    );
  }

  Widget _fourthWidget() {
    final openTime = _defaultDft
        .format(DateTime.fromMillisecondsSinceEpoch(_model.openTime ?? 0));
    final closeTime = _defaultDft
        .format(DateTime.fromMillisecondsSinceEpoch(_model.closeTime ?? 0));
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _topTitleBottomValueView(
          title: context.l10n().futures_opening_time, // "开仓均价",
          values: [openTime],
        ),
        _topTitleBottomValueView(
          title: context.l10n().last_close_time, // "最大持仓量",
          values: [closeTime],
          isLeft: false,
        ),
      ],
    );
  }

  Widget _lastWidget() {
    final openTime = _defaultDft
        .format(DateTime.fromMillisecondsSinceEpoch(_model.openTime ?? 0));
    final closeTime = _defaultDft
        .format(DateTime.fromMillisecondsSinceEpoch(_model.closeTime ?? 0));
    return Column(
      children: [
        _leftTitleRightValue(
            title: context.l10n().futures_opening_time, // "开仓时间",
            value: openTime),
        const SizedBox(
          height: 8,
        ),
        _leftTitleRightValue(
            title: context.l10n().last_close_time, // "最后平仓时间",
            value: closeTime),
      ],
    );
  }

  // 左边是标题 右边是值
  Widget _leftTitleRightValue({
    required String title,
    required String value,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title,
            style: context.font12().copyWith(
                  color: context.cvColors().textThird,
                  fontWeight: FontWeight.w400,
                  height: 16 / 12,
                ),
            strutStyle: const StrutStyle(
              forceStrutHeight: true,
            )),
        Text(value,
            style: context.font12().copyWith(
                  color: context.cvColors().textThird,
                  fontWeight: FontWeight.w500,
                  height: 16 / 12,
                ),
            strutStyle: const StrutStyle(
              forceStrutHeight: true,
            )),
      ],
    );
  }

  String get _realizedPnlUnit {
    String unit = "USDT";
    if (_symbolModel == null) {
      return unit;
    }
    if (_coinType.isUBased) {
      unit = _symbolModel!.quoteCoin.toUpperCase();
    } else if (_coinType == MSXKlineMarketType.cType ||
        _coinType == MSXKlineMarketType.simCType ||
        _coinType == MSXKlineMarketType.deCType) {
      unit = _symbolModel!.baseCoin.toUpperCase();
    }
    return unit;
  }

  /// cell上面的分享
  void _shareBtnClick() {


    late MSXJCFuturesShareModel shareBean = shareModelWithPositionHistoryModel(
      ref,
      context,
      coinType: _coinType,
      priceType: ref.read(priceTypeProvider),
      model: _model,
      symbolModel: _symbolModel,
    );
    showShareDialog(
        coinType: _coinType,
        context: context,
        type: MSXFuturesShareType.history,
        bean: shareBean,
        shareTime: _model.closeTime ?? 0,
        // 开仓价格
        priceText: _model.closeOpenPrice?.decimal
            .formatString(digits: _pricePrecision) ??
            "--");
  }

  String get _amountsUnit {
    if (_symbolModel == null && _unitType != MSXUnitType.cont) return '';
    final bool foreType =
        _symbolModel?.contractType != "PREDICT" ? false : true;
    final amountsUnit = foreType == true
        ? "USDT"
        : _coinType.amountsUnit(
            ref: ref, unitType: _unitType, symbolModel: _symbolModel);
    return amountsUnit;
  }
}

class MSXJCFuturesPositionHistoryCellShimmer extends StatelessWidget {
  const MSXJCFuturesPositionHistoryCellShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final borderSide = BorderSide(
      width: 0.5,
      color: context.cvColors().borderSubtle,
      style: BorderStyle.solid,
    );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(
          bottom: borderSide,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                      width: 94 + 8 + 28 + 8 + 18,
                      height: 16,
                      color: context.cvColors().white)
                  .intoShimmer(context),
              const Expanded(child: SizedBox()),
              Container(
                      width: 60 + 8 + 16,
                      height: 16,
                      color: context.cvColors().white)
                  .intoShimmer(context),
            ],
          ),
          const SizedBox(
            height: 14,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _topTitleBottomValueViewShimmer(
                context: context,
                isBigValue: true,
              ),
              _topTitleBottomValueViewShimmer(
                context: context,
                isLeft: false,
                isBigValue: true,
              ),
            ],
          ),
          const SizedBox(
            height: 14,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _topTitleBottomValueViewShimmer(
                context: context,
              ),
              _topTitleBottomValueViewShimmer(
                context: context,
              ),
              _topTitleBottomValueViewShimmer(
                context: context,
              ),
            ],
          ),
          const SizedBox(
            height: 14,
          ),
          Column(
            children: [
              _leftTitleRightValueShimmer(
                context: context,
              ),
              const SizedBox(
                height: 10,
              ),
              _leftTitleRightValueShimmer(
                context: context,
                leftWidth: 72,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 上面是标题，下面是值
  Widget _topTitleBottomValueViewShimmer({
    required BuildContext context,
    bool isLeft = true,
    bool isBigValue = false,
  }) {
    return Column(
      crossAxisAlignment:
          isLeft ? CrossAxisAlignment.start : CrossAxisAlignment.end,
      children: [
        Container(width: 48, height: 11, color: context.cvColors().white)
            .intoShimmer(context),
        const SizedBox(
          height: 5,
        ),
        Container(width: 48, height: 12, color: context.cvColors().white)
            .intoShimmer(context),
      ],
    );
  }

  // 左边是标题 右边是值
  Widget _leftTitleRightValueShimmer({
    required BuildContext context,
    double leftWidth = 48,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Container(width: leftWidth, height: 12, color: context.cvColors().white)
            .intoShimmer(context),
        const SizedBox(
          height: 8,
        ),
        Container(width: 118, height: 12, color: context.cvColors().white)
            .intoShimmer(context),
      ],
    );
  }
}

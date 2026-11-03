import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

import 'package:flutter_popup/flutter_popup.dart';
import 'package:msx/msx_common/msx_basic_data_ext.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_constants/msx_str_constants.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_k_line/msx_depth_progress.dart';

import 'package:msx/msx_spot_trade/msx_data/msx_spot_trade_prefs.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_depth_type_dialog.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXDepthItemWidgetModel {
  int index;

  /// 买
  MSXDepthItemModel? bid;

  /// 卖
  MSXDepthItemModel? ask;

  MSXDepthItemWidgetModel({
    required this.index,
    this.bid,
    this.ask,
  });
}

class MSXDepthItemModel {
  /// 价格
  String? price;

  /// 数量
  String? amount;

  ///显示数量 数值过大，后面带KMB,
  String? showAmount;

  /// 0-index 的委托总量
  String? totalAmount;

  ///显示数量 数值过大，后面带KMB,
  String? showTotalAmount;

  /// 数量（计价币种）
  String? amountInQuote;

  /// 数量（计价币种）,数值过大，后面带KMB,
  String? showAmountInQuote;

  /// 0-index 数量（计价币种）
  String? totalAmountInQuote;

  /// 0-index 数量（计价币种）,数值过大，后面带KMB,
  String? showTotalAmountInQuote;

  /// 比例
  double? progress;

  /// 是否有委托单
  bool? hasOrder;

  /// 当前档位由接口原始数量精确合并得到；占比计算使用此值，不能使用金额展示值。
  String? rawAmountDecimal;

  /// amount.toDecimalString
  String? amountDecimal;

  MSXDepthItemModel(
      {this.price,
      this.amount,
      this.showAmount,
      this.progress,
      this.hasOrder,
      this.totalAmount,
      this.showTotalAmount,
      this.amountInQuote,
      this.showAmountInQuote,
      this.totalAmountInQuote,
      this.showTotalAmountInQuote,
      this.amountDecimal,
      this.rawAmountDecimal});
}

class MSXDepthPage extends StatefulWidget {
  const MSXDepthPage({
    super.key,
    required this.marketType,
    required this.quote,
    required this.base,
    this.amountUnit,
    this.datas,
    this.symbolModel,
    this.precisionWidget,
  });

  final MSXKlineMarketType marketType;

  final String quote;
  final String base;

  /// RWA 现货括号里的标的名，来自交易对 displayName，例如 AAPL.M。
  final String? amountUnit;
  final List<MSXDepthItemWidgetModel>? datas;

  final MSXFuturesSymbolModel? symbolModel;

  /// 订单精度
  final Widget? precisionWidget;

  @override
  State<MSXDepthPage> createState() => MSX_DepthPageState();
}

class MSX_DepthPageState extends State<MSXDepthPage> {
  MSXDepthType _depthType = MSXDepthType.countBase;

  /// 绿涨红跌偏好，决定买卖方向对应的颜色
  bool _isGreenUpRedDown = true;

  final mGroupingSeparator = MSXAppInfoManager().groupSeparator();
  final mDecimalSeparator = MSXAppInfoManager().decimalSeparator();

  /// 现货和杠杆盘口共用同一套设计稿样式（卖盘在左、买盘在右）
  bool get _isSpotLike =>
      widget.marketType == MSXKlineMarketType.spot ||
      widget.marketType == MSXKlineMarketType.margin;

  Color get _buyColor => _isGreenUpRedDown
      ? context.cvColors().tradeBuy
      : context.cvColors().tradeSell;

  Color get _sellColor => _isGreenUpRedDown
      ? context.cvColors().tradeSell
      : context.cvColors().tradeBuy;

  /// 盘口档位的底色，宽度按该档数量占比伸缩
  Color get _buyTint => _isGreenUpRedDown
      ? context.cvColors().tradeBuyDisable
      : context.cvColors().tradeSellDisable;

  Color get _sellTint => _isGreenUpRedDown
      ? context.cvColors().tradeSellDisable
      : context.cvColors().tradeBuyDisable;

  /// 单档行高，现货/杠杆按设计稿取 20，其他盘口沿用原有 25
  double get _rowHeight => _isSpotLike ? 20 : 25;

  /// 标题括号内的币种跟随当前数量类型
  String get _depthUnit => depthAmountCurrency(
        depthType: _depthType,
        baseCurrency: widget.base,
        quoteCurrency: widget.quote,
      );

  @override
  void initState() {
    super.initState();
    _loadUpDownColorPreference();
    if (widget.marketType == MSXKlineMarketType.spot ||
        widget.marketType == MSXKlineMarketType.margin) {
      MSXSpotTradePrefs.getSpotDepthType().then((value) {
        setState(() {
          _depthType = value;
        });
      });

    }
  }

  /// 读取涨跌色偏好，空配置按默认的绿涨红跌处理
  void _loadUpDownColorPreference() {
    final value = MSXMMKVUtil.getString(
        MSXMmkvKeyConstants.MSXUpDownColorSettingsPage,
        defaultValue: '')!;
    _isGreenUpRedDown = value.isEmpty || value.toBool();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        children: [
          _depthProportionWidget(context),
          // 盘口表头：现货/杠杆左侧为卖盘、右侧为买盘，中间是步进选择；
          // 其他盘口沿用原有的买盘在左、卖盘在右布局。
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(16, _isSpotLike ? 12 : 10, 16,
                _isSpotLike ? 12 : 10),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  left: 0,
                  child: _isSpotLike
                      ? _spotDepthTitle(isSell: true)
                      : Text(
                          _bookSideTitle(isLeft: true),
                          style: context.cvColors().textSecond.s10W400,
                        ),
                ),
                Positioned(
                  child: widget.precisionWidget ??
                      Text(
                        context.l10n().price_with_unit.format([widget.quote]),
                        style: context.cvColors().textSecond.s10W400,
                      ),
                ),
                Positioned(
                  right: 0,
                  child: _isSpotLike
                      ? _spotDepthTitle(isSell: false)
                      : Text(
                          _bookSideTitle(isLeft: false),
                          style: context.cvColors().textSecond.s10W400,
                        ),
                ),
              ],
            ),
          ),
          AnimatedList(
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            initialItemCount: 30,
            itemBuilder: _itemBuilder,
          ),
        ],
      ),
    );
  }

  /// RWA 现货表头括号里用 displayName，例如 `买盘(AAPL.M)`。
  /// RWA 合约与普通合约一致，只写买盘、卖盘。
  String _bookSideTitle({required bool isLeft}) {
    return msxDepthBookSideTitle(
      sellOnLeft: false,
      isLeft: isLeft,
      buyLabel: context.l10n().k_line_depth_buy,
      sellLabel: context.l10n().k_line_depth_sell,
      unit: _rwaSpotAmountUnit,
    );
  }

  String? get _rwaSpotAmountUnit {
    if (widget.marketType != MSXKlineMarketType.stock) {
      return null;
    }
    final name = widget.amountUnit?.trim() ?? '';
    if (name.isNotEmpty) {
      return name;
    }
    final fallback = _depthUnit.trim();
    return fallback.isEmpty ? null : fallback;
  }

  /// 盘口表头的买卖标题：按设计稿只保留纯文字，
  /// 点击文字仍可切换数量类型（数量/累计、按基础币/计价币）。
  Widget _spotDepthTitle({required bool isSell}) {
    final title = isSell
        ? context.l10n().k_line_depth_sell
        : context.l10n().k_line_depth_buy;
    return InkWell(
      onTap: () {
        showDepthTypeDialog(context,
                baseCurrency: widget.base,
                quoteCurrency: widget.quote,
                initDepthType: _depthType)
            .then((value) {
          if (value != null) {
            setState(() {
              _depthType = value;
            });
            MSXSpotTradePrefs.setSpotDepthType(depthType: value);
          }
        });
      },
      child: Text(
        '$title($_depthUnit)',
        style: context.cvColors().textSecond.s12W400,
      ),
    );
  }

  /// 现货买卖占比进度条：左侧卖盘、右侧买盘，色条按比例分配剩余宽度，
  /// 比例口径与合约一致，取前 20 档的买卖数量之和。
  Widget _spotDepthProportionWidget({
    required double bidRate,
    required double askRate,
  }) {
    Widget bar(int flex, Color color, {required bool isLeft}) => Expanded(
          flex: flex,
          child: Container(
            height: 4,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.horizontal(
                left: isLeft ? const Radius.circular(2) : Radius.zero,
                right: isLeft ? Radius.zero : const Radius.circular(2),
              ),
            ),
          ),
        );

    final sellFlex = depthProportionFlex(askRate);
    final buyFlex = depthProportionFlex(bidRate);
    final sides = msxDepthProportionSideText(
      sellOnLeft: true,
      buyLabel: context.l10n().k_line_depth_buy,
      sellLabel: context.l10n().k_line_depth_sell,
      bidPercent: depthProportionPercentText(bidRate),
      askPercent: depthProportionPercentText(askRate),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        children: [
          Text(sides.left, style: _sellColor.s12W500),
          const SizedBox(width: 4),
          bar(sellFlex, _sellColor, isLeft: true),
          const SizedBox(width: 2),
          bar(buyFlex, _buyColor, isLeft: false),
          const SizedBox(width: 4),
          Text(sides.right, style: _buyColor.s12W500),
        ],
      ),
    );
  }

  /// 买卖占比：现货/杠杆按设计稿左卖右买；RWA 现货和合约按当前盘口左买右卖。
  /// 链上盘口不展示占比。
  Widget _depthProportionWidget(BuildContext context) {
    final data = widget.datas;
    final showProportion = msxDepthShowsProportion(widget.marketType);
    if (data != null && showProportion) {
      final bidRate = depthBidProportion(data);
      if (bidRate == null) {
        return Container(height: 5);
      }
      final askRate = 1 - bidRate;
      if (_isSpotLike) {
        return _spotDepthProportionWidget(bidRate: bidRate, askRate: askRate);
      }
      // '跟踪合约单簿前20档数据，实时更新数据为您提供下单参考。'
      return CustomPopup(
        arrowColor: context.cvColors().blackWhite,
        backgroundColor: context.cvColors().blackWhite,
        barrierColor: Colors.transparent,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        contentRadius: 5,
        content: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                context.l10n().depth_proportion_tip,
                style:
                    context.h4().copyWith(color: context.cvColors().whiteBlack),
              ),
            ),
            InkWell(
              onTap: () {
                context.popHybrid();
              },
              child: Padding(
                padding: const EdgeInsets.only(left: 5, top: 2),
                child: SvgPicture.asset(
                  MsximageAsset.assetSvgMsxHomeClose,
                  width: 12,
                  colorFilter: ColorFilter.mode(
                      context.cvColors().whiteBlack, BlendMode.srcATop),
                ),
              ),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: () {
            // 买盘在左、卖盘在右，左右都带盘口名称，和现货文案同一套用词。
            final sides = msxDepthProportionSideText(
              sellOnLeft: false,
              buyLabel: context.l10n().k_line_depth_buy,
              sellLabel: context.l10n().k_line_depth_sell,
              bidPercent: numToPercentValue(bidRate),
              askPercent: numToPercentValue(askRate),
            );
            return Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    sides.left,
                    style: context
                        .h5()
                        .copyWith(color: context.cvColors().positive),
                  ),
                ),
                Expanded(
                  flex: (bidRate * 100).toInt(),
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: context.cvColors().positive,
                      borderRadius: const BorderRadius.horizontal(
                        left: Radius.circular(4),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                Expanded(
                  flex: (askRate * 100).toInt(),
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: context.cvColors().negative,
                      borderRadius: const BorderRadius.horizontal(
                        right: Radius.circular(4),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Text(
                    sides.right,
                    style: context
                        .h5()
                        .copyWith(color: context.cvColors().negative),
                  ),
                ),
              ],
            );
          }(),
        ),
      );
    } else {
      return Container(height: 5);
    }
  }

  Widget _itemBuilder(
      BuildContext context, int index, Animation<double> animation) {
    final data = widget.datas;
    final bidMaxAmount = data == null
        ? 0.0
        : maxDepthAmount(
            data.map((item) => item.bid).whereType<MSXDepthItemModel>());
    final askMaxAmount = data == null
        ? 0.0
        : maxDepthAmount(
            data.map((item) => item.ask).whereType<MSXDepthItemModel>());
    if (data == null) {
      // 占位骨架跟随真实档位的方向：现货/杠杆左卖右买且价格贴外侧，
      // 其他盘口左买右卖且数量贴外侧。
      final leftPrice = Text('-----',
              style: (_isSpotLike ? _sellColor : context.cvColors().positive)
                  .s12W400)
          .intoShimmer(context);
      final rightPrice = Text('-----',
              style: (_isSpotLike ? _buyColor : context.cvColors().negative)
                  .s12W400)
          .intoShimmer(context);
      Widget amountPlaceholder() =>
          Text('-------', style: context.cvColors().textThird.s12W400)
              .intoShimmer(context);
      return Container(
        height: _rowHeight,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: _isSpotLike
                    ? [leftPrice, amountPlaceholder()]
                    : [amountPlaceholder(), leftPrice],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: _isSpotLike
                    ? [amountPlaceholder(), rightPrice]
                    : [rightPrice, amountPlaceholder()],
              ),
            ),
          ],
        ),
      );
    } else {
      MSXDepthItemModel? bid;
      MSXDepthItemModel? ask;
      MSXDepthItemWidgetModel? item;
      if (index < data.length) {
        item = data[index];
        bid = item.bid;
        ask = item.ask;
      }
      String? bidAmount;
      String? askAmount;
      if (widget.marketType == MSXKlineMarketType.spot ||
          widget.marketType == MSXKlineMarketType.margin) {
        switch (_depthType) {
          case MSXDepthType.countBase:
            bid?.showAmount?.let((self) => bidAmount = self);
            ask?.showAmount?.let((self) => askAmount = self);
            break;
          case MSXDepthType.accumulateBase:
            bid?.showTotalAmount?.let((self) => bidAmount = self);
            ask?.showTotalAmount?.let((self) => askAmount = self);
            break;
          case MSXDepthType.countQuote:
            bid?.showAmountInQuote?.let((self) => bidAmount = self);
            ask?.showAmountInQuote?.let((self) => askAmount = self);
            break;
          case MSXDepthType.accumulateQuote:
            bid?.showTotalAmountInQuote?.let((self) => bidAmount = self);
            ask?.showTotalAmountInQuote?.let((self) => askAmount = self);
            break;
        }
      } else if (widget.marketType == MSXKlineMarketType.stock) {
        bid?.showAmount?.let((self) => bidAmount = self);
        ask?.showAmount?.let((self) => askAmount = self);

        if ((bid?.price?.toDouble() ?? 0) == 0) {
          bid?.price = null;
          bidAmount = null;
        }
        if ((ask?.price?.toDouble() ?? 0) == 0) {
          ask?.price = null;
          askAmount = null;
        }
      } else {
        bid?.showAmount?.let((self) => bidAmount = self);
        ask?.showAmount?.let((self) => askAmount = self);
      }

      // 现货/杠杆按设计稿把卖盘放在左侧、价格贴外侧、数量靠中间；
      // 其他盘口保持原有的买盘在左、数量在外、价格靠中间的布局。
      return Container(
        height: _rowHeight,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: _isSpotLike
              ? [
                  _depthCell(
                    isLeft: true,
                    priceOnOutside: true,
                    priceText: ask?.price?.toIndentString() ?? '--',
                    priceColor: _sellColor,
                    amountText: askAmount?.toIndentString() ?? '--',
                    tintColor: _sellTint,
                    progress: depthAmountProgress(ask, askMaxAmount),
                  ),
                  _depthCell(
                    isLeft: false,
                    priceOnOutside: true,
                    priceText: bid?.price?.toIndentString() ?? '--',
                    priceColor: _buyColor,
                    amountText: bidAmount?.toIndentString() ?? '--',
                    tintColor: _buyTint,
                    progress: depthAmountProgress(bid, bidMaxAmount),
                  ),
                ]
              : [
                  _depthCell(
                    isLeft: true,
                    priceOnOutside: false,
                    priceText: bid?.price?.toIndentString() ?? '--',
                    priceColor: context.cvColors().positive,
                    amountText: bidAmount?.toIndentString() ?? '--',
                    tintColor: context.cvColors().positiveA10,
                    progress: depthAmountProgress(bid, bidMaxAmount),
                  ),
                  _depthCell(
                    isLeft: false,
                    priceOnOutside: false,
                    priceText: ask?.price?.toIndentString() ?? '--',
                    priceColor: context.cvColors().negative,
                    amountText: askAmount?.toIndentString() ?? '--',
                    tintColor: context.cvColors().negativeA10,
                    progress: depthAmountProgress(ask, askMaxAmount),
                  ),
                ],
        ),
      );
    }
  }

  /// 单侧盘口档位：底部色条按该档数量占比伸缩，并从中间向屏幕外侧生长。
  /// [priceOnOutside] 为 true 时价格贴外侧、数量靠中间，否则相反。
  Widget _depthCell({
    required bool isLeft,
    required bool priceOnOutside,
    required String priceText,
    required Color priceColor,
    required String amountText,
    required Color tintColor,
    required double progress,
  }) {
    final price = Text(priceText, style: priceColor.s12W400);
    final amount =
        Text(amountText, style: context.cvColors().textFirst.s12W400);
    final outside = priceOnOutside ? price : amount;
    final inside = Padding(
      padding: EdgeInsets.symmetric(horizontal: _isSpotLike ? 8 : 6),
      child: priceOnOutside ? amount : price,
    );
    return Expanded(
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: AnimatedFractionallySizedBox(
              widthFactor: progress,
              heightFactor: 1.0,
              alignment: isLeft ? Alignment.centerRight : Alignment.centerLeft,
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeInOut,
              child: Container(color: tintColor),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: isLeft ? [outside, inside] : [inside, outside],
          ),
        ],
      ),
    );
  }
}

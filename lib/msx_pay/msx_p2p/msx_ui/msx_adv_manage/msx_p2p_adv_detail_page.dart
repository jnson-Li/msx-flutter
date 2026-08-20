import 'package:dartx/dartx.dart';
import 'package:easy_rich_text/easy_rich_text.dart';
import 'dart:io';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';

import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_checkbox_with_text.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_pay/msx_p2p/msx_p2p_enum.dart';
import 'package:msx/msx_pay/msx_p2p/msx_repository/msx_p2p_repository.dart';

class MSXP2PAdvDetailPage extends StatefulWidget {
  const MSXP2PAdvDetailPage({super.key, this.inputAdvInfo});

  final MSXInputAdvInfo? inputAdvInfo;

  @override
  State<MSXP2PAdvDetailPage> createState() => MSXP2PAdvDetailPageState();
}

class MSXP2PAdvDetailPageState extends State<MSXP2PAdvDetailPage> {
  //是否勾选上架
  bool checked = false;

  void _submitApplication() {
    getFaCheckItem(faBizType: MSXFaBizType.otcPublishAd.value).then((value) {
      MSXSecurityAuthenticationRouters()
          .flutterPushToAuth(context,
              faBizType: MSXFaBizType.otcPublishAd,
              model: value,
              puzzleValidateString: "")
          .then((faResultId) {
        if (faResultId != null && faResultId.isNotNullOrBlank) {
          _publishAd(faResultId: faResultId);
        }
      });
    });
  }

  void _publishAd({required String faResultId}) {
    var mFloatRate = '';
    var mPriceAdjustmentRange = '';
    if (widget.inputAdvInfo?.pricingMethod == MSXP2pPricingMethod.float) {
      if (widget.inputAdvInfo?.floatingMode == MSXP2pFloatingMode.ratio) {
        widget.inputAdvInfo?.floatRate?.let((self) {
          mFloatRate = self;
        });
      }
      if (widget.inputAdvInfo?.floatingMode == MSXP2pFloatingMode.amount) {
        widget.inputAdvInfo?.floatPrice?.let((self) {
          mPriceAdjustmentRange = self;
        });
      }
    }
    _p2pRepository
        .publishEntrust(
      status: checked,
      id: widget.inputAdvInfo?.id,
      side: widget.inputAdvInfo?.side,
      market: widget.inputAdvInfo?.p2pMarketConfigModel?.market,
      payList: widget.inputAdvInfo?.payList,
      amount: widget.inputAdvInfo?.amount,
      memo: widget.inputAdvInfo?.memo,
      minTradeAmount: widget.inputAdvInfo?.minTradeAmount,
      maxTradeAmount: widget.inputAdvInfo?.maxTradeAmount,
      price: widget.inputAdvInfo?.price,
      limitPrice: widget.inputAdvInfo?.hidePrice,
      floatRate: mFloatRate,
      priceAdjustmentRange: mPriceAdjustmentRange,
      faResultId: faResultId,
    )
        .then((value) {
      XCMToast.success(context.l10n().wallet_fiat_order_succeed);
      context.popHybrid(true);
    }).onError((error, stackTrace) {
      logger.e("$error");
    });
  }

  final _p2pRepository = MSXP2pRepository();

  @override
  Widget build(BuildContext context) {
    String unit = MSXCurrencyConfigRepository()
            .getCurrencyConfig(
                currency:
                    widget.inputAdvInfo?.p2pMarketConfigModel?.symbol ?? '')
            ?.displayName ??
        '';
    return Scaffold(
        appBar: MSXJCAppBar(title: context.l10n().ad_detail),
        body: Column(children: [
          Expanded(
              child: SingleChildScrollView(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                Container(
                    margin: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 10),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                        border: Border.all(
                          color:
                              context.cvColors().bgStrokeTertiaryLine, // 边框颜色
                          width: 1.0, // 边框宽度
                        ),
                        color: context.cvColors().bgFirst,
                        borderRadius: BorderRadius.circular(8)),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(height: 10),
                          Row(
                            children: [
                              Text(
                                widget.inputAdvInfo?.side == MSXP2pSide.buy
                                    ? context.l10n().asset_seed_buy
                                    : context.l10n().asset_seed_sell,
                                style: context.font18().copyWith(
                                    color: context.cvColors().green,
                                    fontWeight: MSXFontWeightXT.medium2),
                              ),
                              SizedBox(width: 2),
                              Text(
                                widget.inputAdvInfo?.p2pMarketConfigModel
                                        ?.market
                                        ?.toUpperCase()
                                        .replaceAll('_', '/') ??
                                    "",
                                style: context.font18().copyWith(
                                    color: context
                                        .cvColors()
                                        .textFirst,
                                    fontWeight: MSXFontWeightXT.medium2),
                              ),
                            ],
                          ),
                          SizedBox(height: 10),
                          //根据传出的购买出售类型判断购买数量、出售数量
                          _itemContainer(
                            context,
                            widget.inputAdvInfo?.side == MSXP2pSide.buy
                                ? context.l10n().buy_amount
                                : context.l10n().sell_quantity,
                            "${widget.inputAdvInfo?.amount ?? ""} $unit",
                          ),
                          Visibility(
                            visible: widget.inputAdvInfo?.fee
                                    ?.doubleSubmit()
                                    .toDouble() !=
                                0,
                            child: _itemContainer(
                              context,
                              context.l10n().registration_fee,
                              '${widget.inputAdvInfo?.fee ?? ''} $unit',
                              hintIconTap: () {
                                var feeValue =
                                    (widget.inputAdvInfo?.side == MSXP2pSide.buy
                                            ? widget
                                                .inputAdvInfo
                                                ?.p2pMarketConfigModel
                                                ?.makerBuyFee
                                            : widget
                                                .inputAdvInfo
                                                ?.p2pMarketConfigModel
                                                ?.makerSellFee) ??
                                        '0';
                                var value =
                                    '${(Decimal.parse(feeValue) * Decimal.fromInt(100)).toString().toDecimalString()}%';
                                String content =
                                    (widget.inputAdvInfo?.side == MSXP2pSide.buy
                                            ? context.l10n().fee_note
                                            : context.l10n().fee_sell_note_tips)
                                        .format([value]);
                                showBasicDialog(
                                    context: context,
                                    title: context.l10n().registration_fee,
                                    content: content,
                                    positiveText: context.l10n().jc_i_know);
                              },
                            ),
                          ),
                          //单笔限额
                          _itemContainer(context, context.l10n().single_limit,
                              "${widget.inputAdvInfo?.minTradeAmount?.toDecimalString()}$unit - ${widget.inputAdvInfo?.maxTradeAmount?.toDecimalString()}$unit"),
                          //定价方式
                          _itemContainer(
                              context,
                              context.l10n().pricing,
                              widget.inputAdvInfo?.pricingMethod ==
                                      MSXP2pPricingMethod.fixed
                                  ? context.l10n().fixed_price
                                  : context.l10n().floating_price),
                          //固定价格显示，浮动价格不显示，显示根据传出的购买出售类型判断购买价格、出售价格
                          if (widget.inputAdvInfo?.pricingMethod ==
                              MSXP2pPricingMethod.fixed)
                            _itemContainer(
                                context,
                                widget.inputAdvInfo?.side == MSXP2pSide.buy
                                    ? context.l10n().buy_price
                                    : context.l10n().otc_sell_price,
                                "${widget.inputAdvInfo?.price?.toDecimalString() ?? ""} ${widget.inputAdvInfo?.p2pMarketConfigModel?.currency?.toUpperCase() ?? ""}"),
                          //定价方式为浮动价格时显示以下内容
                          if (widget.inputAdvInfo?.pricingMethod ==
                              MSXP2pPricingMethod.float)
                            Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  //浮动方式
                                  _itemContainer(
                                      context,
                                      context.l10n().floating_type,
                                      widget.inputAdvInfo?.floatingMode ==
                                              MSXP2pFloatingMode.ratio
                                          ? context.l10n().floating_rate
                                          : context.l10n().floating_money),
                                  //浮动比例或者浮动价格
                                  _itemContainer(
                                      context,
                                      widget.inputAdvInfo?.floatingMode ==
                                              MSXP2pFloatingMode.ratio
                                          ? context.l10n().floating_rate
                                          : context.l10n().floating_money,
                                      widget.inputAdvInfo?.floatingMode ==
                                              MSXP2pFloatingMode.ratio
                                          ? "${widget.inputAdvInfo?.floatRate?.toDecimalString() ?? ""} %"
                                          : "${widget.inputAdvInfo?.floatPrice?.toDecimalString() ?? ""} ${widget.inputAdvInfo?.p2pMarketConfigModel?.currency?.toUpperCase() ?? ""}"),
                                  //显示根据传出的购买出售类型判断购买价格、出售价格
                                  _itemContainer(
                                      context,
                                      widget.inputAdvInfo?.side == MSXP2pSide.buy
                                          ? context.l10n().buy_price
                                          : context.l10n().otc_sell_price,
                                      "${widget.inputAdvInfo?.price?.toDecimalString() ?? ""} ${widget.inputAdvInfo?.p2pMarketConfigModel?.currency?.toUpperCase() ?? ""}"),
                                  //隐藏价格
                                  Visibility(
                                    visible:
                                        widget.inputAdvInfo?.hidePrice != '0' &&
                                            widget.inputAdvInfo?.hidePrice
                                                    .isNotNullOrEmpty ==
                                                true,
                                    child: _itemContainer(
                                        context,
                                        context.l10n().hidden_price,
                                        "${widget.inputAdvInfo?.hidePrice?.toDecimalString() ?? ""} ${widget.inputAdvInfo?.p2pMarketConfigModel?.currency?.toUpperCase() ?? ""}"),
                                  ),
                                ]),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.l10n().third_pay_method,
                                style: context.h3().copyWith(
                                    color: context
                                        .cvColors()
                                        .textDisable),
                              ),
                              Expanded(
                                child: Align(
                                  alignment: Alignment.centerRight,
                                  child: Wrap(
                                    spacing: 15.0, // 子组件之间的水平间距
                                    runSpacing: 15.0, // 行之间的垂直间距
                                    children: List<Widget>.generate(
                                        widget.inputAdvInfo?.payList?.length ??
                                            0, (int index) {
                                      return _getPayListItem(
                                          iconUrl: widget.inputAdvInfo
                                              ?.payList?[index].icon,
                                          payName: widget.inputAdvInfo
                                              ?.payList?[index].payName);
                                    }),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 15),
                          Container(
                            color: context.cvColors().divideFirstLine,
                            height: 1,
                            width: double.infinity,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            widget.inputAdvInfo?.memo ?? "",
                            style: context.h3(),
                          ),
                          const SizedBox(height: 5),
                        ])),
                Container(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n().otc_issue_hint,
                        style: context.h7(),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        context.l10n().otc_issue_hint1,
                        style: context.h4(),
                      ),
                      //固定价格不显示
                      if (widget.inputAdvInfo?.pricingMethod ==
                          MSXP2pPricingMethod.float)
                        Text(
                          context.l10n().otc_issue_hint2,
                          style: context.h4(),
                        ),
                    ],
                  ),
                ),
              ]))),
          Container(
              margin: EdgeInsets.fromLTRB(16, 14, 16, Platform.isIOS ? 30 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MSXCheckboxWithText(
                    isChecked: checked,
                    cbAfter: Text(context.l10n().ads_up,
                        style: context.font14().copyWith(
                            height: 1,
                            color: context.cvColors().textSecond,
                            fontWeight: MSXFontWeightXT.medium)), //全选
                    onChange: (value) {
                      setState(() {
                        checked = !checked;
                      });
                      ;
                    },
                  ),
                  const SizedBox(height: 10),
                  MSXRoundedButton(
                    context.l10n().submint,
                    onPressed: _submitApplication,
                    height: 48,
                    textColor: context.cvColors().textWhite,
                    backgroundColor: context.cvColors().main,
                    borderRadius: 24,
                  ),
                  SizedBox(height: Platform.isIOS ? 20 : 4),
                ],
              )),
        ]));

    // Container(
    //   margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
    //   padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    //   height: double.infinity,
    //   child: Column(
    //     crossAxisAlignment: CrossAxisAlignment.start,
    //     children: [
    //       Expanded(
    //           child: SingleChildScrollView(
    //         child: Column(
    //           crossAxisAlignment: CrossAxisAlignment.start,
    //           children: [
    //             const SizedBox(height: 15),
    //             Container(
    //                 height: 2,
    //                 width: MediaQuery.of(context).size.width,
    //                 decoration: BoxDecoration(
    //                   border: RDottedLineBorder(
    //                     dottedLength: 10,
    //                     dottedSpace: 10,
    //                     bottom: BorderSide(
    //                       color: context.cvColors().inputBackground,
    //                     ),
    //                   ),
    //                 )),
    //             const SizedBox(height: 15),
    //
    //           ],
    //         ),
    //       )),
    //
    //     ],
    //   ),
    // )
    // ])
    // );
  }

  Widget _itemContainer(
    BuildContext context,
    String leftText,
    String rightText, {
    VoidCallback? hintIconTap,
  }) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              leftText,
              style: context
                  .h3()
                  .copyWith(color: context.cvColors().textDisable),
            ),
            Visibility(
                visible: hintIconTap != null,
                child: InkWell(
                  onTap: () {
                    hintIconTap?.call();
                  },
                  child: Container(
                    padding: const EdgeInsets.only(left: 4, right: 6),
                    child: SvgPicture.asset(
                        context.asset(MsximageAsset.assetSvgMsxSpotInfoIcon),
                        width: 14,
                        height: 14),
                  ),
                )),
            Expanded(
              child: Text(
                rightText,
                textAlign: TextAlign.end,
                style: context.h3(),
              ),
            )
          ],
        ),
        const SizedBox(height: 15),
      ],
    );
  }

  Widget _getPayListItem({String? iconUrl, String? payName}) {
    return IntrinsicWidth(
      child: Row(
        children: [
          SizedBox(width: 23, height: 23, child: MSXJCNetWorkImage(iconUrl!)),
          const SizedBox(width: 10),
          Text(
            payName ?? "",
            style: context.h7(),
          ),
        ],
      ),
    );
  }
}

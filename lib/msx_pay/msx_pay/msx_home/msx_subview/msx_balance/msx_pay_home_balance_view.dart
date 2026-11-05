import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_utils.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_provider.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_select_fiat_currency.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_balance_model.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_pay_home_controller.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';

import 'package:msx/msx_pay/msx_pay/msx_home/msx_common/msx_cexpay_commons.dart';

class MSXPayHomeBalanceView extends ConsumerStatefulWidget {
  final VoidCallback? rechargeOnTap;
  final VoidCallback? totalAssetsOnTap;
  static MSXPayHomeController? myController;
  final Color? bgColor;
  final double bottomSize;
  final double topSize;
  final VoidCallback? changeAssetStatus;

  final int type;
  final MSXWalletBalanceModel balanceModel;

  static void update() {
    myController?.update();
  }

  const MSXPayHomeBalanceView(
      {super.key,
      required this.balanceModel,
      required this.changeAssetStatus,
      this.rechargeOnTap,
      this.totalAssetsOnTap,
      this.bgColor,
      this.bottomSize = 32,
      this.topSize = 28,
      this.type = MSX_PAY_HOME});

  @override
  ConsumerState<MSXPayHomeBalanceView> createState() => MSX_JuPayHomeBalanceViewState();
}

class MSX_JuPayHomeBalanceViewState extends ConsumerState<MSXPayHomeBalanceView> {
  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          color: context.cvColors().bgFirst,
          height: (108 + widget.bottomSize + widget.topSize),
        ),
        Container(
            height: (108 + widget.bottomSize + widget.topSize),
            padding: EdgeInsets.only(
                top: widget.topSize, bottom: widget.bottomSize, left: 16, right: 16),
            decoration: BoxDecoration(
              color: widget.bgColor ?? context.cvColors().grayBg,
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(24),
                bottomRight: Radius.circular(24),
              ),
            ),
            child: _buildBalanceWidget())
      ],
    );
  }

  Widget _buildBalanceWidget() {
    return Obx(
      () => Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 32,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Row(
                        children: [
                          InkWell(
                              onTap: () {
                                if (widget.type == MSX_PAY_HOME) widget.totalAssetsOnTap?.call();
                              },
                              child: Text.rich(
                                TextSpan(
                                  style: context.cvColors().textFirst.s14W400,
                                  children: [
                                    TextSpan(text: context.l10n().home_total_asset),
                                    const WidgetSpan(
                                      child: SizedBox(width: 4),
                                    ),
                                    if (widget.type == MSX_PAY_HOME)
                                      WidgetSpan(
                                        alignment: PlaceholderAlignment.middle,
                                        child: SvgPicture.asset(
                                          context.asset(
                                              MsximageAsset.assetSvgMsxJupayRightArrow16x16WithPaddingMin,
                                              noDark: true),
                                          width: 20,
                                          height: 20,
                                          colorFilter: ColorFilter.mode(
                                            context.cvColors().textFirst,
                                            BlendMode.srcIn,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              )),
                        ],
                      ),
                      if (widget.type == MSX_PAY_HOME)
                        InkWell(
                            onTap: () {
                              widget.rechargeOnTap?.call();
                            },
                            child: Container(
                              height: 32,
                              alignment: AlignmentDirectional.center,
                              padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
                              decoration: BoxDecoration(
                                color: context.cvColors().main,
                                borderRadius: BorderRadius.circular(19),
                              ),
                              child: Text(
                                context.l10n().home_add_founds,
                                style: context.cvColors().white.s14W500,
                              ),
                            ))
                    ],
                  ),
                ),
                if (widget.type == MSX_PAY_HOME)
                  const SizedBox(
                    height: 12,
                  ),
                InkWell(
                    onTap: () {
                      widget.changeAssetStatus?.call();
                    },
                    child: SizedBox(
                        height: 48,
                        child: Align(
                            alignment: Alignment.center,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Flexible(
                                    child: AutoSizeText(
                                  widget.balanceModel.isShowAsset.value
                                      ? widget.balanceModel.totalAssetsAmount.value
                                      : getHideAssetText(),
                                  style: context.cvColors().textFirst.s40W600,
                                  softWrap: false,
                                  overflow: TextOverflow.ellipsis,
                                  minFontSize: 8,
                                  maxLines: 1,
                                  strutStyle: const StrutStyle(
                                    forceStrutHeight: true,
                                    fontSize: 40.0,
                                    fontWeight: MSXFontWeightXT.w600,
                                    height: 1,
                                  ),
                                )),
                                const SizedBox(width: 4),
                                InkWell(
                                  onTap: () {
                                    showJCModalBottomSheet(
                                        context, null, const MSXWalletSelectFiatCurrency(), 520);
                                  },
                                  child: Row(
                                    children: [
                                      Text(
                                        widget.balanceModel.coinCovert.value.toUpperCase(),
                                        style: context.font14().copyWith(
                                            color: context.cvColors().textFirst,
                                            fontWeight: FontWeight.w500,
                                            height: 20 / 14),
                                        strutStyle: const StrutStyle(forceStrutHeight: true),
                                      ),
                                      const SizedBox(
                                        width: MSXUIConstants.px_2,
                                      ),
                                      SvgPicture.asset(
                                        width: 20,
                                        height: 20,
                                        context.asset(MsximageAsset.assetSvgMsxIconsSelectCurrencyDown,
                                            noDark: true),
                                        colorFilter: ColorFilter.mode(
                                            context.cvColors().textFirst, BlendMode.srcIn),
                                      )
                                    ],
                                  ),
                                ),
                              ],
                            )))),
                Text(
                  widget.balanceModel.isShowAsset.value
                      ? "≈${getFiatSymbol(widget.balanceModel.fiatConvert.value)}${widget.balanceModel.totalAssetsConvertAmount.value}"
                      : "≈${getFiatSymbol(widget.balanceModel.fiatConvert.value)}${getHideAssetText()}",
                  style: context.cvColors().textSecond.s12W400,
                ),
              ],
            ),
          ),
          const SizedBox(
            width: 6,
          ),
        ],
      ),
    );
  }
}

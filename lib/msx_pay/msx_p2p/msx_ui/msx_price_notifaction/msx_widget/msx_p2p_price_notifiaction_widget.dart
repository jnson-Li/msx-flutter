import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_price_notifaction/msx_model/msx_p2p_price_notify_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_price_notifaction/msx_p2p_price_create_notification_page.dart';

class MSXP2pPriceNotificationTipWidget extends StatelessWidget {
  const MSXP2pPriceNotificationTipWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: context.cvColors().layerCard,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, // 左对齐
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('·',
                    style: context.font14().copyWith(
                          fontWeight: MSXFontWeightXT.bold,
                          color: context.cvColors().textThird,
                        )),
                const SizedBox(width: 4), // 点和正文间距
                Expanded(
                  child: Text(
                    context.l10n().c2c_alert_expire,
                    style: context.font12().copyWith(
                          height: 16 / 12,
                          fontWeight: MSXFontWeightXT.regular,
                          color: context.cvColors().textThird,
                        ),
                    softWrap: true,
                  ),
                ),
              ],
            ),
            const SizedBox(
              height: 4,
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('·',
                    style: context.font14().copyWith(
                          fontWeight: MSXFontWeightXT.bold,
                          color: context.cvColors().textThird,
                        )),
                const SizedBox(width: 4), // 点和正文间距
                Expanded(
                  child: Text(
                    context.l10n().c2c_alert_create_tip,
                    style: context.font12().copyWith(
                          height: 16 / 12,
                          fontWeight: MSXFontWeightXT.regular,
                          color: context.cvColors().textThird,
                        ),
                    softWrap: true,
                  ),
                ),
              ],
            ),
            const SizedBox(
              height: 4,
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('·',
                    style: context.font14().copyWith(
                          fontWeight: MSXFontWeightXT.bold,
                          color: context.cvColors().textThird,
                        )),
                const SizedBox(width: 4), // 点和正文间距
                Expanded(
                  child: Text(
                    context.l10n().c2c_alert_limit,
                    style: context.font12().copyWith(
                          height: 16 / 12,
                          fontWeight: MSXFontWeightXT.regular,
                          color: context.cvColors().textThird,
                        ),
                    softWrap: true,
                  ),
                ),
              ],
            ),
          ],
        ));
  }
}

class MSXP2pPriceNotificationCellWidget extends StatefulWidget {
  final MSXP2pPriceNotifyModel priceNotify;
  final void Function(MSXP2pPriceNotifyModel priceNotify)? removeClickedCallBack;

  MSXP2pPriceNotificationCellWidget(
      {super.key,
      required this.priceNotify,
      this.removeClickedCallBack = null});

  @override
  State<MSXP2pPriceNotificationCellWidget> createState() =>
      MSX_P2pPriceNotificationCellWidgetState();
}

class MSX_P2pPriceNotificationCellWidgetState
    extends State<MSXP2pPriceNotificationCellWidget> {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 78 + 13 + 4,
      child: Container(
        padding: const EdgeInsets.all(16),
        height: 78 + 4,
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border:
              Border.all(color: context.cvColors().borderSubtle, width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  '${widget.priceNotify.crypto?.toUpperCase()}/${widget.priceNotify.fiat?.toUpperCase()}',
                  style: context.font16().copyWith(
                        height: 22 / 16,
                        fontWeight: MSXFontWeightXT.medium2,
                        color: context.cvColors().textFirst,
                      ),
                ),
                Expanded(
                  child: Container(),
                ),
                InkWell(
                  onTap: () {
                    widget.removeClickedCallBack?.call(widget.priceNotify);
                  },
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: SvgPicture.asset(
                      context.asset(MsximageAsset.assetSvgMsxP2pPriceNotiDel,
                          noDark: true),
                      width: 16,
                      height: 16,
                      colorFilter: ColorFilter.mode(
                          context.cvColors().textFirst, BlendMode.srcIn),
                    ),
                  ),
                )
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  widget.priceNotify.tradeType == MSXTradeType.buy.index
                      ? context.l10n().flutter_buy
                      : context.l10n().flutter_sell,
                  style: context.font12().copyWith(
                        height: 20 / 12,
                        fontWeight: MSXFontWeightXT.medium,
                        color:
                            widget.priceNotify.tradeType == MSXTradeType.buy.index
                                ? context.cvColors().textSuccess
                                : context.cvColors().textError,
                      ),
                ),
                const SizedBox(
                  width: 4,
                ),
                Text(
                  widget.priceNotify.tradeType == MSXTradeType.buy.index
                      ? context.l10n().c2c_price_below
                      : context.l10n().c2c_price_above,
                  style: context.font12().copyWith(
                      fontWeight: MSXFontWeightXT.regular,
                      height: 20 / 12,
                      color: context.cvColors().textFirst),
                ),
                const SizedBox(
                  width: 4,
                ),
                Text(
                  '${widget.priceNotify.price}',
                  style: context.font12().copyWith(
                      fontWeight: MSXFontWeightXT.medium,
                      height: 20 / 12,
                      color: context.cvColors().textFirst),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}

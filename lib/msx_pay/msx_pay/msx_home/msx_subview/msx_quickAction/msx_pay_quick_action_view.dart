import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_feature_item.dart';

class MSXPayQuickActionView extends StatelessWidget {
  final Function(MSXPayFeatureItem actionItem) onActionTap;

  const MSXPayQuickActionView({super.key, required this.onActionTap});

  List<MSXPayFeatureItem> get features => [
        MSXPayFeatureItem(
            iconPath: MsximageAsset.assetSvgMsxJupayScan,
            label: 'scan',
            id: MSXPayFeatureId.scan,
            i18nNameBuilder: (context) => context.l10n().msx_pay_qr_scan),
        MSXPayFeatureItem(
            iconPath: MsximageAsset.assetSvgMsxJupayTransfer,
            label: 'transfer',
            id: MSXPayFeatureId.transfer,
            i18nNameBuilder: (context) => context.l10n().msx_pay_transfer),
        MSXPayFeatureItem(
            iconPath: MsximageAsset.assetSvgMsxJupayFiatDeposit,
            label: 'fiat_deposit',
            id: MSXPayFeatureId.savo,
            i18nNameBuilder: (context) => context.l10n().msx_pay_home_fiat_deposit),
        MSXPayFeatureItem(
            iconPath: MsximageAsset.assetSvgMsxHomeVajraMore,
            label: 'more',
            id: MSXPayFeatureId.more,
            i18nNameBuilder: (context) => context.l10n().more),
        // MSXPayFeatureItem(
        //     iconPath: MsximageAsset.assetSvgMsxJupayDeposit,
        //     label: 'deposit',
        //     id: MSXPayFeatureId.topup,
        //     i18nNameBuilder: (context) => context.l10n().jupay_recharge),
        // MSXPayFeatureItem(
        //     iconPath: MsximageAsset.assetSvgMsxJupayRecevie,
        //     label: 'receipt',
        //     id: MSXPayFeatureId.receive,
        //     i18nNameBuilder: (context) => context.l10n().jupay_receipt),
        // MSXPayFeatureItem(
        //     iconPath: MsximageAsset.assetSvgMsxJupayDeposit,
        //     label: 'deposit',
        //     id: MSXPayFeatureId.topup,
        //     i18nNameBuilder: (context) => context.l10n().jupay_recharge),
        //
        // MSXPayFeatureItem(
        //     iconPath: MsximageAsset.assetSvgMsxJupayFiatDeposit,
        //     label: 'fiat_deposit',
        //     id: MSXPayFeatureId.savo,
        //     i18nNameBuilder: (context) => context.l10n().jupay_home_fiat_deposit),
        // MSXPayFeatureItem(
        //     iconPath: MsximageAsset.assetSvgMsxJupayFiatDeposit,
        //     label: 'remittance',
        //     id: MSXPayFeatureId.remittance,
        //     i18nNameBuilder: (context) => context.l10n().jupay_remiitance),
        //
        // MSXPayFeatureItem(
        //     iconPath: MsximageAsset.assetSvgMsxJupayOrderRecord,
        //     label: 'order',
        //     id: MSXPayFeatureId.order,
        //     i18nNameBuilder: (context) => context.l10n().jupay_home_order_record),

        // MSXPayFeatureItem(
        //   iconPath: MsximageAsset.assetSvgMsxJupayRedPacket,
        //   label: 'red_packet',
        //   id: MSXPayFeatureId.redPacket,
        //   i18nNameBuilder: (context) => context.l10n().jupay_red_packet,
        // ),
      ];

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final itemWidth = (screenWidth - 40) / 4;
    return Container(
      color: context.cvColors().bgFirst,
      width: double.infinity,
      padding: const EdgeInsets.only(top: 30, bottom: 8),
      // height: 82,
      // 整行固定高度
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(4, (index) {
          final item = features[index];
          return Expanded(
            child: InkWell(
              onTap: () => onActionTap(item),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                width: itemWidth,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 28,
                      height: 28,
                      child: SvgPicture.asset(context.asset(item.iconPath)),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      height: 32,
                      alignment: Alignment.topCenter,
                      child: Text(
                        item.i18nNameBuilder?.call(context) ?? item.label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: context.cvColors().textFirst.s12W500,
                      ),
                    )
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );

    // return Container(
    //   color: context.cvColors().bgFirst,
    //   width: double.infinity,
    //   child: Wrap(
    //     spacing: 24,
    //     runSpacing: 0,
    //     children: features.map((item) {
    //       return SizedBox(
    //         width: itemWidth,
    //         height: 76, // 固定 item 高度
    //         child: InkWell(
    //           onTap: () => onActionTap(item),
    //           child: Column(
    //             mainAxisAlignment: MainAxisAlignment.center, // 垂直居中
    //             children: [
    //               SizedBox(
    //                 width: 28,
    //                 height: 28,
    //                 child: SvgPicture.asset(context.asset(item.iconPath)),
    //               ),
    //               const SizedBox(height: 8), // 图片和文字的间距
    //               Text(
    //                 item.i18nNameBuilder?.call(context) ?? item.label,
    //                 textAlign: TextAlign.center,
    //                 maxLines: 1,
    //                 overflow: TextOverflow.ellipsis,
    //                 style: context.font12().copyWith(
    //                       color: context.cvColors().textFirst,
    //                     ),
    //               ),
    //             ],
    //           ),
    //         ),
    //       );
    //     }).toList(),
    //   ),
    // );
  }
}

class MSX_ActionItem {
  final String label;
  final IconData icon;

  MSX_ActionItem(this.label, this.icon);
}

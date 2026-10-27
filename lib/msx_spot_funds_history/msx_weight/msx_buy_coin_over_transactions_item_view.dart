import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXBuyCoinOverTransactionsItemView extends StatelessWidget {
  const MSXBuyCoinOverTransactionsItemView(
      {super.key,
        required this.coinName,
        required this.time,
        required this.amount,
        required this.count,
        required this.status,
        required this.itemTap,
        required this.type,
        required this.symbol,
        required this.dealType});

  final String dealType;
  final String coinName;
  final String time;
  final String amount;
  final String count;
  final String status;
  final String symbol;

  //1：场外交易 2：第三方支付
  final int type;
  final VoidCallback itemTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        //跳转详情页面
        itemTap.call();
      },
      child: Padding(
        padding: const EdgeInsets.only(left: 20, right: 20, top: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          dealType,
                          style: context.font16().copyWith(
                              color: dealType == context.l10n().asset_seed_buy
                                  ? context.cvColors().positive
                                  : context.cvColors().negative,
                              fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(width: 5),
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(
                            coinName,
                            style: context.font16().copyWith(
                                color: context.cvColors().textFirst,
                                fontWeight: FontWeight.w500),
                          ),
                        )
                      ],
                    ),
                    const SizedBox(
                      height: MSXUIConstants.px_6,
                    ),
                    Text(
                      time,
                      style: context.font12().copyWith(
                          color: context.cvColors().textSecond),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Text(
                      status,
                      style: context.font14().copyWith(
                          color: context.cvColors().textSecond),
                      strutStyle: const StrutStyle(forceStrutHeight: true),
                    ),
                    if (type == 1)
                      SvgPicture.asset(
                        context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight,
                            noDark: true),
                        colorFilter: ColorFilter.mode(
                            context.cvColors().textDisable,
                            BlendMode.srcIn),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            //   Text(
            //     context.l10n().status,
            //     style: context
            //         .h4()
            //         .copyWith(color: context.cvColors().textDisable),
            //   ),
            // ]),
            // const SizedBox(height: 12),

            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(
                "${context.l10n().red_packet_total_amount}",
                style: context.font14().copyWith(
                    color: context.cvColors().textSecond),
              ),
              Text(
                '$symbol $amount',
                style: context.font14().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: FontWeight.w500),
              ),
            ]),
            const SizedBox(height: 10),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(
                "${context.l10n().count}",
                style: context.font14().copyWith(
                    color: context.cvColors().textSecond),
              ),
              Text(
                '$count $coinName',
                style: context.font14().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: FontWeight.w500),
              ),
            ]),

            const SizedBox(height: 16),
            MSXCommonDividerLine(
              color: context.cvColors().divideSecondLine,
            )
          ],
        ),
      ),
    );
  }
}

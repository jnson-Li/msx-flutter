import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXBillHomeMarketShimmer extends StatelessWidget {
  const MSXBillHomeMarketShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    const crossAxisCount = 2;
    const mainAxisSpacing = 12.0;
    const itemHeight = 80;
    final itemWidth = (MediaQuery.of(context).size.width - 16 * 2 - 12) / 2.0;
    const crossAxisSpacing = 12.0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l10n().wallet_go_trade,
              style: context.h2().copyWith(
                    fontWeight: MSXFontWeightXT.medium2,
                  )),
          const SizedBox(
            height: 6,
          ),
          GridView.builder(
            shrinkWrap: true,
            itemCount: 2,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.all(0),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              mainAxisSpacing: mainAxisSpacing,
              crossAxisSpacing: crossAxisSpacing,
              childAspectRatio: itemWidth / itemHeight,
            ),
            itemBuilder: (context, index) {
              return getTickerWidget(context);
            },
          ),
        ],
      ),
    );
  }

  Widget getTickerWidget(BuildContext context) {
    final cardColor = context.cvColors().layerCard;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 0, 8),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(5),
          color: cardColor),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('BTC',
                  style: context.h3().copyWith(
                        fontWeight: MSXFontWeightXT.medium2,
                      )).intoShimmer(context, bgColor: cardColor),
              const SizedBox(width: 4),
              Text('/USDT',
                  style: context.h4().copyWith(
                        fontWeight: MSXFontWeightXT.medium2,
                      )).intoShimmer(context, bgColor: cardColor),
            ],
          ),
          Text('10000',
              style: context.h2().copyWith(
                    fontWeight: MSXFontWeightXT.medium2,
                  )).intoShimmer(context, bgColor: cardColor),
          Text('10%',
                  style: context.h4().copyWith(
                      fontWeight: MSXFontWeightXT.medium2,
                      color: context.cvColors().positive))
              .intoShimmer(context, bgColor: cardColor),
        ],
      ),
    );
  }
}

class MSXBillDepositeShimmer extends StatelessWidget {
  const MSXBillDepositeShimmer({super.key});

  Widget getDeatil(BuildContext context) {
    double sWidth = MediaQuery.of(context).size.width;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              'USDT',
              style: context
                  .h8()
                  .copyWith(color: context.cvColors().textSecond),
            ),
          ).intoShimmer(context),
          const SizedBox(
            width: 50,
          ),
          SizedBox(
            width: sWidth - 80 - 50 - 32,
            child: Text(
              softWrap: true,
              textAlign: TextAlign.end,
              "",
              style: context.h7(),
            ),
          ).intoShimmer(context)
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(
          height: 20,
        ),
        const SizedBox(
          width: 40,
          height: 40,
        ).intoShimmer(context),
        const SizedBox(
          height: 4,
        ),
        Text(
          "Success",
          style: context.h8().copyWith(
              color: context.cvColors().textFirst,
              fontWeight: MSXFontWeightXT.medium2),
        ).intoShimmer(context),
        const SizedBox(
          height: 10,
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          // crossAxisAlignment: CrossAxisAlignment.baseline,
          children: [
            SizedBox(
              width: 80,
              child: Text(
                '',
                style: context
                    .display3()
                    .copyWith(fontWeight: MSXFontWeightXT.medium2),
              ),
            ).intoShimmer(context),
            const SizedBox(
              width: 4,
            ),
            SizedBox(
              width: 40,
              child: Text(
                "",
                style: context
                    .display3()
                    .copyWith(fontWeight: MSXFontWeightXT.medium2),
              ),
            ).intoShimmer(context),
          ],
        ),
        const SizedBox(
          height: 4,
        ),
        Text(
          context.l10n().wallet_withdraw_can_amount_title,
          style: context.h4(),
        ).intoShimmer(context),
        const SizedBox(
          height: 30,
        ),
        Container(
          height: 6,
          color: context.cvColors().inputBackground,
        ),
        const SizedBox(
          height: 20,
        ),
        getDeatil(context),
        getDeatil(context),
        getDeatil(context),
        getDeatil(context),
        getDeatil(context),
        getDeatil(context),
        getDeatil(context),
        getDeatil(context),
        getDeatil(context),
      ],
    );
  }
}

class MSXWalletSpotBillShimmer extends StatelessWidget {
  const MSXWalletSpotBillShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n().wallet_recharge,
                    style:
                        context.h7().copyWith(fontWeight: MSXFontWeightXT.medium2),
                  ).intoShimmer(context),
                  const SizedBox(
                    height: 10,
                  ),
                  Text(
                    '2020/02/02 10:30:00',
                    style: context.h5(),
                  ).intoShimmer(context),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    children: [
                      Text(
                        '100',
                        style: context.h7(),
                      ),
                    ],
                  ).intoShimmer(context),
                  const SizedBox(
                    height: 10,
                  ),
                  Text(
                    'Remark',
                    style: context.h5().copyWith(
                        fontWeight: MSXFontWeightXT.medium,
                        color: context.cvColors().textFirst),
                  ).intoShimmer(context),
                ],
              ),
            ],
          ),
        ),
        Container(
          height: 1,
          color: context.cvColors().inputBackground,
        )
      ],
    );
  }
}

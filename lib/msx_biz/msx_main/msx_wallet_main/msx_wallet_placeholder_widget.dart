import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_spot_item.dart';

class MSXWalletShimmerWidget extends StatelessWidget {
  final int rowNum;
  /// 1.资金账户  2理财
  final int? type;

  const MSXWalletShimmerWidget({super.key, required this.rowNum, this.type});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: [
        const SizedBox(height: 4),
        Container(width: 130, height: 20, color: context.cvColors().white)
            .intoShimmer(context),
        const SizedBox(height: 10),
        Container(width: 120, height: 20, color: context.cvColors().white)
            .intoShimmer(context),
        const SizedBox(height: 10),
        Container(width: 160, height: 20, color: context.cvColors().white)
            .intoShimmer(context),
        const SizedBox(height: 4),
         SizedBox(
          height: (type==1)?26:44,
        ),
        Visibility(
            visible: type==2,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                    Container(
                      height: 16,
                      width: 48,
                      color: context.cvColors().white,
                    ).intoShimmer(context),
                    const SizedBox(
                      height: MSXUIConstants.px_4,
                    ),
                    Container(
                      height: 16,
                      width: 48,
                      color: context.cvColors().white,
                    ).intoShimmer(context),
                    const SizedBox(
                      height: MSXUIConstants.px_4,
                    ),
                    Container(
                      height: 16,
                      width: 48,
                      color: context.cvColors().white,
                    ).intoShimmer(context),
                    const SizedBox(height: 26,),
                  ],),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                    Container(
                      height: 16,
                      width: 48,
                      color: context.cvColors().white,
                    ).intoShimmer(context),
                    const SizedBox(
                      height: MSXUIConstants.px_4,
                    ),
                    Container(
                      height: 16,
                      width: 48,
                      color: context.cvColors().white,
                    ).intoShimmer(context),
                    const SizedBox(
                      height: MSXUIConstants.px_4,
                    ),
                    Container(
                      height: 16,
                      width: 48,
                      color: context.cvColors().white,
                    ).intoShimmer(context),
                    const SizedBox(height: 26,),
                  ],),
                )
              ],
            )
        ),
        List.generate(
          rowNum,
          (index) => Expanded(
            child: Center(
              child: Column(
                children: [
                  Container(
                    height: 32,
                    width: 32,
                    color: context.cvColors().white,
                  ).intoShimmer(context),
                  const SizedBox(
                    height: MSXUIConstants.px_6,
                  ),
                  Container(
                    height: 12,
                    width: 32,
                    color: context.cvColors().white,
                  ).intoShimmer(context),
                ],
              ),
            ),
          ),
        ).intoRow(crossAxisAlignment: CrossAxisAlignment.start),
        const SizedBox(
          height: 26,
        ),
        List.generate(10, (index) => const MSXWalletSpotItemShimmerWidget())
            .intoColumn()
      ]
          .intoColumn(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.start,
          )
          .intoContainer(
            width: double.infinity,
            padding: const EdgeInsets.all(MSXUIConstants.commonPageMarginPro),
          ),
    );
  }
}

import 'package:msx/msx_common/msx_common_export.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_pay/msx_p2p/msx_utils/msx_p2p_utils.dart';
import 'package:msx/generated/jc_assets.dart';

///p2p列表为空的widget
class MSXP2pEmptyDataWidget extends StatelessWidget {
  const MSXP2pEmptyDataWidget(
      {super.key,
      this.coin,
      required this.thirdPartyTap,
      required this.ifEntrust});

  final String? coin;

  final VoidCallback thirdPartyTap;

  final bool ifEntrust;

  @override
  Widget build(BuildContext context) {
    return _getBody(context);
  }

  Widget _getBody(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 48, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            height: 60,
          ),
          Text(
            ifEntrust == false
                ? context.l10n().otc_no_data_tip
                : context.l10n().no_data,
            textAlign: TextAlign.center,
            style: context
                .font14()
                .copyWith(color: context.cvColors().textSecond),
          ),
          if (ifEntrust == false)
            Column(
              children: [
                const SizedBox(
                  height: 12,
                ),
                InkWell(
                  onTap: () {
                    pushToDeposit(coin: coin);
                  },

                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(context.l10n().recharge_now,
                          style: context
                              .font16()
                              .copyWith(color: context.cvColors().main)),
                      SizedBox(
                        width: MSXUIConstants.px_2,
                      ),
                      SvgPicture.asset(
                        context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight,
                            noDark: true),
                        colorFilter: ColorFilter.mode(
                            context.cvColors().main, BlendMode.srcIn),
                      )
                    ],
                  ),

                  // child: Container(
                  //   decoration: BoxDecoration(
                  //       // color: context.cvColors().mainA20,
                  //       border: Border.all(color: context.cvColors().main),
                  //       borderRadius: BorderRadius.circular(5)),
                  //   padding:
                  //       const EdgeInsets.symmetric(horizontal: 34, vertical: 8),
                  //   child: Text(context.l10n().recharge_now,
                  //       style: context.font16().copyWith(
                  //           height: 1, color: context.cvColors().main)),

                  // ),
                ),
                // const SizedBox(
                //   height: 48,
                // ),
                // Offstage(
                //   offstage: MSXP2pTemporaryVariables().limitThirdParty,
                //   child: InkWell(
                //     onTap: () {
                //       thirdPartyTap.call();
                //     },
                //     child: Row(
                //       mainAxisSize: MainAxisSize.min,
                //       children: [
                //         Text(
                //           context.l10n().go_third_buy,
                //           style: context
                //               .h3()
                //               .copyWith(color: context.cvColors().main),
                //         ),
                //         const SizedBox(
                //           width: 4,
                //         ),
                //         SvgPicture.asset(MsximageAsset.assetSvgMsxP2pRightIcon)
                //       ],
                //     ),
                //   ),
                // )
              ],
            ),
        ],
      ),
    );
  }
}

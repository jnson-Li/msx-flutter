import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_wallets/msx_index.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/generated/jc_assets.dart';

//添加资金
class MSXTradeCoinsPage extends StatelessWidget {
  // 1.从资金(jupay)账户跳转过来
  final String? type;
  const MSXTradeCoinsPage({super.key, this.type});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const MSXJCAppBar(
        title: '  ',
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: getFounds(context),
      ),
    );
  }

//资产内容
  Widget getFounds(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSecondPart(context)
      ],
    );
  }
  _buildSecondPart(BuildContext context){
    return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n().existing_digital_assets,
            style:
            context.font18().copyWith(fontWeight: MSXUIConstants.fontWeight600),
          ),
          const SizedBox(
            height: 12,
          ),
          InkWell(
              onTap: () {
                context.push(MSXWalletsRouters.rechargCoinPath);
              },
              child: getTradeWidget(
                  context,
                  context.l10n().digital_currency_recharge,
                  context.l10n().digital_currency_recharge_des,
                  MsximageAsset.assetSvgMsxThirdPayRechargeCrypto)
          ),
        ]
    );
  }
//资产操作列表项
  Widget getTradeWidget(
      BuildContext context, String title, String content, String icon) {
    return Container(
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8.0),
          border: Border.all(
              width: 0.5, color: context.cvColors().divideSecondLine)),
      child: Padding(
        padding: const EdgeInsets.only(
            left: 14.0, top: 20.0, right: 14.0, bottom: 20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SvgPicture.asset(context.asset(icon)),
            const SizedBox(width: 10,),
            Expanded(
                child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: context
                      .font14()
                      .copyWith(fontWeight: MSXUIConstants.fontWeight500),
                ),
                const SizedBox(height: 4),
                Text(
                  content,
                  style: context
                      .font12()
                      .copyWith(color: context.cvColors().textThird),
                )
              ],
            )),
            SvgPicture.asset(context.assetNoDark(MsximageAsset.assetSvgMsxWalletsIconArrowRight),
                colorFilter: ColorFilter.mode(
                    context.cvColors().textThird, BlendMode.srcATop)),
          ],
        ),
      ),
    );
  }
}

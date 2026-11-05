import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_transfer/msx_enum/msx_transfer_account_enum.dart';
import 'package:msx/msx_wallets/msx_index.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/generated/jc_assets.dart';

//添加资金
class MSXTradeCoinsPage extends StatelessWidget {
  // 1.从资金(jupay)账户跳转过来
  String? type;
  MSXTradeCoinsPage({super.key, this.type});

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
        _buildFirstPart(context),
        // InkWell(
        //     onTap: () {
        //       pushThirdParty(context);
        //     },
        //     child: getTradeWidget(
        //         context,
        //         context.l10n().quick_buy_coin,
        //         context.l10n().quick_buy_coin_des,
        //         MsximageAsset.assetSvgMsxThirdPayQuickBuyCoin)),
        // SizedBox(
        //   height: 28,
        // ),
        _buildSecondPart(context)
      ],
    );
  }
  _buildFirstPart(BuildContext context){
    if (type != "1" && Global.channelConfigModel?.appConfig?.hideC2C == true) {
      return const SizedBox();
    }
    return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
          type == "1"
          ? context.l10n().to_recharge_msx_pay
              : context.l10n().future_digital_assets,
          style: context
              .font18()
              .copyWith(fontWeight: MSXUIConstants.fontWeight600)),
        const SizedBox(height: 12),
        InkWell(
          onTap: () {
          if (type == "1") {
            String path = MSXRouterManifest.transferMain(
              MSXTransferAccountTag.Spot.value,
              MSXTransferAccountTag.JuPay.value,
              "usdt",
              ""
            );
            context.push(path);
          } else {
            pushP2pTrading(context);
          }
        },
        child: getTradeWidget(
          context,
          type == "1"
            ? context.l10n().msx_pay_recharge_from_exchange
                : context.l10n().c2c_trade,
          type == "1"
          ? context.l10n().msx_pay_recharge_from_exchange_des
            : context.l10n().c2c_trade_des,
          MsximageAsset.assetSvgMsxJupayRecharge)
        ), 
          const SizedBox(height: 12)
        ]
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

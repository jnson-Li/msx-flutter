import 'package:flutter/material.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_routers_host.dart';
import 'package:msx/main.dart';

/// 股票页面添加余额弹出跨
Future showsStockAddBalanceDialog(
    BuildContext context, String title, String? coin,
    {String? symbol,
    MSXBizType? bizType,
    MSXSpotMarketConfig? currentSymbolConfig}) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      barrierColor: context.cvColors().toastBackground,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(MSXUIConstants.px_8))),
      builder: (context) {
        return MSXStockAddBalanceDialog(
          title: title,
          coin: coin,
          bizType: bizType,
          symbol: symbol,
          currentSymbolConfig: currentSymbolConfig,
        );
      });
}

class MSXStockAddBalanceDialog extends StatefulWidget {
  const MSXStockAddBalanceDialog(
      {super.key,
      this.title,
      this.coin,
      this.bizType,
      this.symbol,
      this.currentSymbolConfig});

  final String? title;
  final String? coin;
  final MSXBizType? bizType;
  final String? symbol;
  //当前市场配置
  final MSXSpotMarketConfig? currentSymbolConfig;

  @override
  State<StatefulWidget> createState() => MSXStockAddBalanceDialogState();
}

class MSXStockAddBalanceDialogState
    extends State<MSXStockAddBalanceDialog> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        child: Padding(
            padding: const EdgeInsets.fromLTRB(
              MSXUIConstants.px_16,
              0,
              MSXUIConstants.px_16,
              0,
            ),
            child: Column(
              children: [
                MSXCommonDialogHeaderWidget(
                  title: widget.title ?? '',
                  isShowCloseBtn: false,
                ),
                const SizedBox(
                  height: MSXUIConstants.px_20,
                ),
                if (Global.channelConfigModel?.appConfig?.showTransfer == true)
                  getItem(
                      img: MsximageAsset.assetSvgMsxSpotTransferIcon,
                      title: context.l10n().wallet_transfer_f, //划转
                      clickBack: () {
                        pushToTransfer(
                            to: 'EQUITY',
                            from: 'SPOT',
                            currency: 'USDT',
                            // currency: widget.coin,
                            symbol: widget.symbol);
                        Navigator.of(context).pop();
                      }),
                if (Global.channelConfigModel?.appConfig?.showTransfer == true)
                  const SizedBox(
                    height: MSXUIConstants.px_16,
                  ),
                getItem(
                    img: MsximageAsset.assetSvgMsxSpotStockConvertIcon,
                    title: context.l10n().exchange, //买币
                    clickBack: () {
                      context.push(MSXRouterManifest.stockConvert);
                      Navigator.of(context).pop();
                    }),
              ],
            ),
        ),
      ),
    );
  }

  Widget getItem(
      {required String img,
      required String title,
      required VoidCallback clickBack}) {
    return InkWell(
      onTap: () {
        clickBack();
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(MSXUIConstants.px_12, MSXUIConstants.px_16,
            MSXUIConstants.px_20, MSXUIConstants.px_16),
        height: MSXUIConstants.px_56,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(MSXUIConstants.px_12),
          border: Border.all(color: context.cvColors().borderSubtle),
          color: context.cvColors().bgFirst,
        ),
        child: Row(
          children: [
            SvgPicture.asset(
              context.asset(img, noDark: false),
              width: 28,
              height: 28,
            ),
            const SizedBox(
              width: 10,
            ),
            Text(
              title,
              style: context.cvColors().textFirst.s16W500,
            ),
          ],
        ),
      ),
    );
  }
}

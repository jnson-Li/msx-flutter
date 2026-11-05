import 'dart:io';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_constant.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import 'package:msx/msx_wallets/msx_index.dart';

import 'package:msx/msx_Routers.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_transfer/msx_enum/msx_transfer_account_enum.dart';

void showHomeAddFoundsBottomSheet(BuildContext context, {String? type}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    useSafeArea: false,
    barrierColor: context.cvColors().toastBackground,
    builder: (context) {
      return MSX_AddFoundSelectionContent(type: type);
    },
  );
}

class MSX_AddFoundSelectionContent extends StatefulWidget {
  const MSX_AddFoundSelectionContent({super.key, this.type});

  final String? type;

  @override
  State<MSX_AddFoundSelectionContent> createState() => MSX_AddFoundSelectionContentState();
}

class MSX_AddFoundSelectionContentState extends State<MSX_AddFoundSelectionContent> {
  @override
  void initState() {
    super.initState();
    // 充值方式选择弹层曝光埋点
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _trackDepositSelectLayerExposure();
    });
  }

  /// 充值方式选择弹层曝光埋点
  void _trackDepositSelectLayerExposure() {
    MSXHomeEventsTracker.trackDepositSelectLayerShow();
  }

  /// 充值方式选择弹层点击埋点
  void _trackDepositSelectLayerClick(String objId) {
    MSXHomeEventsTracker.trackDepositSelectLayerClick(objId: objId);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
        bottom: Platform.isAndroid,
        child: Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            decoration: BoxDecoration(
              color: context.cvColors().bgFirst,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  height: 6.0,
                ),
                SizedBox(
                  height: 3.0,
                  width: 31,
                  child: SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
                  ),
                ),
                const SizedBox(
                  height: 3.0,
                ),
                const SizedBox(
                  height: 14,
                ),
                // 标题
                Align(
                    child: Text(
                      widget.type == "1"
                          ? context.l10n().to_recharge_msx_pay
                          : context.l10n().existing_digital_assets,
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          height: 26 / 18,
                          color: context.cvColors().textFirst),
                    ),
                    alignment: AlignmentDirectional.centerStart),
                const SizedBox(
                  height: 20,
                ), // 内容选项
                Column(
                  children: [
                    _buildModeItem(
                      svgAsset: MsximageAsset.assetSvgMsxWalletsWalletDeposit,
                      title: context.l10n().digital_currency_recharge,
                      subtitle: context.l10n().digital_currency_recharge_des,
                      isSelected: false,
                      objId: MSXHomeElementIds.onChainDeposit,
                      onTap: () {
                        context.push(MSXWalletsRouters.rechargCoinPath);
                      },
                    ),
                     _buildC2C(),
                    // _buildModeItem(
                    //   svgAsset: MsximageAsset.assetSvgMsxWalletsWalletBuy,
                    //   title: context.l10n().quick_buy_coin,
                    //   subtitle: context.l10n().quick_buy_coin_des,
                    //   isSelected: false,
                    //   objId: MSXHomeElementIds.expressBuy,
                    //   onTap: () => pushThirdParty(context),
                    // ),
                    const SizedBox(height: 16),
                    Platform.isIOS ? const SizedBox(height: 20) : const SizedBox(height: 0),
                  ],
                ),
              ],
            ),
          ),
        ));
  }

  Widget _buildC2C(){
    if (Global.channelConfigModel?.appConfig?.hideC2C == true && widget.type != "1") {
      return const SizedBox();
    }
    return Column(
      children: [
        // 标题
        const SizedBox(height: 24), // 内容选项
        Align(
            child: Text(
              context.l10n().future_digital_assets,
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  height: 26 / 18,
                  color: context.cvColors().textFirst),
            ),
            alignment: AlignmentDirectional.centerStart),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsetsGeometry.only(bottom: 16),
          child:  _buildModeItem(
            svgAsset: MsximageAsset.assetSvgMsxWalletsWalletC2c,
            title: widget.type == "1"
            ? context.l10n().msx_pay_recharge_from_exchange
                : context.l10n().c2c_trade,
            subtitle: widget.type == "1"
            ? context.l10n().msx_pay_recharge_from_exchange_des
                : context.l10n().c2c_trade_des,
            isSelected: false,
            objId: MSXHomeElementIds.p2pTransactions,
            onTap: () => {
                if (widget.type == "1"){
                  context.push(
                      MSXRouterManifest.transferMain(
                        MSXTransferAccountTag.Spot.value,
                        MSXTransferAccountTag.JuPay.value,
                      "usdt",
                      ""
                      )
                  )
                }
                else {pushP2pTrading(context)}
              }),
        )
      ]
    );
  }
  void pushPage() {}

  Widget _buildModeItem({
    required String svgAsset,
    required String title,
    required String subtitle,
    required bool isSelected,
    required VoidCallback onTap,
    String? objId,
  }) {
    return GestureDetector(
      onTap: () {
        if (objId != null) {
          _trackDepositSelectLayerClick(objId);
        }
        onTap();
        Navigator.pop(context);
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: isSelected
              ? Border.all(color: context.cvColors().borderInput, width: 1)
              : Border.all(color: context.cvColors().borderSubtle, width: 1),
        ),
        child: Row(
          children: [
            SvgPicture.asset(
              context.assetNoDark(svgAsset),
              width: 24,
              height: 24,
              colorFilter: ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcIn),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: context.cvColors().textFirst,
                          height: 24 / 16)),
                  const SizedBox(height: 4),
                  Text(subtitle,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: context.cvColors().textThird,
                          height: 16 / 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_contract_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_utils.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dashed_underline_painter.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_balance_model.dart';

/// 资产-合约-钱包余额widget
class MSXWalletBalanceWidget extends StatefulWidget {
  final MSXWalletBalanceModel jubitWalletBalanceModel;

  const MSXWalletBalanceWidget({
    super.key,
    required this.jubitWalletBalanceModel,
  });

  @override
  State<MSXWalletBalanceWidget> createState() => MSXWalletBalanceWidgetState();
}

class MSXWalletBalanceWidgetState extends State<MSXWalletBalanceWidget> {
  final MSXWalletContractController _mController = Get.find<MSXWalletContractController>();

  String amountToDecimalString(String amout, int precision) {
    return amout.toDecimalString(
            minDigits: precision, scale: precision, mode: MSXRoundingMode.floor) ??
        getZeroAssetText();
  }

  /// 目前钱包 btc  usdt 换算并没有走后端，都是客户端实现，后端只给usdt，因此BTC的时候需要换算下
  @override
  Widget build(BuildContext context) {
    final model = _mController.list.isNotEmpty ? _mController.list[0] : null;
    String futuresName = widget.jubitWalletBalanceModel.coinCovert.value.toUpperCase();
    bool isNotUSDT = futuresName != "USDT";
    int precision = model?.precision ?? 8;
    String balanceAmount = '';
    String unrealizedProfitLossAmount = '';
    if (isNotUSDT) {
      precision = 8; // BTC 8位小数
      //  final balanceAmountDecimal = (model?.balanceAmount?.decimal ?? Decimal.zero) +
      //     (model?.copyTradingBalance?.decimal ?? Decimal.zero);
      final balanceAmountDecimal = (model?.balanceAmount?.decimal ?? Decimal.zero);
      double balanceAmountNum = MSXAssistPriceRepository().calculateConvertPrice(
              coin: 'USDT', amount: balanceAmountDecimal.toString(), fiat: futuresName) ??
          0;
      double unrealizedProfitLossAmountNum = MSXAssistPriceRepository().calculateConvertPrice(
              coin: 'USDT', amount: model?.unrealizedProfitLossAmount ?? "0", fiat: futuresName) ??
          0;
      balanceAmount = amountToDecimalString(balanceAmountNum.toString(), precision);
      unrealizedProfitLossAmount =
          amountToDecimalString(unrealizedProfitLossAmountNum.toString(), precision);
    } else {
      // final balanceAmountDecimal = (model?.balanceAmount?.decimal ?? Decimal.zero) +
      //     (model?.copyTradingBalance?.decimal ?? Decimal.zero);
      final balanceAmountDecimal = (model?.balanceAmount?.decimal ?? Decimal.zero);
      //钱包余额
      balanceAmount = amountToDecimalString(balanceAmountDecimal.toString(), precision);
      //未实现盈亏
      unrealizedProfitLossAmount =
          amountToDecimalString(model?.unrealizedProfitLossAmount ?? "0", precision);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Obx(() => Expanded(
              child: _buildItem(
            title: context.l10n().flutter_wallet_balance,
            content: context.l10n().flutter_wallet_balance_remind,
            account: _mController.balanceModel.value.isShowAsset.value == true
                ? balanceAmount
                : getHideAssetText(),
            futuresName: futuresName,
          ))),
            Obx(() =>Expanded(
              child: Padding(
                  padding: const EdgeInsets.only(left: 16),
                  child: _buildItem(
                    title: context.l10n().flutter_wallet_unrealized_profit_loss,
                    content: context.l10n().flutter_wallet_unrealized_profit_loss_remind,
                    account: _mController.balanceModel.value.isShowAsset.value == true
                        ? unrealizedProfitLossAmount
                        : getHideAssetText(),
                    futuresName: futuresName,
                  ))))
        ],
      ),
    );
  }

  Widget _buildItem(
      {required String title,
      required String content,
      required String account,
      required String futuresName}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _underLineText(
          title: title,
          content: content,
          futuresName: futuresName,
        ),
        const SizedBox(height: 4),
        Text(account, style: context.cvColors().textFirst.s14W500),
      ],
    );
  }

  //虚线下划线文案提示
  Widget _underLineText(
      {required String title, required String content, required String futuresName}) {
    return InkWell(
        onTap: () {
          showDiaLog(content);
        },
        child: Stack(
          children: [
            Text(
              '$title($futuresName)',
              style: context.cvColors().textThird.s12W400,
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: -1,
              child: CustomPaint(
                painter: MSXDashedUnderlinePainter(
                  color: context.cvColors().textThird,
                  strokeWidth: 2,
                  dashWidth: 3,
                  dashSpace: 2,
                ),
                size: const Size(double.infinity, 1),
              ),
            )
          ],
        ));
  }

  void showDiaLog(String contentText) {
    showCommonTipsBottomSheetDialog(
      context,
      title: context.l10n().hint,
      content: contentText,
      useInverseButtonStyle: true,
    );
  }
}

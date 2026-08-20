import 'package:msx/msx_untils/msx_mmkv_util.dart';


import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';

/// 购买 T+1 弹窗不再提示
const String _p2pPurchaseCancelTips = 'p2p_purchase_cancel_tip';

/// 展示 购买 t+1 提示
showP2pPurchaseBuyDialog(BuildContext context) {
  _getP2pPurchaseCancelTips().then((value) {
    if (!value) {
      bool isCancelTip = false;
      showBasicDialog(
        context: context,
        customContent: MSXP2pPurchaseBuyDialog(
          onCancelTipChanged: (isCancel) {
            isCancelTip = isCancel;
          },
        ),
        positiveText: context.l10n().tfa_have_know,
        positiveOnPressed: () {
          context.popHybrid();
          _setP2pPurchaseCancelTips(select: isCancelTip);
        },
      );
    }
  });
}

/// 存储 购买 T+1 弹窗不再提示
void _setP2pPurchaseCancelTips({required bool select})  {
  MSXMMKVUtil.setBool(_p2pPurchaseCancelTips, select);
}

/// 获取 购买 T+1 弹窗不再提示
Future<bool> _getP2pPurchaseCancelTips() async {

  bool jsonData = MSXMMKVUtil.getBool(_p2pPurchaseCancelTips) ?? false;
  return jsonData;
}

class MSXP2pPurchaseBuyDialog extends StatefulWidget {
  const MSXP2pPurchaseBuyDialog({super.key, required this.onCancelTipChanged});

  /// 不再提示变更
  final ValueChanged<bool> onCancelTipChanged;

  @override
  State<MSXP2pPurchaseBuyDialog> createState() => MSX_P2pPurchaseBuyDialogState();
}

class MSX_P2pPurchaseBuyDialogState extends State<MSXP2pPurchaseBuyDialog> {
  bool _isCheck = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Image.asset(
        //   context.asset(MsximageAsset.assetPngMsxScanLoginTip, noDark: true),
        //   width: 50,
        //   height: 50,
        // ),
        Text(
          context.l10n().hint,
          style: context.h2().copyWith(fontSize: 17, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        Text(
          '${context.l10n().p2p_buy_tip_1}\n\n${context.l10n().t_1_limit}: ${context.l10n().buy_otc_t_1_tip}',
          style: context.h3(),
        ),
        const SizedBox(height: 12),
        MSXCheckboxView(
          value: _isCheck,
          title: context.l10n().jc_cancel_tips,
          onChanged: (value) {
            setState(() {
              value?.let((self) {
                _isCheck = self;
                widget.onCancelTipChanged.call(_isCheck);
              });
            });
          },
        )
      ],
    );
  }
}

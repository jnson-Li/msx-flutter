import 'package:msx/msx_common/msx_common_export.dart';

import 'package:msx/msx_biz/msx_web3_assets/msx_web3_module/msx_bind_wallet_strongbox_dialog.dart';


/// 签名消息弹窗
class MSXSignMessageSheet extends StatelessWidget {
  final MSXWallet wallet;
  final String message;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  const MSXSignMessageSheet({
    Key? key,
    required this.wallet,
    required this.message,
    required this.onCancel,
    required this.onConfirm,
  }) : super(key: key);

  double getInitialChildSize(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    if (height < 700) { // iphoneX
      return 0.68; // 小屏
    } else if (height < 900) { // 16
      return 0.58; // 中屏
    } else if (height < 1000) { // 16PM
      return 0.50; // 大屏
    } else {
      return 0.40; // 平板
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: 20, right: 20, top: 6),
      height: MediaQuery.of(context).size.height * getInitialChildSize(context),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 小横条
          Center(
            child: Container(
              width: 31,
              height: 3,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: context.cvColors().borderSubtle,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // 标题
          Text(
            context.l10n().safewallet_bind_sign_the_message,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: context.cvColors().textFirst),
          ),
          const SizedBox(height: 20),

          // 钱包信息
          Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              border: Border.all(color: context.cvColors().borderSubtle),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Text(
                  context.l10n().safewallet_bind_wallet_title,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w400, color: context.cvColors().textThird),
                ),
                const Spacer(),
                Text(
                  wallet.shortAddress,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: context.cvColors().textFirst,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 签名消息
          const SizedBox(height: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(color: context.cvColors().borderSubtle),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n().safewallet_bind_message,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w400, color: context.cvColors().textThird),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    child: Text(
                      message,
                      style: TextStyle(fontSize: 14, color: context.cvColors().textFirst, height: 1.5),
                      maxLines: null,
                    ),
                  )
                ],
              ),
            ),
          ),
          const SizedBox(height: 40),

          // 按钮
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onCancel,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: context.cvColors().bgFirst,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    side: BorderSide(color: context.cvColors().borderStrong),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: Text(context.l10n().cancel,
                      style: TextStyle(color: context.cvColors().blackWhite, fontSize: 16, fontWeight: FontWeight.w500)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: onConfirm,
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                      backgroundColor: context.cvColors().bgInversePrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: BorderSide(color: context.cvColors().bgInverseTertiary),
                  ),
                  child: Text(context.l10n().confirm,
                      style: TextStyle(color: context.cvColors().textInverseMain, fontSize: 16, fontWeight: FontWeight.w500,)),
                ),
              ),
            ],
          ),
          SafeArea(child: Container())
        ],
      ),
    );
  }
}
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_recharge_model.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';

import 'package:msx/msx_common/msx_toast.dart';

Future showFutureInfo(BuildContext context, MSXWalletsChainInfoModel chain) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
      builder: (context) {
        return MSXShowFutureInfoDialog(
          chain: chain,
        );
      });
}

// ignore: must_be_immutable
class MSXShowFutureInfoDialog extends StatefulWidget {
  MSXShowFutureInfoDialog({super.key, required this.chain});

  MSXWalletsChainInfoModel chain;

  @override
  State<StatefulWidget> createState() {
    return MSX_ShowFutureInfoDialog();
  }
}

class MSX_ShowFutureInfoDialog extends State<MSXShowFutureInfoDialog> {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 295,
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: context.cvColors().bgFirst),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: Column(
          children: [
            MSXCommonDialogHeaderWidget(),
            SizedBox(height: 16),
            Text(
              context.l10n().recharge_contract_information,
              textAlign: TextAlign.center,
              style: context.font18(),
            ),
            const SizedBox(height: 16),
            Text(
              context.l10n().recharge_contract_information_tips,
              style: context
                  .font12()
                  .copyWith(color: context.cvColors().textSecond),
            ),
            const SizedBox(
              height: 20,
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: context.cvColors().divideSecondLine, width: 1),
              ),
              child: Text(
                widget.chain.contract ?? '',
                style: context.font16().copyWith(fontWeight: FontWeight.w500),
              ),
            ),
            const SizedBox(
              height: 20,
            ),
            MSXCommonButton(
              context.l10n().jc_copy,
              onTap: () {
                String address = widget.chain.contract ?? '';
                XCMToast.success(context.l10n().copy_success);
                Clipboard.setData(ClipboardData(text: address));
              }),
          ],
        ),
      ),
    );
  }
}

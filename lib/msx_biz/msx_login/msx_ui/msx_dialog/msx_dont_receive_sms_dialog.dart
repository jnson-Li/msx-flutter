import 'dart:io';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

/// 未收到验证码弹出框
void showDontReciveSMSDialog({
  required BuildContext context,
  required String registerName,
  ValueChanged? onTapChanged,
}) {
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      barrierColor: context.cvColors().toastBackground,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (context) {
        return MSXDontReciveSMSDialog(
            registerName: registerName, onTapChanged: onTapChanged);
      });
}

class MSXDontReciveSMSDialog extends ConsumerStatefulWidget {
  const MSXDontReciveSMSDialog({
    super.key,
    required this.registerName,
    required this.onTapChanged,
  });

  /// 关闭按钮点击回调
  final ValueChanged? onTapChanged;

  /// 注册账号
  final String registerName;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSXDontReciveSMSDialogState();
}

class MSXDontReciveSMSDialogState
    extends ConsumerState<MSXDontReciveSMSDialog>
    with SingleTickerProviderStateMixin {
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Wrap(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(MSXUIConstants.px_16, 0,
                MSXUIConstants.px_16, Platform.isIOS ? 10 : 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Center(
                  child: MSXCommonDialogHeaderWidget(
                    isShowCloseBtn: false,
                  ),
                ),
                const SizedBox(
                  height: 28,
                ),
                Text(
                  context.l10n().tfa_no_received_email_code,
                  style: context.cvColors().textFirst.s18W500,
                ),
                const SizedBox(
                  height: 12,
                ),
                Text(
                  context
                      .l10n()
                      .tfa_no_received_code_content
                      .format([widget.registerName]),
                  style: context.cvColors().textFirst.s14W400,
                ),
                const SizedBox(
                  height: 30,
                ),
                MSXCommonButton(
                  context.l10n().jc_sure,
                  height: 40,
                  enableBackgroundColor: context.cvColors().bgInversePrimary,
                  textStyle: context.cvColors().textInverseMain.s14W500,
                  onTap: () => context.pop(),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
}

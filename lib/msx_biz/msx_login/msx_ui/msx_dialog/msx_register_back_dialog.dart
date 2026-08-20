import 'dart:io';

import 'package:easy_rich_text/easy_rich_text.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

import 'package:msx/generated/jc_assets.dart';

/// 注册回退弹出框
void showRegisterBackDialog({
  required BuildContext context,
  required ValueChanged onTapChanged,
}) {
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (context) {
        return MSXRegisterBackDialog(onTapChanged: onTapChanged);
      });
}

class MSXRegisterBackDialog extends ConsumerStatefulWidget {
  const MSXRegisterBackDialog({
    super.key,
    required this.onTapChanged,
  });

  /// 关闭按钮点击回调
  final ValueChanged? onTapChanged;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSXRegisterBackDialogState();
}

class MSXRegisterBackDialogState
    extends ConsumerState<MSXRegisterBackDialog>
    with SingleTickerProviderStateMixin {
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Wrap(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(MSXUIConstants.px_16, 0,
                MSXUIConstants.px_16, Platform.isIOS ? 30 : 50),
            child: Center(
              child: Column(
                children: [
                  const MSXCommonDialogHeaderWidget(
                    isShowCloseBtn: false,
                  ),
                  const SizedBox(
                    height: 28,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 18),
                    child: SvgPicture.asset(
                        context.asset(MsximageAsset.assetSvgMsxLoginRegisterBackIcon)),
                  ),
                  const SizedBox(
                    height: 12,
                  ),
                  EasyRichText(
                      context
                          .l10n()
                          .register_back_detainment_title,
                      textAlign: TextAlign.center,
                      patternList: [
                        EasyRichTextPattern(
                            targetString: '',
                            style: context.cvColors().main.s18W600),
                      ],
                      defaultStyle: context
                          .cvColors()
                          .textFirst
                          .s18W600
                          .copyWith(height: 1.5)),
                  const SizedBox(
                    height: 10,
                  ),
                  Text(
                    context.l10n().register_back_detainment_tips,
                    style: context.cvColors().textThird.s14W400,
                  ),
                  const SizedBox(
                    height: 32,
                  ),
                  MSXCommonButton(
                    context.l10n().continue_txt,
                    height: 40,
                    onTap: () => context.pop(),
                  ),
                  const SizedBox(
                    height: 16,
                  ),
                  InkWell(
                    onTap: () {
                      context.pop();
                      widget.onTapChanged?.call(true);
                    },
                    child: Text(
                      context.l10n().register_exit,
                      style: context
                          .cvColors()
                          .textFirst
                          .s14W500
                          .copyWith(decoration: TextDecoration.underline),
                    ),
                  ),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';
import 'package:msx/msx_widgets/msx_button.dart';

/// 展示自定义底部弹窗
Future showCustomBottomSheet(
  BuildContext context, {
  // 标题
  required String title,
  // 自定义中间的 Widgets
  required List<Widget> customWidgets,
  // 是否显示取消
  bool? isShowCancel = true,
  // 是否显示确认
  bool? isShowConfirm = true,
  // 左边(取消)按钮标题
  String? cancelTitle,
  // 右边(确定)按钮标题
  String? confirmTitle,
  // 点击取消
  GestureTapCallback? onCancel,
  // 点击确认
  GestureTapCallback? onConfirm,
  // 点击关闭按钮
  GestureTapCallback? onClose,
  // 是否显示关闭按钮
  bool? isShowCloseBtn = false,
  // 标题左侧间距
  double? titleLeftPadding,
}) {
  return showModalBottomSheet(
    isScrollControlled: true,
    isDismissible: true,
    useSafeArea: false,
    enableDrag: true,
    backgroundColor: Colors.transparent,
    context: context,
    builder: (context) {
      return GestureDetector(
        onTap: () {
          FocusScope.of(context).unfocus();
        },
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            child: MSX_CustomBottomSheetWidget(
              title: title,
              customWidgets: customWidgets,
              isShowCancel: isShowCancel,
              isShowConfirm: isShowConfirm,
              cancelTitle: cancelTitle,
              confirmTitle: confirmTitle,
              onCancel: onCancel,
              onConfirm: onConfirm,
              onClose: onClose,
              isShowCloseBtn: isShowCloseBtn,
              titleLeftPadding: titleLeftPadding,
            ),
          ),
        ),
      );
    },
  );
}

class MSX_CustomBottomSheetWidget extends StatelessWidget {
  const MSX_CustomBottomSheetWidget({
    Key? key,
    required this.title,
    required this.customWidgets,
    this.isShowCancel,
    this.isShowConfirm,
    this.cancelTitle,
    this.confirmTitle,
    this.onCancel,
    this.onConfirm,
    this.onClose,
    this.isShowCloseBtn = false,
    this.titleLeftPadding,
  }) : super(key: key);

  // 标题
  final String title;
  // 自定义中间的 Widgets
  final List<Widget> customWidgets;
  // 是否显示取消
  final bool? isShowCancel;
  // 是否显示确认
  final bool? isShowConfirm;
  // 左边(取消)按钮标题
  final String? cancelTitle;
  // 右边(确定)按钮标题
  final String? confirmTitle;
  // 点击取消
  final GestureTapCallback? onCancel;
  // 点击确认
  final GestureTapCallback? onConfirm;
  // 点击关闭按钮
  final GestureTapCallback? onClose;
  // 是否显示关闭按钮
  final bool? isShowCloseBtn;
  // 标题左侧间距
  final double? titleLeftPadding;

  @override
  Widget build(BuildContext context) {
    return _body(context);
  }

  Widget _body(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: MSXCommonDialogHeaderWidget(
                title: title,
                isShowCloseBtn: isShowCloseBtn ?? false,
                titleLeftPadding: titleLeftPadding ?? 0,
                closeBtnCallBack: () {
                  if (Navigator.of(context).canPop()) {
                    Navigator.of(context).pop();
                  }
                  onClose?.call();
                },
              ),
            ),
            ...customWidgets,
            Row(
              children: [
                if (isShowCancel == true)
                  Expanded(
                      child: MSXSquareJCButton(
                    cancelTitle ?? context.l10n().cancel,
                    textColor: context.cvColors().textFirst,
                    onPressed: () {
                      if (Navigator.of(context).canPop()) {
                        Navigator.of(context).pop();
                      }
                      onCancel?.call();
                    },
                    backgroundColor: context.cvColors().bgButtonGray,
                  ),
                  ),
                if (isShowCancel == true && isShowConfirm == true)
                  const SizedBox(
                    width: 12,
                  ),
                if (isShowConfirm == true)
                  Expanded(
                    child: MSXSquareJCButton(
                      confirmTitle ?? context.l10n().confirm,
                      onPressed: () {
                        onConfirm?.call();
                      },
                      backgroundColor: context.cvColors().bgInversePrimary,
                      textColor: context.cvColors().textInverseMain,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

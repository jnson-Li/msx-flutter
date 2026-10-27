import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_row_two_button_widget2.dart';

void showHomeVajraDialog(
  BuildContext context, {
  int type = 0, //0 重置确认 1 保存确认
  GestureTapCallback? onCancel,
  // 点击确认
  GestureTapCallback? onConfirm,
}) {
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return MSXHomeVajraDialog(
          type: type,
          onConfirm: onConfirm,
          onCancel: onCancel,
        );
      });
}

class MSXHomeVajraDialog extends StatelessWidget {
  const MSXHomeVajraDialog(
      {super.key, required this.type, this.onCancel, this.onConfirm});

  final int type;
  final GestureTapCallback? onCancel;
  // 点击确认
  final GestureTapCallback? onConfirm;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
        child: SingleChildScrollView(
      child: Column(
        children: [
          _buildDialogHeader(
            context,
            title: type == 0
                ? context.l10n().home_vajra_reset_title
                : context.l10n().save,
            closeBtnCallBack: () {
              Navigator.pop(context);
              onCancel?.call();
            },
          ),
          Divider(
            color: context.cvColors().devideThiredLine,
            height: 1,
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 25),
            alignment: Alignment.centerLeft,
            child: Text(
              type == 0
                  ? context.l10n().home_vajra_reset_content
                  : context.l10n().home_vajra_save_content,
              style: context.cvColors().textFirst.s15W400,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: MSXRowTwoButtonWidget2(
                leftClick: () {
                  Navigator.pop(context);
                  onCancel?.call();
                },
                rightTxt:
                    type == 0 ? context.l10n().reset : context.l10n().save,
                rightBgColor: type == 0
                    ? context.cvColors().red
                    : context.cvColors().main,
                rightClick: () {
                  Navigator.pop(context, true);
                  onConfirm?.call();
                }),
          )
        ],
      ),
    ));
  }

  Widget _buildDialogHeader(BuildContext context,
      {required title, VoidCallback? closeBtnCallBack}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: context.font18().copyWith(fontWeight: FontWeight.w500),
          ),
          InkWell(
            onTap: () {
              if (closeBtnCallBack != null) {
                closeBtnCallBack.call();
              } else {
                Navigator.pop(context);
              }
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(MSXUIConstants.px_10, 0, 0, 0),
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxIconsColoseIcon, noDark: true),
                width: MSXUIConstants.px_24,
                height: MSXUIConstants.px_24,
                colorFilter: ColorFilter.mode(
                    context.cvColors().iconFillColor, BlendMode.srcIn),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

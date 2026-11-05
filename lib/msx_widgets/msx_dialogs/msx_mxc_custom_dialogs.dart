import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';

void showJuBitCustomDialogs({
  required BuildContext context,
  required String title,
  required Widget customWidget,
}) {
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (context) {
        return MSXCustomDialogs(
          title: title,
          customWidget: customWidget,
        );
      });
}

class MSXCustomDialogs extends StatefulWidget {
  const MSXCustomDialogs({
    super.key,
    required this.title,
    required this.customWidget,
  });

  // 标题
  final String title;
  // 底部提示
  final Widget customWidget;

  @override
  State<MSXCustomDialogs> createState() => MSXCustomDialogsState();
}

class MSXCustomDialogsState extends State<MSXCustomDialogs> {
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: MSXCommonDialogHeaderWidget(
                titleOnLeft: true,
                title: widget.title,
              ),
            ),
            widget.customWidget,
          ],
        ),
      ),
    );
  }

  Widget _titleWidget() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.title,
                style: context.cvColors().textFirst.s18W600,
              ),
              InkWell(
                onTap: () {
                  Navigator.of(context).pop();
                },
                child: SvgPicture.asset(MsximageAsset.assetSvgMsxFuturesDialogClose,
                    width: 24,
                    height: 24,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textFirst, BlendMode.srcATop)),
              )
            ],
          ),
        ],
      ),
    );
  }
}

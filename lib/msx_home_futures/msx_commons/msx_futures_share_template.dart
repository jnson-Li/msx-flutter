import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_widget_ext.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';

Future<int?> showShareTemplateDialog({
  required BuildContext context,
  required int currIndex,
}) {
  return showModalBottomSheet<int?>(
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: false,
      context: context,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
      builder: (context) {
        return MSXFuturesShareTemplatePage(currIndex);
      });
}

class MSXFuturesShareTemplatePage extends ConsumerStatefulWidget {
  final int currIndex;

  const MSXFuturesShareTemplatePage(this.currIndex, {Key? key}) : super(key: key);

  @override
  ConsumerState<MSXFuturesShareTemplatePage> createState() =>
      MSX_FuturesShareTemplateState();
}

class MSX_FuturesShareTemplateState
    extends ConsumerState<MSXFuturesShareTemplatePage> {
  // List<String> posterItemList = [
  //   MsximageAsset.assetWebpMsxFuturesSharePosterItem1,
  //   MsximageAsset.assetWebpMsxFuturesSharePosterItem2,
  //   MsximageAsset.assetWebpMsxFuturesSharePosterItem3,
  //   MsximageAsset.assetWebpMsxFuturesSharePosterItem4,
  //   MsximageAsset.assetWebpMsxFuturesSharePosterItem5,
  // ];
  List<String> posterTitleList = ["", "", "", "", ""];

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
  }

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 在调用 captureFromWidget 之前预加载所有图片
    preloadShareBgImages();
  }

  Future<void> preloadShareBgImages() async {
    await precacheImage(
        AssetImage(MsximageAsset.assetWebpMsxFuturesSharePosterBg1), context);
    await precacheImage(
        AssetImage(MsximageAsset.assetWebpMsxFuturesSharePosterBg2), context);
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.pop(context);
      },
      child: Container(
        height: 550,
        padding: EdgeInsets.only(left: 16, right: 16, bottom: 16),
        decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8))),
        child: SafeArea(
            child: Column(
          children: [
            MSXCommonDialogHeaderWidget(
              title: context.l10n().change_template,
              isShowCloseBtn: true,
            ),
            // ListView.builder(
            //   itemBuilder: (context, index) {
            //     return _buildItem(posterItemList[index], index);
            //   },
            //   itemCount: posterItemList.length,
            //   shrinkWrap: true,
            // ),
          ],
        )),
      ),
    );
  }

  Widget _buildItem(String posterItem, int index) {
    return Container(
      height: 84,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(16)),
      child: Stack(
        children: [
          Positioned.fill(child: Image.asset(posterItem, fit: BoxFit.cover)),
          Align(
            alignment: Alignment.centerLeft,
            child: MSXShareCheckbox(
              value: index == widget.currIndex,
              isSingle: true,
              onChanged: (value) {
                Navigator.pop(context, index);
              },
              iconPadding: 14,
            ),
          ).marginOnly(left: 16)
        ],
      ),
    ).marginSymmetric(vertical: 4).onTap(() {
      if (index != widget.currIndex) {
        Navigator.pop(context, index);
      }
    });
  }
}

import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

enum MSXMenuItem {
  personalCenter, //个人中心
  merchantApplication, //商家申请
  advertisingManagement, //广告管理
  commonProblem, //常见问题
  beginnerGuidance //新手引导
}

/// 显示更多的弹窗
void showP2pMenuWidget({
  required BuildContext context,
  required ValueChanged<MSXMenuItem> onTapChanged,
}) {
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(MSXUIConstants.px_20))),
      builder: (context) {
        return MSXP2pMenuSelectAlert(onTapChanged: onTapChanged);
      });
}

class MSXP2pMenuSelectAlert extends StatelessWidget {
  const MSXP2pMenuSelectAlert({super.key, required this.onTapChanged});

  final List<MSXMenuItem> _list = MSXMenuItem.values;

  final ValueChanged<MSXMenuItem> onTapChanged;

  final double _itemWidth = 44;
  final double _itemHeight = 76 + 8;
  final double _itemMarginsSpace = 20;

  @override
  Widget build(BuildContext context) {
    // return Container(
    //   color: context.cvColors().bgFirst,
    //   child: CustomPaint(
    //     painter: MSXArrowDialogPainter(context),
    //     child: Container(
    //       padding: const EdgeInsets.only(bottom: 8),
    //       child: Column(
    //         crossAxisAlignment: CrossAxisAlignment.start,
    //         children: _list.map((e) => _getTypeItem(context, e)).toList(),
    //       ),
    //     ),
    //   ),
    // );

    List<Widget> firstLineList = [];
    List<Widget> secondLineList = [];
    List<Widget> thirdLineList = [];
    for (int index = 0; index < _list.length; index++) {
      if (index < 5) {
        firstLineList.add(
          _itemWidget(context, menuItem: _list[index], index: index),
        );
      } else if (index < 10) {
        secondLineList.add(
          _itemWidget(context, menuItem: _list[index], index: index),
        );
      } else {
        thirdLineList.add(
          _itemWidget(context, menuItem: _list[index], index: index),
        );
      }
    }

    List<Widget> columnChildren = [];
    if (firstLineList.isNotEmpty) {
      columnChildren.add(Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: firstLineList,
      ));
    }
    if (secondLineList.isNotEmpty) {
      columnChildren.add(Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: secondLineList,
      ));
    }
    if (thirdLineList.isNotEmpty) {
      columnChildren.add(Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: thirdLineList,
      ));
    }

    // int lineCount = 2;
    // double height = 64 + 16 + 6 + (16 + _itemHeight) * lineCount + 22;
    // var isDark = MSXAppInfoManager().appInfo?.themeMode == "dark";
    return SingleChildScrollView(
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(MSXUIConstants.px_20, 0,
                MSXUIConstants.px_20, MediaQuery.of(context).padding.bottom + 30),
            child: Column(
              children: [
                MSXCommonDialogHeaderWidget(
                  title: context.l10n().common_used_fuction,
                  isShowCloseBtn: true,
                ),
                ...columnChildren
              ],
            ),
          )
        ],
      ),
    );
    // return Container(
    //   height: height,
    //   padding: const EdgeInsets.only(
    //     bottom: 22,
    //   ),
    //   decoration: BoxDecoration(
    //     color: context.cvColors().bgFirst,
    //     borderRadius: BorderRadius.circular(4),
    //   ),
    //   child: Column(
    //     children: [
    //       // InkWell(
    //       //   onTap: () {
    //       //     Navigator.of(context).pop();
    //       //   },
    //       //   child: Container(
    //       //     width: double.infinity,
    //       //     alignment: Alignment.centerRight,
    //       //     margin: const EdgeInsets.only(top: 64, right: 20),
    //       //     child: SvgPicture.asset(
    //       //       isDark
    //       //           ? context.asset("assets/futures/futures_close_dark.svg")
    //       //           : context.asset(MsximageAsset.assetSvgMsxIconsClose),
    //       //       width: 16,
    //       //       height: 16,
    //       //     ),
    //       //   ),
    //       // ),
    //       Container(
    //         width: double.infinity,
    //         margin: const EdgeInsets.only(
    //           top: 22,
    //         ),
    //         child: Column(
    //           children: columnChildren,
    //         ),
    //       ),
    //     ],
    //   ),
    // );
  }

  Widget _itemWidget(
    BuildContext context, {
    required MSXMenuItem menuItem,
    required int index,
  }) {
    double left = (index == 0 || index == 5 || index == 10)
        ? 0
        : _itemMiddleSpace(context);
    // double top = (index < 4) ? 0 : 16;
    return InkWell(
      onTap: () {
        Navigator.of(context).pop();
        onTapChanged(menuItem);
      },
      child: Container(
        // width: _itemWidth + _itemMarginsSpace * 2,
        width: (kJCScreenUtil.screenWidth - 120) / 5,
        // height: (kJCScreenUtil.screenWidth - 120) / 5,
        // height: _itemHeight,
        margin: EdgeInsets.only(left: left, top: 16),
        // color: Colors.red,
        child: Column(
          children: [
            Container(
              width: _itemWidth,
              height: _itemWidth,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: context.cvColors().bgSecond,
                borderRadius: BorderRadius.circular(12),
              ),
              child: SvgPicture.asset(
                context.asset(_getItemTitleIcon(context, item: menuItem).first,
                    noDark: true),
                width: 20,
                colorFilter: ColorFilter.mode(
                    context.cvColors().iconFillColor, BlendMode.srcIn),
              ),
            ),
            Container(
                // width: double.infinity,
                // height: _itemHeight - _itemWidth - 8,
                // alignment: Alignment.topCenter,
                margin: const EdgeInsets.only(top: 8),
                // padding: const EdgeInsets.only(left: 10, right: 10),
                child: AutoSizeText(
                  _getItemTitleIcon(context, item: menuItem).second,
                  maxLines: 2,
                  minFontSize: 1,
                  textAlign: TextAlign.center,
                  style: context.font12().copyWith(
                        color: context.cvColors().textFirst,
                      ),
                )),
          ],
        ),
      ),
    );
  }

  double _itemMiddleSpace(BuildContext context) {
    // return (MediaQuery.of(context).size.width -
    //         (_itemWidth + _itemMarginsSpace * 2) * 4) /
    //     3.0;
    return 20;
  }

  Pair<String, String> _getItemTitleIcon(BuildContext context,
      {required MSXMenuItem item}) {
    //icon,title
    switch (item) {
      case MSXMenuItem.personalCenter:
        return Pair(MsximageAsset.assetSvgMsxP2pIconP2pUserCenter,
            context.l10n().otc_user_center);
      case MSXMenuItem.beginnerGuidance:
        return Pair(MsximageAsset.assetSvgMsxP2pIconOtcBeginnerGuide,
            context.l10n().otc_beginner_guide);
      case MSXMenuItem.merchantApplication:
        return Pair(MsximageAsset.assetSvgMsxP2pIconP2pMerchantApplication,
            context.l10n().otc_more_merchant_ca);
      case MSXMenuItem.advertisingManagement:
        return Pair(MsximageAsset.assetSvgMsxP2pIconP2pIconOtcAdvanceTag,
            context.l10n().otc_adv_management);
      case MSXMenuItem.commonProblem:
        return Pair(MsximageAsset.assetSvgMsxP2pIconOtcCommonProblem,
            context.l10n().recharge_fast_question);
    }
  }
}
